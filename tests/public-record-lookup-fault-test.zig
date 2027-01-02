//! Public contract tests for fault-origin handling in record lookup and replacement.
const std = @import("std");
const zkcfg = @import("zkcfg");

test "public contract: getKeyValuePair preserves raw UTF-8 fault bytes and skips key fault origins" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const utf8NoBom = "===\nk\xFE\xEF\xBF\xBD: a\xFF\xEF\xBF\xBD\x80b\n===";
    const record = try zkcfg.parseSourceMem(allocator, utf8NoBom);
    const rawValue = (try zkcfg.getKeyValuePair(allocator, record, "k\xFE\xEF\xBF\xBD")).?;
    try std.testing.expectEqualSlices(u8, "a\xFF\xEF\xBF\xBD\x80b", rawValue);

    const rebuilt = try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.replaceKeyValuePair(allocator, record, "k\xFE\xEF\xBF\xBD", rawValue),
    );
    try std.testing.expectEqualSlices(u8, utf8NoBom, rebuilt.sourceBytes);

    const utf8Bom = "\xEF\xBB\xBF===\nk: \xFF\x80\n===";
    const bomRecord = try zkcfg.parseSourceMem(allocator, utf8Bom);
    try std.testing.expectEqualSlices(
        u8,
        "\xFF\x80",
        (try zkcfg.getKeyValuePair(allocator, bomRecord, "k")).?,
    );
}

test "public contract: getKeyValuePair and replaceKeyValuePair coerce cross-encoding faults to U+FFFD" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const utf16Le =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00\x00\xD8:\x00 \x00a\x00\x00\xDCb\x00\n\x00" ++
        "f\x00:\x00 \x00\x01\xD8\n\x00" ++
        "=\x00=\x00=\x00\x99";
    const utf16Record = try zkcfg.parseSourceMem(allocator, utf16Le);
    try std.testing.expectEqualSlices(
        u8,
        "a\xEF\xBF\xBDb",
        (try zkcfg.getKeyValuePair(allocator, utf16Record, "k\xEF\xBF\xBD")).?,
    );

    const utf16Updated = try zkcfg.replaceKeyValuePair(
        allocator,
        utf16Record,
        "k\xEF\xBF\xBD",
        "x\xFFy",
    );
    try std.testing.expectEqualSlices(
        u8,
        "x\xEF\xBF\xBDy",
        (try zkcfg.getKeyValuePair(allocator, utf16Updated, "k\xEF\xBF\xBD")).?,
    );

    const utf16Replaced = try zkcfg.writeSourceMem(allocator, utf16Updated);
    const expectedUtf16Replaced =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00\x00\xD8:\x00 \x00x\x00\xFD\xFFy\x00\n\x00" ++
        "f\x00:\x00 \x00\x01\xD8\n\x00" ++
        "=\x00=\x00=\x00\x99";
    try std.testing.expectEqualSlices(u8, expectedUtf16Replaced, utf16Replaced.sourceBytes);

    const utf32Le =
        "\xFF\xFE\x00\x00" ++
        "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
        "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00" ++
        "a\x00\x00\x00\x00\x00\x00\x80b\x00\x00\x00\n\x00\x00\x00" ++
        "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00";
    const utf32Record = try zkcfg.parseSourceMem(allocator, utf32Le);
    try std.testing.expectEqualSlices(
        u8,
        "a\xEF\xBF\xBDb",
        (try zkcfg.getKeyValuePair(allocator, utf32Record, "k")).?,
    );

    const utf16TrailingInValue =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00:\x00 \x00v\x00\x99";
    const utf16TrailingRecord = try zkcfg.parseSourceMem(allocator, utf16TrailingInValue);
    try std.testing.expectEqualSlices(
        u8,
        "v\xEF\xBF\xBD",
        (try zkcfg.getKeyValuePair(allocator, utf16TrailingRecord, "k")).?,
    );
}

test "public contract: record lookup preserves leading UTF-8 U+FEFF in keys and values" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const doc = "===\nplain: 1\n\xEF\xBB\xBFk: \xEF\xBB\xBFhello\n===";
    const record = try zkcfg.parseSourceMem(allocator, doc);

    try std.testing.expect((try zkcfg.getKeyValuePair(allocator, record, "k")) == null);
    try std.testing.expect((try zkcfg.getKeyValuePair(allocator, record, "\xEF\xBB\xBFplain")) == null);
    try std.testing.expectEqualSlices(
        u8,
        "\xEF\xBB\xBFhello",
        (try zkcfg.getKeyValuePair(allocator, record, "\xEF\xBB\xBFk")).?,
    );

    const replaced = try zkcfg.replaceKeyValuePair(
        allocator,
        record,
        "\xEF\xBB\xBFk",
        "\xEF\xBB\xBF",
    );
    try std.testing.expectEqualSlices(
        u8,
        "\xEF\xBB\xBF",
        (try zkcfg.getKeyValuePair(allocator, replaced, "\xEF\xBB\xBFk")).?,
    );
    const rebuiltReplaced = try zkcfg.writeSourceMem(allocator, replaced);
    try std.testing.expectEqualSlices(
        u8,
        "===\nplain: 1\n\xEF\xBB\xBFk: \xEF\xBB\xBF\n===",
        rebuiltReplaced.sourceBytes,
    );

    const appended = try zkcfg.appendKeyValuePair(
        allocator,
        replaced,
        "\xEF\xBB\xBF",
        "\xEF\xBB\xBFworld",
    );
    try std.testing.expectEqualSlices(
        u8,
        "\xEF\xBB\xBFworld",
        (try zkcfg.getKeyValuePair(allocator, appended, "\xEF\xBB\xBF")).?,
    );
    const rebuiltAppended = try zkcfg.writeSourceMem(allocator, appended);
    try std.testing.expectEqualSlices(
        u8,
        "===\nplain: 1\n\xEF\xBB\xBFk: \xEF\xBB\xBF\n\xEF\xBB\xBF: \xEF\xBB\xBFworld\n===",
        rebuiltAppended.sourceBytes,
    );
}

