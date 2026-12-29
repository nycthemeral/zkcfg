//! Tests for the Decoding stage specified in design.md:
//! BOM identity, native unit framing with trailing bytes, and fault-preserving
//! code-point decoding into a single u21 buffer.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");

fn runDecode(
    allocator: std.mem.Allocator,
    raw: []const u8,
) !zkcfg.decodeTypes.DecodedSource {
    const owned = try allocator.dupe(u8, raw);
    return try zkcfg.decode.decodeSource(allocator, owned);
}

test "decode: empty source defaults to UTF-8 with empty buffer and no faults" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const decoded = try runDecode(arena.allocator(), "");
    try std.testing.expectEqual(@as(usize, 0), decoded.documentBuffer.len);
    try std.testing.expect(decoded.byteOrderMark == null);
    try h.expectByteDeque(&[_]u8{}, decoded.utf8Faults);
    try h.expectWordDeque(&[_]u16{}, decoded.utf16Faults);
    try h.expectDwordDeque(&[_]u32{}, decoded.utf32Faults);
    try std.testing.expect(decoded.trailingBytes == null);
}

test "decode: no BOM defaults to UTF-8 and preserves multi-byte scalars and line endings" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const decoded = try runDecode(
        arena.allocator(),
        "A\r\nB\nC\r\xC3\xA9\xE2\x82\xAC\xF0\x9F\x98\x80",
    );
    const expected = [_]u21{ 'A', '\r', '\n', 'B', '\n', 'C', '\r', 0x00E9, 0x20AC, 0x1F600 };
    try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
    try std.testing.expect(decoded.byteOrderMark == null);
    try h.expectByteDeque(&[_]u8{}, decoded.utf8Faults);
    try h.expectWordDeque(&[_]u16{}, decoded.utf16Faults);
    try h.expectDwordDeque(&[_]u32{}, decoded.utf32Faults);
    try std.testing.expect(decoded.trailingBytes == null);
}

test "decode: BOM-only sources preserve each BOM identity and yield empty payload" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
    };

    for (cases) |bom| {
        const decoded = try runDecode(arena.allocator(), bom);
        try std.testing.expectEqual(@as(usize, 0), decoded.documentBuffer.len);
        try std.testing.expectEqualSlices(u8, bom, decoded.byteOrderMark.?);
        try h.expectByteDeque(&[_]u8{}, decoded.utf8Faults);
        try h.expectWordDeque(&[_]u16{}, decoded.utf16Faults);
        try h.expectDwordDeque(&[_]u32{}, decoded.utf32Faults);
        try std.testing.expect(decoded.trailingBytes == null);
    }
}

test "decode: partial and near-match BOM prefixes fall back to UTF-8 without BOM" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const Case = struct {
        raw: []const u8,
        expected: []const u21,
        faults: []const u8,
    };

    const cases = [_]Case{
        .{ .raw = "\xFF", .expected = &[_]u21{0xFFFD}, .faults = &[_]u8{0xFF} },
        .{ .raw = "\xFE", .expected = &[_]u21{0xFFFD}, .faults = &[_]u8{0xFE} },
        .{ .raw = "\xEF", .expected = &[_]u21{0xFFFD}, .faults = &[_]u8{0xEF} },
        .{ .raw = "\x00", .expected = &[_]u21{0x0000}, .faults = &[_]u8{} },
        .{ .raw = "\xEF\xBB", .expected = &[_]u21{ 0xFFFD, 0xFFFD }, .faults = &[_]u8{ 0xEF, 0xBB } },
        .{
            .raw = "\xEF\xBB\x00",
            .expected = &[_]u21{ 0xFFFD, 0xFFFD, 0x0000 },
            .faults = &[_]u8{ 0xEF, 0xBB },
        },
        .{ .raw = "\x00\x00", .expected = &[_]u21{ 0x0000, 0x0000 }, .faults = &[_]u8{} },
        .{
            .raw = "\x00\x00\xFE",
            .expected = &[_]u21{ 0x0000, 0x0000, 0xFFFD },
            .faults = &[_]u8{0xFE},
        },
        .{
            .raw = "\x00\x00\xFE\x00",
            .expected = &[_]u21{ 0x0000, 0x0000, 0xFFFD, 0x0000 },
            .faults = &[_]u8{0xFE},
        },
    };

    for (cases) |tc| {
        const decoded = try runDecode(arena.allocator(), tc.raw);
        try std.testing.expect(decoded.byteOrderMark == null);
        try std.testing.expectEqualSlices(u21, tc.expected, decoded.documentBuffer);
        try h.expectByteDeque(tc.faults, decoded.utf8Faults);
        try h.expectWordDeque(&[_]u16{}, decoded.utf16Faults);
        try h.expectDwordDeque(&[_]u32{}, decoded.utf32Faults);
        try std.testing.expect(decoded.trailingBytes == null);
    }
}

