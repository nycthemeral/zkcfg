//! Tests for the end-to-end read path specified in design.md:
//! Raw Bytes -> Decoding -> Codepoint Buffer -> Parsing -> Parsed Records.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");

const ReadResult = struct {
    decoded: zkcfg.decodeTypes.DecodedSource,
    frontmatter: zkcfg.frontmatter.Record,
};

fn decodeAndScan(
    allocator: std.mem.Allocator,
    raw: []const u8,
) !ReadResult {
    const owned = try allocator.dupe(u8, raw);
    const decoded = try zkcfg.decode.decodeSource(allocator, owned);
    const frontmatter = try zkcfg.parser.zkSourceScan(allocator, decoded.documentBuffer);
    return ReadResult{ .decoded = decoded, .frontmatter = frontmatter };
}

test "read path: UTF-8 without BOM decodes and parses losslessly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const result = try decodeAndScan(arena.allocator(), "===\nname: \xC3\xA9\n===\n");
    try std.testing.expect(result.decoded.byteOrderMark == null);
    try h.expectByteDeque(&[_]u8{}, result.decoded.utf8Faults);
    try std.testing.expect(result.decoded.trailingBytes == null);
    try std.testing.expectEqual(@as(usize, 0), result.frontmatter.alarms.items.len);
    try h.expectCodePoints("name", h.getKeyValuePair(result.frontmatter, 0).?.key.items);
    try h.expectCodePoints("\xC3\xA9", h.getKeyValuePair(result.frontmatter, 0).?.value.items);
    try h.expectLosslessReconstruction(arena.allocator(), result.decoded.documentBuffer, result.frontmatter);
}

test "read path: UTF-8 with BOM preserves BOM and parses cleanly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const result = try decodeAndScan(arena.allocator(), "\xEF\xBB\xBF===\nkey: \xF0\x9F\x98\x80\n===\n");
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        result.decoded.byteOrderMark.?,
    );
    try h.expectByteDeque(&[_]u8{}, result.decoded.utf8Faults);
    try std.testing.expectEqual(@as(usize, 0), result.frontmatter.alarms.items.len);
    try h.expectCodePoints("\xF0\x9F\x98\x80", h.getKeyValuePair(result.frontmatter, 0).?.value.items);
    try h.expectLosslessReconstruction(arena.allocator(), result.decoded.documentBuffer, result.frontmatter);
}

test "read path: UTF-16LE and UTF-16BE preserve BOM and parse surrogate pairs cleanly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const le =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00:\x00 \x00\x3D\xD8\x00\xDE\n\x00" ++
        "=\x00=\x00=\x00\n\x00";
    const leRes = try decodeAndScan(arena.allocator(), le);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        leRes.decoded.byteOrderMark.?,
    );
    try h.expectWordDeque(&[_]u16{}, leRes.decoded.utf16Faults);
    try std.testing.expect(leRes.decoded.trailingBytes == null);
    try std.testing.expectEqual(@as(usize, 0), leRes.frontmatter.alarms.items.len);
    try h.expectCodePoints("\xF0\x9F\x98\x80", h.getKeyValuePair(leRes.frontmatter, 0).?.value.items);
    try h.expectLosslessReconstruction(arena.allocator(), leRes.decoded.documentBuffer, leRes.frontmatter);

    const be =
        "\xFE\xFF" ++
        "\x00=\x00=\x00=\x00\n" ++
        "\x00k\x00:\x00 \xD8\x3D\xDE\x00\x00\n" ++
        "\x00=\x00=\x00=\x00\n";
    const beRes = try decodeAndScan(arena.allocator(), be);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        beRes.decoded.byteOrderMark.?,
    );
    try h.expectWordDeque(&[_]u16{}, beRes.decoded.utf16Faults);
    try std.testing.expect(beRes.decoded.trailingBytes == null);
    try std.testing.expectEqual(@as(usize, 0), beRes.frontmatter.alarms.items.len);
    try h.expectCodePoints("\xF0\x9F\x98\x80", h.getKeyValuePair(beRes.frontmatter, 0).?.value.items);
    try h.expectLosslessReconstruction(arena.allocator(), beRes.decoded.documentBuffer, beRes.frontmatter);
}

