//! Comprehensive UTF-16 and UTF-32 decoding tests covering LE/BE parity,
//! scalar boundaries, surrogate edge cases, overflow bits, and trailing bytes.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");

fn encodeUtf16(
    allocator: std.mem.Allocator,
    endian: std.builtin.Endian,
    words: []const u16,
    trailing: []const u8,
) ![]u8 {
    var bytes: std.ArrayList(u8) = .empty;
    const bom = if (endian == .little)
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian
    else
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian;
    try bytes.appendSlice(allocator, bom);

    for (words) |word| {
        var encoded: [2]u8 = undefined;
        std.mem.writeInt(u16, &encoded, word, endian);
        try bytes.appendSlice(allocator, &encoded);
    }
    try bytes.appendSlice(allocator, trailing);
    return bytes.items;
}

fn encodeUtf32(
    allocator: std.mem.Allocator,
    endian: std.builtin.Endian,
    dwords: []const u32,
    trailing: []const u8,
) ![]u8 {
    var bytes: std.ArrayList(u8) = .empty;
    const bom = if (endian == .little)
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian
    else
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian;
    try bytes.appendSlice(allocator, bom);

    for (dwords) |dword| {
        var encoded: [4]u8 = undefined;
        std.mem.writeInt(u32, &encoded, dword, endian);
        try bytes.appendSlice(allocator, &encoded);
    }
    try bytes.appendSlice(allocator, trailing);
    return bytes.items;
}

test "decode UTF-16: LE and BE decode BMP boundaries and consecutive surrogate pairs" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const words = [_]u16{
        0x0041, // 'A' (first so LE BOM + NUL does not form a UTF-32LE BOM)
        0x0000, // U+0000
        0xD7FF, // max BMP before surrogates
        0xE000, // min BMP after surrogates
        0xFFFF, // max BMP
        0xD800,
        0xDC00, // U+10000 (min supplementary)
        0xD83D,
        0xDE00, // U+1F600
        0xDBFF,
        0xDFFF, // U+10FFFF (max supplementary)
    };
    const expected = [_]u21{
        'A',
        0x0000,
        0xD7FF,
        0xE000,
        0xFFFF,
        0x10000,
        0x1F600,
        0x10FFFF,
    };

    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        const raw = try encodeUtf16(arena.allocator(), endian, &words, &[_]u8{});
        const decoded = try zkcfg.decode.decodeSource(arena.allocator(), raw);
        const expectedBom = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian;

        try std.testing.expectEqualSlices(u8, expectedBom, decoded.byteOrderMark.?);
        try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
        try h.expectByteDeque(&[_]u8{}, decoded.utf8Faults);
        try h.expectWordDeque(&[_]u16{}, decoded.utf16Faults);
        try h.expectDwordDeque(&[_]u32{}, decoded.utf32Faults);
        try std.testing.expect(decoded.trailingBytes == null);
    }
}

test "decode UTF-16: LE and BE handle lone high surrogate at EOF with and without trailing byte" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        const eofOnlyRaw = try encodeUtf16(
            arena.allocator(),
            endian,
            &[_]u16{ 'A', 0xD800 },
            &[_]u8{},
        );
        const eofOnly = try zkcfg.decode.decodeSource(arena.allocator(), eofOnlyRaw);
        try std.testing.expectEqualSlices(u21, &[_]u21{ 'A', 0xFFFD }, eofOnly.documentBuffer);
        try h.expectWordDeque(&[_]u16{0xD800}, eofOnly.utf16Faults);
        try h.expectByteDeque(&[_]u8{}, eofOnly.utf8Faults);
        try h.expectDwordDeque(&[_]u32{}, eofOnly.utf32Faults);
        try std.testing.expect(eofOnly.trailingBytes == null);

        const eofWithTrailingRaw = try encodeUtf16(
            arena.allocator(),
            endian,
            &[_]u16{0xDBFF},
            &[_]u8{0x7F},
        );
        const eofWithTrailing = try zkcfg.decode.decodeSource(arena.allocator(), eofWithTrailingRaw);
        try std.testing.expectEqualSlices(
            u21,
            &[_]u21{ 0xFFFD, 0xFFFD },
            eofWithTrailing.documentBuffer,
        );
        try h.expectWordDeque(&[_]u16{0xDBFF}, eofWithTrailing.utf16Faults);
        try h.expectByteDeque(&[_]u8{0x7F}, eofWithTrailing.trailingBytes.?);
    }
}