test "decode: 3-byte FF FE 00 resolves as UTF-16LE BOM and 4-byte FF FE 00 00 as UTF-32LE" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const decoded16 = try runDecode(arena.allocator(), "\xFF\xFE\x00");
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        decoded16.byteOrderMark.?,
    );
    try std.testing.expectEqualSlices(u21, &[_]u21{0xFFFD}, decoded16.documentBuffer);
    try h.expectByteDeque(&[_]u8{}, decoded16.utf8Faults);
    try h.expectWordDeque(&[_]u16{}, decoded16.utf16Faults);
    try h.expectDwordDeque(&[_]u32{}, decoded16.utf32Faults);
    try h.expectByteDeque(&[_]u8{0x00}, decoded16.trailingBytes.?);

    const decoded32 = try runDecode(arena.allocator(), "\xFF\xFE\x00\x00A\x00\x00\x00");
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        decoded32.byteOrderMark.?,
    );
    try std.testing.expectEqualSlices(u21, &[_]u21{'A'}, decoded32.documentBuffer);
    try h.expectDwordDeque(&[_]u32{}, decoded32.utf32Faults);
    try std.testing.expect(decoded32.trailingBytes == null);
}

test "decode: embedded U+FEFF after initial BOM or mid-stream is preserved" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const noBomUtf8 = try runDecode(arena.allocator(), "A\xEF\xBB\xBFB");
    try std.testing.expect(noBomUtf8.byteOrderMark == null);
    try std.testing.expectEqualSlices(u21, &[_]u21{ 'A', 0xFEFF, 'B' }, noBomUtf8.documentBuffer);

    const doubleUtf8 = try runDecode(arena.allocator(), "\xEF\xBB\xBF\xEF\xBB\xBF");
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        doubleUtf8.byteOrderMark.?,
    );
    try std.testing.expectEqualSlices(u21, &[_]u21{0xFEFF}, doubleUtf8.documentBuffer);

    const doubleUtf16Le = try runDecode(arena.allocator(), "\xFF\xFE\xFF\xFE");
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        doubleUtf16Le.byteOrderMark.?,
    );
    try std.testing.expectEqualSlices(u21, &[_]u21{0xFEFF}, doubleUtf16Le.documentBuffer);

    const doubleUtf16Be = try runDecode(arena.allocator(), "\xFE\xFF\xFE\xFF");
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        doubleUtf16Be.byteOrderMark.?,
    );
    try std.testing.expectEqualSlices(u21, &[_]u21{0xFEFF}, doubleUtf16Be.documentBuffer);

    const doubleUtf32Le = try runDecode(arena.allocator(), "\xFF\xFE\x00\x00\xFF\xFE\x00\x00");
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        doubleUtf32Le.byteOrderMark.?,
    );
    try std.testing.expectEqualSlices(u21, &[_]u21{0xFEFF}, doubleUtf32Le.documentBuffer);

    const doubleUtf32Be = try runDecode(arena.allocator(), "\x00\x00\xFE\xFF\x00\x00\xFE\xFF");
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
        doubleUtf32Be.byteOrderMark.?,
    );
    try std.testing.expectEqualSlices(u21, &[_]u21{0xFEFF}, doubleUtf32Be.documentBuffer);
}

