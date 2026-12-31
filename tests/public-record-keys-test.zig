//! Public contract tests for listKeys.
const std = @import("std");
const zkcfg = @import("zkcfg");

test "public contract: listKeys returns empty list for empty and key-free documents" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const emptyDoc = try zkcfg.parseSourceMem(allocator, "");
    try std.testing.expectEqual(@as(usize, 0), (try zkcfg.listKeys(allocator, emptyDoc)).items.len);

    const emptyFence = try zkcfg.parseSourceMem(allocator, "===\n===");
    try std.testing.expectEqual(@as(usize, 0), (try zkcfg.listKeys(allocator, emptyFence)).items.len);

    const blankFence = try zkcfg.parseSourceMem(allocator, "===\n\n===");
    try std.testing.expectEqual(@as(usize, 0), (try zkcfg.listKeys(allocator, blankFence)).items.len);
}

test "public contract: listKeys returns keys in source order including Unicode and colons" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const record = try zkcfg.parseSourceMem(
        allocator,
        "===\nServer Host: 0.0.0.0\ncaf\xC3\xA9: espresso\nns:key:: value\n===",
    );
    const keys = try zkcfg.listKeys(allocator, record);

    try std.testing.expectEqual(@as(usize, 3), keys.items.len);
    try std.testing.expectEqualSlices(u8, "Server Host", keys.items[0]);
    try std.testing.expectEqualSlices(u8, "caf\xC3\xA9", keys.items[1]);
    try std.testing.expectEqualSlices(u8, "ns:key:", keys.items[2]);

    try std.testing.expectEqualSlices(
        u8,
        "0.0.0.0",
        (try zkcfg.getKeyValuePair(allocator, record, keys.items[0])).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "espresso",
        (try zkcfg.getKeyValuePair(allocator, record, keys.items[1])).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "value",
        (try zkcfg.getKeyValuePair(allocator, record, keys.items[2])).?,
    );
}

test "public contract: listKeys retains duplicates and empty keys while skipping missing-separator lines" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const record = try zkcfg.parseSourceMem(
        allocator,
        "===\nhost: 0.0.0.0\nmalformed\nhost:\nhost:\tval\n: orphan\nempty: \nhost: 127.0.0.1\n===",
    );
    const keys = try zkcfg.listKeys(allocator, record);

    try std.testing.expectEqual(@as(usize, 4), keys.items.len);
    try std.testing.expectEqualSlices(u8, "host", keys.items[0]);
    try std.testing.expectEqualSlices(u8, "", keys.items[1]);
    try std.testing.expectEqualSlices(u8, "empty", keys.items[2]);
    try std.testing.expectEqualSlices(u8, "host", keys.items[3]);

    try std.testing.expectEqualSlices(
        u8,
        "orphan",
        (try zkcfg.getKeyValuePair(allocator, record, keys.items[1])).?,
    );
}

test "public contract: listKeys preserves UTF-8 fault bytes and coerces UTF-16 and UTF-32 faults" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const utf8Doc = "===\nk\xFE\xEF\xBF\xBD: v\xFF\x80\nk\x80: v2\n===";
    const utf8Record = try zkcfg.parseSourceMem(allocator, utf8Doc);
    const utf8Keys = try zkcfg.listKeys(allocator, utf8Record);

    try std.testing.expectEqual(@as(usize, 2), utf8Keys.items.len);
    try std.testing.expectEqualSlices(u8, "k\xFE\xEF\xBF\xBD", utf8Keys.items[0]);
    try std.testing.expectEqualSlices(u8, "k\x80", utf8Keys.items[1]);
    try std.testing.expectEqualSlices(
        u8,
        "v\xFF\x80",
        (try zkcfg.getKeyValuePair(allocator, utf8Record, utf8Keys.items[0])).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "v2",
        (try zkcfg.getKeyValuePair(allocator, utf8Record, utf8Keys.items[1])).?,
    );

    const utf16Le =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00\x00\xD8:\x00 \x00v\x00\n\x00" ++
        "=\x00=\x00=\x00";
    const utf16Record = try zkcfg.parseSourceMem(allocator, utf16Le);
    const utf16Keys = try zkcfg.listKeys(allocator, utf16Record);

    try std.testing.expectEqual(@as(usize, 1), utf16Keys.items.len);
    try std.testing.expectEqualSlices(u8, "k\xEF\xBF\xBD", utf16Keys.items[0]);
    try std.testing.expectEqualSlices(
        u8,
        "v",
        (try zkcfg.getKeyValuePair(allocator, utf16Record, utf16Keys.items[0])).?,
    );

    const utf32Le =
        "\xFF\xFE\x00\x00" ++
        "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
        "k\x00\x00\x00\x00\x00\x00\x80:\x00\x00\x00 \x00\x00\x00v\x00\x00\x00\n\x00\x00\x00" ++
        "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00";
    const utf32Record = try zkcfg.parseSourceMem(allocator, utf32Le);
    const utf32Keys = try zkcfg.listKeys(allocator, utf32Record);

    try std.testing.expectEqual(@as(usize, 1), utf32Keys.items.len);
    try std.testing.expectEqualSlices(u8, "k\xEF\xBF\xBD", utf32Keys.items[0]);
    try std.testing.expectEqualSlices(
        u8,
        "v",
        (try zkcfg.getKeyValuePair(allocator, utf32Record, utf32Keys.items[0])).?,
    );
}