test "decode UTF-16: LE and BE recover across adjacent high surrogates, reversed pairs, and faults" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    // Lone high followed by valid pair (D800, D83D+DE00), reversed pair (DC00, D801),
    // lone high before BMP (D802, 'B'), lone low (DFFF), plus trailing byte 0x99.
    const words = [_]u16{
        0xD800,
        0xD83D,
        0xDE00,
        0xDC00,
        0xD801,
        0xD802,
        'B',
        0xDFFF,
    };
    const expected = [_]u21{
        0xFFFD,
        0x1F600,
        0xFFFD,
        0xFFFD,
        0xFFFD,
        'B',
        0xFFFD,
        0xFFFD,
    };
    const expectedFaults = [_]u16{ 0xD800, 0xDC00, 0xD801, 0xD802, 0xDFFF };

    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        const raw = try encodeUtf16(arena.allocator(), endian, &words, &[_]u8{0x99});
        const decoded = try zkcfg.decode.decodeSource(arena.allocator(), raw);
        const expectedBom = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian;

        try std.testing.expectEqualSlices(u8, expectedBom, decoded.byteOrderMark.?);
        try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
        try h.expectWordDeque(&expectedFaults, decoded.utf16Faults);
        try h.expectByteDeque(&[_]u8{0x99}, decoded.trailingBytes.?);
        try h.expectByteDeque(&[_]u8{}, decoded.utf8Faults);
        try h.expectDwordDeque(&[_]u32{}, decoded.utf32Faults);
    }
}

test "decode UTF-16: LE and BE BOM followed only by one trailing byte" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        const raw = try encodeUtf16(arena.allocator(), endian, &[_]u16{}, &[_]u8{0xAB});
        const decoded = try zkcfg.decode.decodeSource(arena.allocator(), raw);
        const expectedBom = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian;

        try std.testing.expectEqualSlices(u8, expectedBom, decoded.byteOrderMark.?);
        try std.testing.expectEqualSlices(u21, &[_]u21{0xFFFD}, decoded.documentBuffer);
        try h.expectWordDeque(&[_]u16{}, decoded.utf16Faults);
        try h.expectByteDeque(&[_]u8{0xAB}, decoded.trailingBytes.?);
    }
}

test "decode UTF-32: LE and BE decode all valid scalar boundaries" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const dwords = [_]u32{
        0x00000000,
        0x00000041,
        0x0000D7FF,
        0x0000E000,
        0x0000FFFF,
        0x00010000,
        0x0001F600,
        0x0010FFFF,
    };
    const expected = [_]u21{
        0x0000,
        'A',
        0xD7FF,
        0xE000,
        0xFFFF,
        0x10000,
        0x1F600,
        0x10FFFF,
    };

    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        const raw = try encodeUtf32(arena.allocator(), endian, &dwords, &[_]u8{});
        const decoded = try zkcfg.decode.decodeSource(arena.allocator(), raw);
        const expectedBom = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian;

        try std.testing.expectEqualSlices(u8, expectedBom, decoded.byteOrderMark.?);
        try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
        try h.expectByteDeque(&[_]u8{}, decoded.utf8Faults);
        try h.expectWordDeque(&[_]u16{}, decoded.utf16Faults);
        try h.expectDwordDeque(&[_]u32{}, decoded.utf32Faults);
        try std.testing.expect(decoded.trailingBytes == null);
    }
}

test "decode UTF-32: LE and BE preserve faults for surrogates, out-of-range, and overflow bits" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const dwords = [_]u32{
        'A',
        0x0000D800, // min surrogate
        0x0000DFFF, // max surrogate
        'B',
        0x00110000, // first scalar above U+10FFFF
        0x00200000, // overflow bit 21 set
        0x80000000, // high bit 31 set
        0xFFFFFFFF, // all bits set
        0x0010FFFF, // valid max scalar recovery
    };
    const expected = [_]u21{
        'A',
        0xFFFD,
        0xFFFD,
        'B',
        0xFFFD,
        0xFFFD,
        0xFFFD,
        0xFFFD,
        0x10FFFF,
    };
    const expectedFaults = [_]u32{
        0x0000D800,
        0x0000DFFF,
        0x00110000,
        0x00200000,
        0x80000000,
        0xFFFFFFFF,
    };

    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        const raw = try encodeUtf32(arena.allocator(), endian, &dwords, &[_]u8{});
        const decoded = try zkcfg.decode.decodeSource(arena.allocator(), raw);
        const expectedBom = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian;

        try std.testing.expectEqualSlices(u8, expectedBom, decoded.byteOrderMark.?);
        try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
        try h.expectDwordDeque(&expectedFaults, decoded.utf32Faults);
        try h.expectByteDeque(&[_]u8{}, decoded.utf8Faults);
        try h.expectWordDeque(&[_]u16{}, decoded.utf16Faults);
        try std.testing.expect(decoded.trailingBytes == null);
    }
}

test "decode UTF-32: LE and BE preserve 1, 2, and 3 trailing bytes after valid dwords" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const trailingCases = [_][]const u8{
        &[_]u8{0xAA},
        &[_]u8{ 0xAA, 0xBB },
        &[_]u8{ 0xAA, 0xBB, 0xCC },
    };
    const endians = [_]std.builtin.Endian{ .little, .big };

    for (endians) |endian| {
        const expectedBom = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian;

        for (trailingCases) |trailing| {
            const raw = try encodeUtf32(arena.allocator(), endian, &[_]u32{'Z'}, trailing);
            const decoded = try zkcfg.decode.decodeSource(arena.allocator(), raw);

            try std.testing.expectEqualSlices(u8, expectedBom, decoded.byteOrderMark.?);
            try std.testing.expectEqualSlices(u21, &[_]u21{ 'Z', 0xFFFD }, decoded.documentBuffer);
            try h.expectDwordDeque(&[_]u32{}, decoded.utf32Faults);
            try h.expectByteDeque(trailing, decoded.trailingBytes.?);
        }
    }
}