test "decode: UTF-8 decodes all valid scalar width boundaries with and without BOM" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const payload =
        "\x00" ++ // U+0000 (min 1-byte)
        "\x7F" ++ // U+007F (max 1-byte)
        "\xC2\x80" ++ // U+0080 (min 2-byte)
        "\xDF\xBF" ++ // U+07FF (max 2-byte)
        "\xE0\xA0\x80" ++ // U+0800 (min 3-byte)
        "\xED\x9F\xBF" ++ // U+D7FF (before surrogates)
        "\xEE\x80\x80" ++ // U+E000 (after surrogates)
        "\xEF\xBF\xBF" ++ // U+FFFF (max 3-byte)
        "\xF0\x90\x80\x80" ++ // U+10000 (min 4-byte)
        "\xF4\x8F\xBF\xBF"; // U+10FFFF (max 4-byte)
    const expected = [_]u21{
        0x0000,
        0x007F,
        0x0080,
        0x07FF,
        0x0800,
        0xD7FF,
        0xE000,
        0xFFFF,
        0x10000,
        0x10FFFF,
    };

    const noBom = try runDecode(arena.allocator(), payload);
    try std.testing.expect(noBom.byteOrderMark == null);
    try std.testing.expectEqualSlices(u21, &expected, noBom.documentBuffer);
    try h.expectByteDeque(&[_]u8{}, noBom.utf8Faults);

    const withBom = try runDecode(arena.allocator(), "\xEF\xBB\xBF" ++ payload);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        withBom.byteOrderMark.?,
    );
    try std.testing.expectEqualSlices(u21, &expected, withBom.documentBuffer);
    try h.expectByteDeque(&[_]u8{}, withBom.utf8Faults);
}

test "decode: UTF-8 rejects overlongs, encoded surrogates, and out-of-range scalars" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const Case = struct {
        raw: []const u8,
        faults: []const u8,
    };

    const cases = [_]Case{
        // Overlong 2-byte encodings
        .{ .raw = "\xC0\xAF", .faults = &[_]u8{ 0xC0, 0xAF } },
        .{ .raw = "\xC1\xBF", .faults = &[_]u8{ 0xC1, 0xBF } },
        // Overlong 3-byte encodings
        .{ .raw = "\xE0\x80\xAF", .faults = &[_]u8{ 0xE0, 0x80, 0xAF } },
        .{ .raw = "\xE0\x9F\xBF", .faults = &[_]u8{ 0xE0, 0x9F, 0xBF } },
        // Overlong 4-byte encodings
        .{ .raw = "\xF0\x80\x80\xAF", .faults = &[_]u8{ 0xF0, 0x80, 0x80, 0xAF } },
        .{ .raw = "\xF0\x8F\xBF\xBF", .faults = &[_]u8{ 0xF0, 0x8F, 0xBF, 0xBF } },
        // UTF-8 encoded surrogates (U+D800 and U+DFFF)
        .{ .raw = "\xED\xA0\x80", .faults = &[_]u8{ 0xED, 0xA0, 0x80 } },
        .{ .raw = "\xED\xBF\xBF", .faults = &[_]u8{ 0xED, 0xBF, 0xBF } },
        // Scalar above U+10FFFF (U+110000)
        .{ .raw = "\xF4\x90\x80\x80", .faults = &[_]u8{ 0xF4, 0x90, 0x80, 0x80 } },
        // Invalid lead bytes and lone continuation bytes
        .{ .raw = "\xF5\x80\x80\x80\xFE\xFF", .faults = &[_]u8{ 0xF5, 0x80, 0x80, 0x80, 0xFE, 0xFF } },
    };

    for (cases) |tc| {
        const decoded = try runDecode(arena.allocator(), tc.raw);
        try std.testing.expectEqual(tc.faults.len, decoded.documentBuffer.len);
        for (decoded.documentBuffer) |cp| {
            try std.testing.expectEqual(@as(u21, 0xFFFD), cp);
        }
        try h.expectByteDeque(tc.faults, decoded.utf8Faults);
        try h.expectWordDeque(&[_]u16{}, decoded.utf16Faults);
        try h.expectDwordDeque(&[_]u32{}, decoded.utf32Faults);
        try std.testing.expect(decoded.trailingBytes == null);
    }
}