test "public contract: record lookup does not sniff UTF-16 or UTF-32 BOMs in keys or values" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const prefixes = [_][]const u8{
        "\xFF\xFEab",
        "\xFE\xFFab",
        "\xFF\xFE\x00\x00a",
        "\x00\x00\xFE\xFFa",
        "\xFF\xFEa",
        "\xFF\xFE",
    };

    const base = try zkcfg.parseSourceMem(allocator, "===\nk: old\n===");
    for (prefixes) |rawBytes| {
        const updated = try zkcfg.replaceKeyValuePair(allocator, base, "k", rawBytes);
        try std.testing.expectEqualSlices(
            u8,
            rawBytes,
            (try zkcfg.getKeyValuePair(allocator, updated, "k")).?,
        );
        const rebuilt = try zkcfg.writeSourceMem(allocator, updated);
        const expected = try std.fmt.allocPrint(allocator, "===\nk: {s}\n===", .{rawBytes});
        try std.testing.expectEqualSlices(u8, expected, rebuilt.sourceBytes);
    }

    const appended = try zkcfg.appendKeyValuePair(
        allocator,
        base,
        "\xFF\xFEk",
        "\x00\x00\xFE\xFFv",
    );
    try std.testing.expectEqualSlices(
        u8,
        "\x00\x00\xFE\xFFv",
        (try zkcfg.getKeyValuePair(allocator, appended, "\xFF\xFEk")).?,
    );
    const rebuiltAppended = try zkcfg.writeSourceMem(allocator, appended);
    try std.testing.expectEqualSlices(
        u8,
        "===\nk: old\n\xFF\xFEk: \x00\x00\xFE\xFFv\n===",
        rebuiltAppended.sourceBytes,
    );

    const utf16Le =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00:\x00 \x00o\x00\n\x00" ++
        "=\x00=\x00=\x00\x99";
    const utf16Updated = try zkcfg.replaceKeyValuePair(
        allocator,
        try zkcfg.parseSourceMem(allocator, utf16Le),
        "k",
        "\xFF\xFEa",
    );
    const utf16Rebuilt = try zkcfg.writeSourceMem(allocator, utf16Updated);
    const expectedUtf16 =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00:\x00 \x00\xFD\xFF\xFD\xFFa\x00\n\x00" ++
        "=\x00=\x00=\x00\x99";
    try std.testing.expectEqualSlices(u8, expectedUtf16, utf16Rebuilt.sourceBytes);
}

