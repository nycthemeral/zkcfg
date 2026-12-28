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

test "decode: UTF-8 with BOM preserves BOM and decodes all scalar widths" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const decoded = try runDecode(
        arena.allocator(),
        "\xEF\xBB\xBFA\r\n\xC3\xA9\xE2\x82\xAC\xF0\x9F\x98\x80",
    );
    const expected = [_]u21{ 'A', '\r', '\n', 0x00E9, 0x20AC, 0x1F600 };
    try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        decoded.byteOrderMark.?,
    );
    try h.expectByteDeque(&[_]u8{}, decoded.utf8Faults);
    try std.testing.expect(decoded.trailingBytes == null);
}

test "decode: invalid and truncated UTF-8 emit U+FFFD and preserve exact fault bytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const decoded = try runDecode(arena.allocator(), "A\xFF\x80B\xC3");
    const expected = [_]u21{ 'A', 0xFFFD, 0xFFFD, 'B', 0xFFFD };
    try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
    try h.expectByteDeque(&[_]u8{ 0xFF, 0x80, 0xC3 }, decoded.utf8Faults);
    try std.testing.expect(decoded.trailingBytes == null);
}

test "decode: valid UTF-16LE and UTF-16BE preserve BOM and decode surrogate pairs" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const expected = [_]u21{ 'A', 0x1F600 };

    const le = "\xFF\xFE\x41\x00\x3D\xD8\x00\xDE";
    const decodedLe = try runDecode(arena.allocator(), le);
    try std.testing.expectEqualSlices(u21, &expected, decodedLe.documentBuffer);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        decodedLe.byteOrderMark.?,
    );
    try h.expectWordDeque(&[_]u16{}, decodedLe.utf16Faults);
    try std.testing.expect(decodedLe.trailingBytes == null);

    const be = "\xFE\xFF\x00\x41\xD8\x3D\xDE\x00";
    const decodedBe = try runDecode(arena.allocator(), be);
    try std.testing.expectEqualSlices(u21, &expected, decodedBe.documentBuffer);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        decodedBe.byteOrderMark.?,
    );
    try h.expectWordDeque(&[_]u16{}, decodedBe.utf16Faults);
    try std.testing.expect(decodedBe.trailingBytes == null);
}

test "decode: invalid UTF-16 preserves exact fault code units and trailing bytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    // BOM + lone high surrogate (0xD800) + 'A' + lone low surrogate (0xDC00) + trailing 0x99
    const le = "\xFF\xFE\x00\xD8\x41\x00\x00\xDC\x99";
    const decoded = try runDecode(arena.allocator(), le);
    const expected = [_]u21{ 0xFFFD, 'A', 0xFFFD, 0xFFFD };
    try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        decoded.byteOrderMark.?,
    );
    try h.expectWordDeque(&[_]u16{ 0xD800, 0xDC00 }, decoded.utf16Faults);
    try h.expectByteDeque(&[_]u8{0x99}, decoded.trailingBytes.?);
}

test "decode: UTF-16 BOM followed only by trailing byte preserves BOM and trailing byte" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const decoded = try runDecode(arena.allocator(), "\xFE\xFF\xAB");
    const expected = [_]u21{0xFFFD};
    try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        decoded.byteOrderMark.?,
    );
    try h.expectWordDeque(&[_]u16{}, decoded.utf16Faults);
    try h.expectByteDeque(&[_]u8{0xAB}, decoded.trailingBytes.?);
}

test "decode: valid UTF-32LE and UTF-32BE preserve BOM and decode max scalar" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const expected = [_]u21{ 'A', 0x10FFFF };

    const le = "\xFF\xFE\x00\x00\x41\x00\x00\x00\xFF\xFF\x10\x00";
    const decodedLe = try runDecode(arena.allocator(), le);
    try std.testing.expectEqualSlices(u21, &expected, decodedLe.documentBuffer);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        decodedLe.byteOrderMark.?,
    );
    try h.expectDwordDeque(&[_]u32{}, decodedLe.utf32Faults);
    try std.testing.expect(decodedLe.trailingBytes == null);

    const be = "\x00\x00\xFE\xFF\x00\x00\x00\x41\x00\x10\xFF\xFF";
    const decodedBe = try runDecode(arena.allocator(), be);
    try std.testing.expectEqualSlices(u21, &expected, decodedBe.documentBuffer);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
        decodedBe.byteOrderMark.?,
    );
    try h.expectDwordDeque(&[_]u32{}, decodedBe.utf32Faults);
    try std.testing.expect(decodedBe.trailingBytes == null);
}

test "decode: invalid UTF-32 preserves exact fault dwords and trailing bytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    // BOM + U+D800 + U+110000 + 0x00200000 (overflow bit) + trailing 0xAA, 0xBB
    const be = "\x00\x00\xFE\xFF\x00\x00\xD8\x00\x00\x11\x00\x00\x00\x20\x00\x00\xAA\xBB";
    const decoded = try runDecode(arena.allocator(), be);
    const expected = [_]u21{ 0xFFFD, 0xFFFD, 0xFFFD, 0xFFFD };
    try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
        decoded.byteOrderMark.?,
    );
    try h.expectDwordDeque(&[_]u32{ 0x0000D800, 0x00110000, 0x00200000 }, decoded.utf32Faults);
    try h.expectByteDeque(&[_]u8{ 0xAA, 0xBB }, decoded.trailingBytes.?);
}