test "decode: truncated UTF-8 at EOF and mid-stream recovers and preserves BOM and faults" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    // Truncated 2-, 3-, and 4-byte sequences recovering into ASCII and multi-byte scalars.
    const midStream = try runDecode(
        arena.allocator(),
        "\xEF\xBB\xBFA\xC3B\xE2\x82C\xF0\x9F\x98\xC3\xA9\xF0\x9F",
    );
    const expectedMid = [_]u21{
        'A',
        0xFFFD,
        'B',
        0xFFFD,
        0xFFFD,
        'C',
        0xFFFD,
        0xFFFD,
        0xFFFD,
        0x00E9,
        0xFFFD,
        0xFFFD,
    };
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        midStream.byteOrderMark.?,
    );
    try std.testing.expectEqualSlices(u21, &expectedMid, midStream.documentBuffer);
    try h.expectByteDeque(
        &[_]u8{ 0xC3, 0xE2, 0x82, 0xF0, 0x9F, 0x98, 0xF0, 0x9F },
        midStream.utf8Faults,
    );
    try std.testing.expect(midStream.trailingBytes == null);

    // Truncated 3-byte and 4-byte sequences directly at EOF.
    const trunc3 = try runDecode(arena.allocator(), "\xE2\x82");
    try std.testing.expectEqualSlices(u21, &[_]u21{ 0xFFFD, 0xFFFD }, trunc3.documentBuffer);
    try h.expectByteDeque(&[_]u8{ 0xE2, 0x82 }, trunc3.utf8Faults);

    const trunc4 = try runDecode(arena.allocator(), "\xF0\x9F\x98");
    try std.testing.expectEqualSlices(
        u21,
        &[_]u21{ 0xFFFD, 0xFFFD, 0xFFFD },
        trunc4.documentBuffer,
    );
    try h.expectByteDeque(&[_]u8{ 0xF0, 0x9F, 0x98 }, trunc4.utf8Faults);
}

test "decode: UTF-8 faultReplacementOrigins distinguishes literal U+FFFD from invalid bytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const clean = try runDecode(arena.allocator(), "abc\xC3\xA9");
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{}, clean.faultReplacementOrigins);

    const literalThenFault = try runDecode(arena.allocator(), "\xEF\xBF\xBD\xFF");
    try std.testing.expectEqualSlices(u21, &[_]u21{ 0xFFFD, 0xFFFD }, literalThenFault.documentBuffer);
    try h.expectByteDeque(&[_]u8{0xFF}, literalThenFault.utf8Faults);
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
        .{ .codePoint = 0xFFFD },
        .{ .utf8Byte = 0xFF },
    }, literalThenFault.faultReplacementOrigins);

    const faultThenLiteral = try runDecode(arena.allocator(), "\xEF\xBB\xBFA\xFF\xEF\xBF\xBD\x80B");
    try std.testing.expectEqualSlices(
        u21,
        &[_]u21{ 'A', 0xFFFD, 0xFFFD, 0xFFFD, 'B' },
        faultThenLiteral.documentBuffer,
    );
    try h.expectByteDeque(&[_]u8{ 0xFF, 0x80 }, faultThenLiteral.utf8Faults);
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
        .{ .utf8Byte = 0xFF },
        .{ .codePoint = 0xFFFD },
        .{ .utf8Byte = 0x80 },
    }, faultThenLiteral.faultReplacementOrigins);
}
