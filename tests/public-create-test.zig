//! Public contract tests for createKeyValuePair and createSourceFile.
const std = @import("std");
const zkcfg = @import("zkcfg");

test "public contract: createKeyValuePair builds canonical fenced record from first pair" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const record = try zkcfg.createKeyValuePair(allocator, "title", "app");
    try std.testing.expect(record.byteOrderMark == null);
    _ = try zkcfg.validateEncoding(record);
    const faults = try zkcfg.listEncodingFaults(allocator, record);
    try std.testing.expectEqual(@as(usize, 0), faults.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.alarms.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.bufferStart.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), record.bufferStart.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), record.bufferEnd.lineNumber);
    try std.testing.expectEqual(@as(usize, 3), record.bufferEnd.columnNumber);
    try std.testing.expectEqual(@as(usize, 5), record.slots.items.len);
    try std.testing.expect(record.slots.items[0].openingIndicator != null);
    try std.testing.expectEqual(@as(usize, 0), record.slots.items[0].position.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), record.slots.items[0].position.columnNumber);
    try std.testing.expect(record.slots.items[2].keyValuePair != null);
    try std.testing.expectEqual(@as(usize, 1), record.slots.items[2].position.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), record.slots.items[2].position.columnNumber);
    try std.testing.expect(record.slots.items[4].closingIndicator != null);
    try std.testing.expectEqual(@as(usize, 2), record.slots.items[4].position.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), record.slots.items[4].position.columnNumber);

    try std.testing.expectEqualSlices(
        u8,
        "app",
        (try zkcfg.getKeyValuePair(allocator, record, "title")).?,
    );

    const rebuilt = try zkcfg.writeSourceMem(allocator, record);
    try std.testing.expectEqualSlices(u8, "===\ntitle: app\n===", rebuilt.sourceBytes);
}

test "public contract: createKeyValuePair chains with appendKeyValuePair and replaceKeyValuePair" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const record = try zkcfg.replaceKeyValuePair(
        allocator,
        try zkcfg.appendKeyValuePair(
            allocator,
            try zkcfg.createKeyValuePair(allocator, "title", "app"),
            "port",
            "8080",
        ),
        "title",
        "updated",
    );

    try std.testing.expectEqual(@as(usize, 0), record.alarms.items.len);
    const rebuilt = try zkcfg.writeSourceMem(allocator, record);
    try std.testing.expectEqualSlices(
        u8,
        "===\ntitle: updated\nport: 8080\n===",
        rebuilt.sourceBytes,
    );
}

test "public contract: createKeyValuePair handles Unicode, raw values, and colons in keys" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const record = try zkcfg.createKeyValuePair(
        allocator,
        "ns:caf\xC3\xA9:",
        " raw: === \t \xF0\x9F\x98\x80 ",
    );
    try std.testing.expectEqual(@as(usize, 0), record.alarms.items.len);
    try std.testing.expectEqualSlices(
        u8,
        " raw: === \t \xF0\x9F\x98\x80 ",
        (try zkcfg.getKeyValuePair(allocator, record, "ns:caf\xC3\xA9:")).?,
    );

    const rebuilt = try zkcfg.writeSourceMem(allocator, record);
    try std.testing.expectEqualSlices(
        u8,
        "===\nns:caf\xC3\xA9::  raw: === \t \xF0\x9F\x98\x80 \n===",
        rebuilt.sourceBytes,
    );
}

test "public contract: createKeyValuePair preserves UTF-8 faults, U+FFFD, and BOM-like prefixes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const faulty = try zkcfg.createKeyValuePair(
        allocator,
        "k\xFE\xEF\xBF\xBD",
        "a\xFF\xEF\xBF\xBD\x80b",
    );
    try std.testing.expectEqual(@as(usize, 0), faulty.alarms.items.len);
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf8Fault,
        zkcfg.validateEncoding(faulty),
    );
    const faultyList = try zkcfg.listEncodingFaults(allocator, faulty);
    try std.testing.expectEqual(@as(usize, 3), faultyList.items.len);
    try std.testing.expectEqualSlices(
        u8,
        "a\xFF\xEF\xBF\xBD\x80b",
        (try zkcfg.getKeyValuePair(allocator, faulty, "k\xFE\xEF\xBF\xBD")).?,
    );
    const faultyRebuilt = try zkcfg.writeSourceMem(allocator, faulty);
    try std.testing.expectEqualSlices(
        u8,
        "===\nk\xFE\xEF\xBF\xBD: a\xFF\xEF\xBF\xBD\x80b\n===",
        faultyRebuilt.sourceBytes,
    );

    const bomLike = try zkcfg.createKeyValuePair(
        allocator,
        "\xEF\xBB\xBFk",
        "\xFF\xFEv",
    );
    try std.testing.expect(bomLike.byteOrderMark == null);
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf8Fault,
        zkcfg.validateEncoding(bomLike),
    );
    const bomLikeFaults = try zkcfg.listEncodingFaults(allocator, bomLike);
    try std.testing.expectEqual(@as(usize, 2), bomLikeFaults.items.len);
    try std.testing.expectEqualSlices(
        u8,
        "\xFF\xFEv",
        (try zkcfg.getKeyValuePair(allocator, bomLike, "\xEF\xBB\xBFk")).?,
    );
    const bomLikeRebuilt = try zkcfg.writeSourceMem(allocator, bomLike);
    try std.testing.expectEqualSlices(
        u8,
        "===\n\xEF\xBB\xBFk: \xFF\xFEv\n===",
        bomLikeRebuilt.sourceBytes,
    );
}

