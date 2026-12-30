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