test "public contract: appendKeyValuePair keeps trailing-byte faults in place on UTF-16 and UTF-32" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    // Unclosed UTF-16LE block ending with trailing byte in k's value.
    const unclosedUtf16 =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00:\x00 \x00v\x00\x99";
    const appendedUtf16 = try zkcfg.appendKeyValuePair(
        allocator,
        try zkcfg.parseSourceMem(allocator, unclosedUtf16),
        "p",
        "2",
    );
    try std.testing.expectEqualSlices(
        u8,
        "v\xEF\xBF\xBD",
        (try zkcfg.getKeyValuePair(allocator, appendedUtf16, "k")).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "2",
        (try zkcfg.getKeyValuePair(allocator, appendedUtf16, "p")).?,
    );
    _ = try zkcfg.validateEncoding(appendedUtf16);
    try std.testing.expectEqual(
        @as(usize, 0),
        (try zkcfg.listEncodingFaults(allocator, appendedUtf16)).items.len,
    );
    const rebuiltUtf16 = try zkcfg.writeSourceMem(allocator, appendedUtf16);
    const expectedUtf16 =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00:\x00 \x00v\x00\xFD\xFF\n\x00" ++
        "p\x00:\x00 \x002\x00";
    try std.testing.expectEqualSlices(u8, expectedUtf16, rebuiltUtf16.sourceBytes);

    // Unclosed UTF-32LE block ending with trailing bytes in k's value.
    const unclosedUtf32 =
        "\xFF\xFE\x00\x00" ++
        "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
        "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00v\x00\x00\x00\xAA\xBB";
    const appendedUtf32 = try zkcfg.appendKeyValuePair(
        allocator,
        try zkcfg.parseSourceMem(allocator, unclosedUtf32),
        "p",
        "2",
    );
    try std.testing.expectEqualSlices(
        u8,
        "v\xEF\xBF\xBD",
        (try zkcfg.getKeyValuePair(allocator, appendedUtf32, "k")).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "2",
        (try zkcfg.getKeyValuePair(allocator, appendedUtf32, "p")).?,
    );
    _ = try zkcfg.validateEncoding(appendedUtf32);
    try std.testing.expectEqual(
        @as(usize, 0),
        (try zkcfg.listEncodingFaults(allocator, appendedUtf32)).items.len,
    );

    // Preceding-only UTF-16LE document ending with a trailing byte does not teleport past closing fence.
    const precedingUtf16 = "\xFF\xFEa\x00\x99";
    const fencedUtf16 = try zkcfg.appendKeyValuePair(
        allocator,
        try zkcfg.parseSourceMem(allocator, precedingUtf16),
        "p",
        "2",
    );
    _ = try zkcfg.validateEncoding(fencedUtf16);
    try std.testing.expectEqual(
        @as(usize, 0),
        (try zkcfg.listEncodingFaults(allocator, fencedUtf16)).items.len,
    );
    try std.testing.expectEqualSlices(
        u8,
        "2",
        (try zkcfg.getKeyValuePair(allocator, fencedUtf16, "p")).?,
    );
    const rebuiltFenced = try zkcfg.writeSourceMem(allocator, fencedUtf16);
    const expectedFenced =
        "\xFF\xFE" ++
        "a\x00\xFD\xFF\n\x00" ++
        "=\x00=\x00=\x00\n\x00" ++
        "p\x00:\x00 \x002\x00\n\x00" ++
        "=\x00=\x00=\x00";
    try std.testing.expectEqualSlices(u8, expectedFenced, rebuiltFenced.sourceBytes);

    // Closed UTF-16LE block with EOF trailing byte keeps raw trailing byte at EOF when inserting before fence.
    const closedUtf16 =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00:\x00 \x00v\x00\n\x00" ++
        "=\x00=\x00=\x00\x99";
    const insertedUtf16 = try zkcfg.appendKeyValuePair(
        allocator,
        try zkcfg.parseSourceMem(allocator, closedUtf16),
        "p",
        "2",
    );
    const rebuiltInserted = try zkcfg.writeSourceMem(allocator, insertedUtf16);
    const expectedInserted =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00:\x00 \x00v\x00\n\x00" ++
        "p\x00:\x00 \x002\x00\n\x00" ++
        "=\x00=\x00=\x00\x99";
    try std.testing.expectEqualSlices(u8, expectedInserted, rebuiltInserted.sourceBytes);
}

test "public contract: record lookup distinguishes distinct UTF-8 fault keys and literal U+FFFD" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const doc = "===\nk\x80: a\nk\xFF: b\nk\xEF\xBF\xBD: c\n===";
    const record = try zkcfg.parseSourceMem(allocator, doc);

    try std.testing.expectEqualSlices(u8, "a", (try zkcfg.getKeyValuePair(allocator, record, "k\x80")).?);
    try std.testing.expectEqualSlices(u8, "b", (try zkcfg.getKeyValuePair(allocator, record, "k\xFF")).?);
    try std.testing.expectEqualSlices(u8, "c", (try zkcfg.getKeyValuePair(allocator, record, "k\xEF\xBF\xBD")).?);
    try std.testing.expect((try zkcfg.getKeyValuePair(allocator, record, "k\x81")) == null);

    const replaced = try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.replaceKeyValuePair(allocator, record, "k\xFF", "updated"),
    );
    try std.testing.expectEqualSlices(
        u8,
        "===\nk\x80: a\nk\xFF: updated\nk\xEF\xBF\xBD: c\n===",
        replaced.sourceBytes,
    );

    const utf16Le =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00\x00\xD8:\x00 \x00v\x00\n\x00" ++
        "=\x00=\x00=\x00";
    const utf16Record = try zkcfg.parseSourceMem(allocator, utf16Le);
    try std.testing.expectEqualSlices(
        u8,
        "v",
        (try zkcfg.getKeyValuePair(allocator, utf16Record, "k\xEF\xBF\xBD")).?,
    );
    try std.testing.expect((try zkcfg.getKeyValuePair(allocator, utf16Record, "k\xFF")) == null);
}

test "public contract: duplicate keys return first on get and overwrite all on replace" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const record = try zkcfg.parseSourceMem(allocator, "===\nhost: 1\nhost: 2\n===");
    try std.testing.expectEqualSlices(u8, "1", (try zkcfg.getKeyValuePair(allocator, record, "host")).?);

    const replaced = try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.replaceKeyValuePair(allocator, record, "host", "3"),
    );
    try std.testing.expectEqualSlices(u8, "===\nhost: 3\nhost: 3\n===", replaced.sourceBytes);
}
