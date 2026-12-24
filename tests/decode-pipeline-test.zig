const std = @import("std");
const zkcfg = @import("zkcfg");

fn runDecode(
    allocator: std.mem.Allocator,
    raw: []const u8,
) !zkcfg.decodeTypes.DecodedSource {
    const owned = try allocator.dupe(u8, raw);
    return try zkcfg.decode.decodeSource(allocator, owned);
}

test "decode: empty source yields empty buffer with no faults" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const decoded = try runDecode(arena.allocator(), "");
    try std.testing.expectEqual(@as(usize, 0), decoded.documentBuffer.len);
    try std.testing.expect(decoded.byteOrderMark == null);
    try std.testing.expectEqual(@as(usize, 0), decoded.utf8Faults.len);
    try std.testing.expectEqual(@as(usize, 0), decoded.utf16Faults.len);
    try std.testing.expectEqual(@as(usize, 0), decoded.utf32Faults.len);
    try std.testing.expect(decoded.trailingBytes == null);
}

test "decode: BOM-only sources preserve BOM and yield empty payload" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
    };

    for (cases) |bom| {
        const decoded = try runDecode(arena.allocator(), bom);
        try std.testing.expectEqual(@as(usize, 0), decoded.documentBuffer.len);
        try std.testing.expectEqualSlices(u8, bom, decoded.byteOrderMark.?);
        try std.testing.expect(decoded.trailingBytes == null);
    }
}

test "decode: valid UTF-8 with multi-byte scalars and verbatim CRLF" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const decoded = try runDecode(arena.allocator(), "\xEF\xBB\xBFA\r\n\xC3\xA9\xE2\x82\xAC\xF0\x9F\x98\x80");
    const expected = [_]u21{ 'A', '\r', '\n', 0x00E9, 0x20AC, 0x1F600 };
    try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
    try std.testing.expectEqualSlices(u8, zkcfg.decodeTypes.ByteOrderMark.utf8, decoded.byteOrderMark.?);
    try std.testing.expectEqual(@as(usize, 0), decoded.utf8Faults.len);
}

test "decode: invalid UTF-8 emits U+FFFD and records faults" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const decoded = try runDecode(arena.allocator(), "A\xFF\x80B");
    const expected = [_]u21{ 'A', 0xFFFD, 0xFFFD, 'B' };
    try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
    try std.testing.expectEqual(@as(usize, 2), decoded.utf8Faults.len);
}

test "decode: valid UTF-16LE and UTF-16BE with surrogate pair" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const le = "\xFF\xFE\x41\x00\x3D\xD8\x00\xDE";
    const decodedLe = try runDecode(arena.allocator(), le);
    const expected = [_]u21{ 'A', 0x1F600 };
    try std.testing.expectEqualSlices(u21, &expected, decodedLe.documentBuffer);
    try std.testing.expectEqual(@as(usize, 0), decodedLe.utf16Faults.len);
    try std.testing.expect(decodedLe.trailingBytes == null);

    const be = "\xFE\xFF\x00\x41\xD8\x3D\xDE\x00";
    const decodedBe = try runDecode(arena.allocator(), be);
    try std.testing.expectEqualSlices(u21, &expected, decodedBe.documentBuffer);
    try std.testing.expectEqual(@as(usize, 0), decodedBe.utf16Faults.len);
    try std.testing.expect(decodedBe.trailingBytes == null);
}

test "decode: invalid UTF-16 surrogates and trailing EOF byte" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    // BOM + lone high surrogate + 'A' + lone low surrogate + 1 trailing byte
    const le = "\xFF\xFE\x00\xD8\x41\x00\x00\xDC\x99";
    const decoded = try runDecode(arena.allocator(), le);
    const expected = [_]u21{ 0xFFFD, 'A', 0xFFFD, 0xFFFD };
    try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
    try std.testing.expectEqual(@as(usize, 2), decoded.utf16Faults.len);
    try std.testing.expect(decoded.trailingBytes != null);
    try std.testing.expectEqual(@as(usize, 1), decoded.trailingBytes.?.len);
}

test "decode: valid UTF-32LE and UTF-32BE" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const le = "\xFF\xFE\x00\x00\x41\x00\x00\x00\xFF\xFF\x10\x00";
    const decodedLe = try runDecode(arena.allocator(), le);
    const expected = [_]u21{ 'A', 0x10FFFF };
    try std.testing.expectEqualSlices(u21, &expected, decodedLe.documentBuffer);
    try std.testing.expectEqual(@as(usize, 0), decodedLe.utf32Faults.len);

    const be = "\x00\x00\xFE\xFF\x00\x00\x00\x41\x00\x10\xFF\xFF";
    const decodedBe = try runDecode(arena.allocator(), be);
    try std.testing.expectEqualSlices(u21, &expected, decodedBe.documentBuffer);
    try std.testing.expectEqual(@as(usize, 0), decodedBe.utf32Faults.len);
}

test "decode: invalid UTF-32 surrogate, >U+10FFFF, overflow, and trailing bytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    // BOM + U+D800 + U+110000 + 0x00200000 (overflow bit) + 2 trailing bytes
    const be = "\x00\x00\xFE\xFF\x00\x00\xD8\x00\x00\x11\x00\x00\x00\x20\x00\x00\xAA\xBB";
    const decoded = try runDecode(arena.allocator(), be);
    const expected = [_]u21{ 0xFFFD, 0xFFFD, 0xFFFD, 0xFFFD };
    try std.testing.expectEqualSlices(u21, &expected, decoded.documentBuffer);
    try std.testing.expectEqual(@as(usize, 3), decoded.utf32Faults.len);
    try std.testing.expect(decoded.trailingBytes != null);
    try std.testing.expectEqual(@as(usize, 2), decoded.trailingBytes.?.len);
}