test "read path: UTF-32LE and UTF-32BE preserve BOM and parse cleanly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const le =
        "\xFF\xFE\x00\x00" ++
        "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
        "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00\x00\xF6\x01\x00\n\x00\x00\x00" ++
        "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00";
    const leRes = try decodeAndScan(arena.allocator(), le);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        leRes.decoded.byteOrderMark.?,
    );
    try h.expectDwordDeque(&[_]u32{}, leRes.decoded.utf32Faults);
    try std.testing.expect(leRes.decoded.trailingBytes == null);
    try std.testing.expectEqual(@as(usize, 0), leRes.frontmatter.alarms.items.len);
    try h.expectCodePoints("\xF0\x9F\x98\x80", h.getKeyValuePair(leRes.frontmatter, 0).?.value.items);
    try h.expectLosslessReconstruction(arena.allocator(), leRes.decoded.documentBuffer, leRes.frontmatter);

    const be =
        "\x00\x00\xFE\xFF" ++
        "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n" ++
        "\x00\x00\x00k\x00\x00\x00:\x00\x00\x00 \x00\x01\xF6\x00\x00\x00\x00\n" ++
        "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n";
    const beRes = try decodeAndScan(arena.allocator(), be);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
        beRes.decoded.byteOrderMark.?,
    );
    try h.expectDwordDeque(&[_]u32{}, beRes.decoded.utf32Faults);
    try std.testing.expect(beRes.decoded.trailingBytes == null);
    try std.testing.expectEqual(@as(usize, 0), beRes.frontmatter.alarms.items.len);
    try h.expectCodePoints("\xF0\x9F\x98\x80", h.getKeyValuePair(beRes.frontmatter, 0).?.value.items);
    try h.expectLosslessReconstruction(arena.allocator(), beRes.decoded.documentBuffer, beRes.frontmatter);
}

test "read path: encoding faults and trailing bytes propagate without halting parse" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const utf8Bad = try decodeAndScan(arena.allocator(), "===\nk: \xFF\n===\n");
    try h.expectByteDeque(&[_]u8{0xFF}, utf8Bad.decoded.utf8Faults);
    try std.testing.expectEqual(@as(usize, 0), utf8Bad.frontmatter.alarms.items.len);
    try std.testing.expectEqualSlices(
        zkcfg.parserTypes.CodePoint,
        &[_]zkcfg.parserTypes.CodePoint{0xFFFD},
        h.getKeyValuePair(utf8Bad.frontmatter, 0).?.value.items,
    );
    try h.expectLosslessReconstruction(arena.allocator(), utf8Bad.decoded.documentBuffer, utf8Bad.frontmatter);

    const utf16Trailing =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00:\x00 \x00v\x00\n\x00" ++
        "=\x00=\x00=\x00\n\x00\x99";
    const trailingRes = try decodeAndScan(arena.allocator(), utf16Trailing);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        trailingRes.decoded.byteOrderMark.?,
    );
    try h.expectByteDeque(&[_]u8{0x99}, trailingRes.decoded.trailingBytes.?);
    try std.testing.expect(h.countAlarm(trailingRes.frontmatter.alarms, 20) > 0);
    try h.expectLosslessReconstruction(
        arena.allocator(),
        trailingRes.decoded.documentBuffer,
        trailingRes.frontmatter,
    );

    const utf32Bad =
        "\x00\x00\xFE\xFF" ++
        "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n" ++
        "\x00\x00\x00k\x00\x00\x00:\x00\x00\x00 \x00\x11\x00\x00\x00\x00\x00\n" ++
        "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n";
    const utf32Res = try decodeAndScan(arena.allocator(), utf32Bad);
    try h.expectDwordDeque(&[_]u32{0x00110000}, utf32Res.decoded.utf32Faults);
    try std.testing.expectEqual(@as(usize, 0), utf32Res.frontmatter.alarms.items.len);
    try std.testing.expectEqualSlices(
        zkcfg.parserTypes.CodePoint,
        &[_]zkcfg.parserTypes.CodePoint{0xFFFD},
        h.getKeyValuePair(utf32Res.frontmatter, 0).?.value.items,
    );
    try h.expectLosslessReconstruction(arena.allocator(), utf32Res.decoded.documentBuffer, utf32Res.frontmatter);
}