test "public contract: listKeys handles indented keys, unclosed blocks, and leading U+FEFF" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const record = try zkcfg.parseSourceMem(
        allocator,
        "===\n  indented: 1\n\xEF\xBB\xBFbomkey: 2",
    );
    const keys = try zkcfg.listKeys(allocator, record);

    try std.testing.expectEqual(@as(usize, 2), keys.items.len);
    try std.testing.expectEqualSlices(u8, "indented", keys.items[0]);
    try std.testing.expectEqualSlices(u8, "\xEF\xBB\xBFbomkey", keys.items[1]);
    try std.testing.expectEqualSlices(
        u8,
        "1",
        (try zkcfg.getKeyValuePair(allocator, record, keys.items[0])).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "2",
        (try zkcfg.getKeyValuePair(allocator, record, keys.items[1])).?,
    );
}

test "public contract: listKeys stays current across create, append, replace, manual edit, and file load" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const created = try zkcfg.createKeyValuePair(allocator, "title", "app");
    const createdKeys = try zkcfg.listKeys(allocator, created);
    try std.testing.expectEqual(@as(usize, 1), createdKeys.items.len);
    try std.testing.expectEqualSlices(u8, "title", createdKeys.items[0]);

    const appended = try zkcfg.appendKeyValuePair(allocator, created, "port", "8080");
    const appendedKeys = try zkcfg.listKeys(allocator, appended);
    try std.testing.expectEqual(@as(usize, 2), appendedKeys.items.len);
    try std.testing.expectEqualSlices(u8, "title", appendedKeys.items[0]);
    try std.testing.expectEqualSlices(u8, "port", appendedKeys.items[1]);

    const replaced = try zkcfg.replaceKeyValuePair(allocator, appended, "title", "updated");
    const replacedKeys = try zkcfg.listKeys(allocator, replaced);
    try std.testing.expectEqual(@as(usize, 2), replacedKeys.items.len);
    try std.testing.expectEqualSlices(u8, "title", replacedKeys.items[0]);
    try std.testing.expectEqualSlices(u8, "port", replacedKeys.items[1]);

    const filePath = try std.fs.path.join(
        allocator,
        &.{ ".zig-cache", "tmp", &tmp.sub_path, "keys.zk" },
    );
    _ = try zkcfg.createSourceFile(allocator, std.testing.io, filePath, replaced);

    const reloaded = try zkcfg.parseSourceFile(allocator, std.testing.io, filePath);
    const reloadedKeys = try zkcfg.listKeys(allocator, reloaded);
    try std.testing.expectEqual(@as(usize, 2), reloadedKeys.items.len);
    try std.testing.expectEqualSlices(u8, "title", reloadedKeys.items[0]);
    try std.testing.expectEqualSlices(u8, "port", reloadedKeys.items[1]);

    for (reloaded.slots.items) |*slot| {
        if (slot.keyValuePair) |*pair| {
            pair.key = .empty;
            for ([_]u21{ 'n', 'a', 'm', 'e' }) |cp| {
                try pair.key.append(allocator, cp);
            }
            break;
        }
    }
    const editedKeys = try zkcfg.listKeys(allocator, reloaded);
    try std.testing.expectEqual(@as(usize, 2), editedKeys.items.len);
    try std.testing.expectEqualSlices(u8, "name", editedKeys.items[0]);
    try std.testing.expectEqualSlices(u8, "port", editedKeys.items[1]);
}