test "decode UTF-32: LE and BE BOM followed only by 1, 2, or 3 trailing bytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const trailingCases = [_][]const u8{
        &[_]u8{0x01},
        &[_]u8{ 0x01, 0x02 },
        &[_]u8{ 0x01, 0x02, 0x03 },
    };
    const endians = [_]std.builtin.Endian{ .little, .big };

    for (endians) |endian| {
        const expectedBom = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian;

        for (trailingCases) |trailing| {
            const raw = try encodeUtf32(arena.allocator(), endian, &[_]u32{}, trailing);
            const decoded = try zkcfg.decode.decodeSource(arena.allocator(), raw);

            try std.testing.expectEqualSlices(u8, expectedBom, decoded.byteOrderMark.?);
            try std.testing.expectEqualSlices(u21, &[_]u21{0xFFFD}, decoded.documentBuffer);
            try h.expectByteDeque(&[_]u8{}, decoded.utf8Faults);
            try h.expectWordDeque(&[_]u16{}, decoded.utf16Faults);
            try h.expectDwordDeque(&[_]u32{}, decoded.utf32Faults);
            try h.expectByteDeque(trailing, decoded.trailingBytes.?);
            try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
                .{ .trailingBytes = trailing },
            }, decoded.faultReplacementOrigins);
        }
    }
}

test "decode UTF-16: faultReplacementOrigins distinguishes literal U+FFFD, surrogates, and trailing" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const words = [_]u16{ 0xFFFD, 0xD800, 0x0041, 0xDC00, 0xFFFD, 0xDBFF };
    const expectedBuffer = [_]u21{ 0xFFFD, 0xFFFD, 'A', 0xFFFD, 0xFFFD, 0xFFFD, 0xFFFD };
    const endians = [_]std.builtin.Endian{ .little, .big };

    for (endians) |endian| {
        const raw = try encodeUtf16(arena.allocator(), endian, &words, &[_]u8{0x5A});
        const decoded = try zkcfg.decode.decodeSource(arena.allocator(), raw);

        try std.testing.expectEqualSlices(u21, &expectedBuffer, decoded.documentBuffer);
        try h.expectWordDeque(&[_]u16{ 0xD800, 0xDC00, 0xDBFF }, decoded.utf16Faults);
        try h.expectByteDeque(&[_]u8{0x5A}, decoded.trailingBytes.?);
        try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
            .{ .codePoint = 0xFFFD },
            .{ .utf16Word = 0xD800 },
            .{ .utf16Word = 0xDC00 },
            .{ .codePoint = 0xFFFD },
            .{ .utf16Word = 0xDBFF },
            .{ .trailingBytes = &[_]u8{0x5A} },
        }, decoded.faultReplacementOrigins);

        const trailingOnlyRaw = try encodeUtf16(arena.allocator(), endian, &[_]u16{}, &[_]u8{0xAA});
        const trailingOnly = try zkcfg.decode.decodeSource(arena.allocator(), trailingOnlyRaw);
        try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
            .{ .trailingBytes = &[_]u8{0xAA} },
        }, trailingOnly.faultReplacementOrigins);
    }
}

test "decode UTF-32: faultReplacementOrigins distinguishes literal U+FFFD, faults, and trailing" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const dwords = [_]u32{ 0x0000FFFD, 0x0000D800, 'A', 0x00110000, 0xDEADBEEF, 0x0000FFFD };
    const expectedBuffer = [_]u21{ 0xFFFD, 0xFFFD, 'A', 0xFFFD, 0xFFFD, 0xFFFD, 0xFFFD };
    const endians = [_]std.builtin.Endian{ .little, .big };

    for (endians) |endian| {
        const raw = try encodeUtf32(arena.allocator(), endian, &dwords, &[_]u8{ 0xAA, 0xBB });
        const decoded = try zkcfg.decode.decodeSource(arena.allocator(), raw);

        try std.testing.expectEqualSlices(u21, &expectedBuffer, decoded.documentBuffer);
        try h.expectDwordDeque(&[_]u32{ 0x0000D800, 0x00110000, 0xDEADBEEF }, decoded.utf32Faults);
        try h.expectByteDeque(&[_]u8{ 0xAA, 0xBB }, decoded.trailingBytes.?);
        try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
            .{ .codePoint = 0xFFFD },
            .{ .utf32Dword = 0x0000D800 },
            .{ .utf32Dword = 0x00110000 },
            .{ .utf32Dword = 0xDEADBEEF },
            .{ .codePoint = 0xFFFD },
            .{ .trailingBytes = &[_]u8{ 0xAA, 0xBB } },
        }, decoded.faultReplacementOrigins);
    }
}
