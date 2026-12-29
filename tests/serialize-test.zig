//! Tests for serializing reconciled zkcfg records back into codepoint buffers.
const std = @import("std");
const zkcfg = @import("zkcfg");
const rh = @import("reconcile-helpers.zig");

fn expectRoundTrip(
    allocator: std.mem.Allocator,
    raw: []const u8,
) !zkcfg.serializeTypes.SerializedZkcfgRecord {
    const run = try rh.decodeParseAndReconcile(allocator, raw);
    const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, run.reconciled);

    try std.testing.expectEqualSlices(
        zkcfg.parserTypes.CodePoint,
        run.expected,
        serialized.documentBuffer,
    );
    try std.testing.expectEqualSlices(
        zkcfg.parserTypes.CodePoint,
        serialized.codePoints.items,
        serialized.documentBuffer,
    );
    if (run.reconciled.byteOrderMark) |expectedBom| {
        try std.testing.expectEqualSlices(u8, expectedBom, serialized.byteOrderMark.?);
    } else {
        try std.testing.expect(serialized.byteOrderMark == null);
    }

    return serialized;
}

test "serialize: valid frontmatter preserves codepoints and UTF-8 BOM" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const serialized = try expectRoundTrip(
        arena.allocator(),
        "\xEF\xBB\xBF===\ntitle: zkcfg\ncount: 42\n===\n",
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        serialized.byteOrderMark.?,
    );
}

test "serialize: empty document produces empty codepoint buffer and null BOM" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const serialized = try expectRoundTrip(arena.allocator(), "");
    try std.testing.expectEqual(@as(usize, 0), serialized.documentBuffer.len);
    try std.testing.expectEqual(@as(usize, 0), serialized.codePoints.items.len);
    try std.testing.expect(serialized.byteOrderMark == null);
}

test "serialize: all nine slot kinds round-trip in exact document order" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    _ = try expectRoundTrip(
        arena.allocator(),
        " hi\n\n ===\n\tk: v\r===\r\n\n\tpost\r",
    );
}

test "serialize: standalone CR, LF, and CRLF line endings round-trip across all sections" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    _ = try expectRoundTrip(
        arena.allocator(),
        "\n\r\r\n===\rk: v\n===\r\n\n\r\r\n",
    );
}

test "serialize: leading spaces and tabs round-trip across all sections" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    _ = try expectRoundTrip(
        arena.allocator(),
        " \t\n \tpre\n\t ===\n \t\n \tk: v\n\t ===\n \t\n \tpost",
    );
}

test "serialize: interrupted and partial opening and closing indicators round-trip" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        "=",
        "==",
        "===",
        "=a",
        "==b",
        "=a=b",
        "=a=b=c",
        "=== \ttrailing\n",
        "= =\tx\n===\nk: v\n= =\ty\n===\n",
        "=\n==\n=a=b\n=a=b=c\n=d\n==\n=e=f\n=g=h=i\n=j\n",
    };

    for (cases) |raw| {
        _ = try expectRoundTrip(arena.allocator(), raw);
    }
}

test "serialize: malformed and duplicate key-value pairs round-trip losslessly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    _ = try expectRoundTrip(
        arena.allocator(),
        "===\nplain\nk:v\nk:\n: val\nempty: \na:b: c: d\na: 1\na: 2\n===\n",
    );
}

test "serialize: preceding-only, unclosed, empty-fence, and multi-fence documents round-trip" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        "ab\n\nc",
        "===\nk: v",
        "===\n===\n",
        "===\n\n===\n",
        "===\na: 1\n===\n===\nb: 2\n===\n",
        "hi\r\n\r\n===\r\n\r\n===\r\n\r\npost",
    };

    for (cases) |raw| {
        _ = try expectRoundTrip(arena.allocator(), raw);
    }
}

test "serialize: UTF-8, UTF-16, and UTF-32 inputs preserve BOM, Unicode, and replacement characters" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const utf8Bad = try expectRoundTrip(
        arena.allocator(),
        "===\nk: \xC3\xA9\xFF\n===\n",
    );
    try std.testing.expect(utf8Bad.byteOrderMark == null);

    const utf16LeBad = try expectRoundTrip(
        arena.allocator(),
        "\xFF\xFE" ++
            "=\x00=\x00=\x00\n\x00" ++
            "k\x00:\x00 \x00\x00\xD8\n\x00" ++
            "=\x00=\x00=\x00\n\x00\x99",
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        utf16LeBad.byteOrderMark.?,
    );

    const utf16Be = try expectRoundTrip(
        arena.allocator(),
        "\xFE\xFF" ++
            "\x00=\x00=\x00=\x00\n" ++
            "\x00k\x00:\x00 \xD8\x3D\xDE\x00\x00\n" ++
            "\x00=\x00=\x00=\x00\n",
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        utf16Be.byteOrderMark.?,
    );

    const utf32Le = try expectRoundTrip(
        arena.allocator(),
        "\xFF\xFE\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
            "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00\x00\xF6\x01\x00\n\x00\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00",
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        utf32Le.byteOrderMark.?,
    );

    const utf32BeBad = try expectRoundTrip(
        arena.allocator(),
        "\x00\x00\xFE\xFF" ++
            "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n" ++
            "\x00\x00\x00k\x00\x00\x00:\x00\x00\x00 \x00\x11\x00\x00\x00\x00\x00\n" ++
            "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\xAA\xBB",
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
        utf32BeBad.byteOrderMark.?,
    );
}

test "serialize: complex mixed interrupted inputs round-trip losslessly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        " === \tx\r\n\tplain\r\n: val\r\nempty: \r\n === \ty\r\n",
        "===\n=key: value\n===\n",
        "\t \r\r\n\n =a=b=c \t\r \tk: v\r\n\t =x=y=z\n\r \tpost\r",
    };

    for (cases) |raw| {
        _ = try expectRoundTrip(arena.allocator(), raw);
    }
}