test "public contract: createKeyValuePair rejects malformed keys and values" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.EmptyKey,
        zkcfg.createKeyValuePair(allocator, "", "value"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyStartsWithLeadingWhitespace,
        zkcfg.createKeyValuePair(allocator, " port", "8080"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyStartsWithLeadingWhitespace,
        zkcfg.createKeyValuePair(allocator, "\tport", "8080"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyStartsWithClosingIndicator,
        zkcfg.createKeyValuePair(allocator, "=port", "8080"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyStartsWithClosingIndicator,
        zkcfg.createKeyValuePair(allocator, "===", "8080"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyContainsSeparator,
        zkcfg.createKeyValuePair(allocator, "a: b", "value"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyContainsLineEnding,
        zkcfg.createKeyValuePair(allocator, "a\nb", "value"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyContainsLineEnding,
        zkcfg.createKeyValuePair(allocator, "a\rb", "value"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.EmptyValue,
        zkcfg.createKeyValuePair(allocator, "port", ""),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.ValueContainsLineEnding,
        zkcfg.createKeyValuePair(allocator, "port", "8080\nextra: 1"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.ValueContainsLineEnding,
        zkcfg.createKeyValuePair(allocator, "port", "8080\r==="),
    );
}

test "public contract: createSourceFile creates new files via relative and absolute paths" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const record = try zkcfg.appendKeyValuePair(
        allocator,
        try zkcfg.createKeyValuePair(allocator, "title", "app"),
        "port",
        "8080",
    );

    const relPath = try std.fs.path.join(
        allocator,
        &.{ ".zig-cache", "tmp", &tmp.sub_path, "created-rel.zk" },
    );
    const createdRel = try zkcfg.createSourceFile(allocator, std.testing.io, relPath, record);
    try std.testing.expectEqualSlices(u8, "===\ntitle: app\nport: 8080\n===", createdRel.sourceBytes);

    const tmpAbs = try tmp.dir.realPathFileAlloc(std.testing.io, ".", allocator);
    const absPath = try std.fs.path.join(allocator, &.{ tmpAbs, "created-abs.zk" });
    const createdAbs = try zkcfg.createSourceFile(allocator, std.testing.io, absPath, record);
    try std.testing.expectEqualSlices(u8, "===\ntitle: app\nport: 8080\n===", createdAbs.sourceBytes);

    const reloaded = try zkcfg.parseSourceFile(allocator, std.testing.io, absPath);
    try std.testing.expectEqual(@as(usize, 0), reloaded.alarms.items.len);
    try std.testing.expectEqualSlices(
        u8,
        "app",
        (try zkcfg.getKeyValuePair(allocator, reloaded, "title")).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "8080",
        (try zkcfg.getKeyValuePair(allocator, reloaded, "port")).?,
    );
}

test "public contract: createSourceFile fails with PathAlreadyExists without modifying existing file" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const existingData = "===\ntitle: original\n===";
    try tmp.dir.writeFile(std.testing.io, .{
        .sub_path = "existing.zk",
        .data = existingData,
    });
    const absPath = try tmp.dir.realPathFileAlloc(std.testing.io, "existing.zk", allocator);

    const newRecord = try zkcfg.createKeyValuePair(allocator, "title", "overwritten");
    try std.testing.expectError(
        error.PathAlreadyExists,
        zkcfg.createSourceFile(allocator, std.testing.io, absPath, newRecord),
    );

    const onDisk = try tmp.dir.readFileAlloc(
        std.testing.io,
        "existing.zk",
        allocator,
        zkcfg.decodeTypes.ReadLimit.unlimited,
    );
    try std.testing.expectEqualSlices(u8, existingData, onDisk);
}

test "public contract: createSourceFile returns FileNotFound for missing parent directory" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const record = try zkcfg.createKeyValuePair(allocator, "title", "app");
    const badPath = try std.fs.path.join(
        allocator,
        &.{ ".zig-cache", "tmp", &tmp.sub_path, "missing-dir", "new.zk" },
    );
    try std.testing.expectError(
        error.FileNotFound,
        zkcfg.createSourceFile(allocator, std.testing.io, badPath, record),
    );
}
