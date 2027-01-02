//! Public contract tests for record lookup and replacement.
const std = @import("std");
const zkcfg = @import("zkcfg");

test "public contract: write default config, read values, read user edits, and replace value" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const filePath = try std.fs.path.join(
        allocator,
        &.{ ".zig-cache", "tmp", &tmp.sub_path, "config.zk" },
    );

    const written = try zkcfg.writeSourceFile(
        allocator,
        std.testing.io,
        filePath,
        try zkcfg.parseSourceMem(allocator, "===\ntitle: app\nport: 8080\n==="),
    );
    try std.testing.expectEqualSlices(u8, "===\ntitle: app\nport: 8080\n===", written.sourceBytes);

    const initialRecord = try zkcfg.parseSourceFile(allocator, std.testing.io, filePath);
    try std.testing.expectEqualSlices(
        u8,
        "app",
        (try zkcfg.getKeyValuePair(allocator, initialRecord, "title")).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "8080",
        (try zkcfg.getKeyValuePair(allocator, initialRecord, "port")).?,
    );
    try std.testing.expect((try zkcfg.getKeyValuePair(allocator, initialRecord, "missing")) == null);

    try tmp.dir.writeFile(std.testing.io, .{
        .sub_path = "config.zk",
        .data = "===\ntitle: user edited title\nport: 9090\n===",
    });

    const editedRecord = try zkcfg.parseSourceFile(allocator, std.testing.io, filePath);
    try std.testing.expectEqualSlices(
        u8,
        "user edited title",
        (try zkcfg.getKeyValuePair(allocator, editedRecord, "title")).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "9090",
        (try zkcfg.getKeyValuePair(allocator, editedRecord, "port")).?,
    );

    const saved = try zkcfg.writeSourceFile(
        allocator,
        std.testing.io,
        filePath,
        try zkcfg.replaceKeyValuePair(allocator, editedRecord, "port", "3000"),
    );
    try std.testing.expectEqualSlices(
        u8,
        "===\ntitle: user edited title\nport: 3000\n===",
        saved.sourceBytes,
    );

    const reloaded = try zkcfg.parseSourceFile(allocator, std.testing.io, filePath);
    try std.testing.expectEqualSlices(
        u8,
        "3000",
        (try zkcfg.getKeyValuePair(allocator, reloaded, "port")).?,
    );
}

test "public contract: getKeyValuePair handles Unicode, raw values, empty values, malformed lines" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const record = try zkcfg.parseSourceMem(
        allocator,
        "===\ncaf\xC3\xA9:  raw: value \xF0\x9F\x98\x80 \nempty: \nmalformed\n===",
    );

    try std.testing.expectEqualSlices(
        u8,
        " raw: value \xF0\x9F\x98\x80 ",
        (try zkcfg.getKeyValuePair(allocator, record, "caf\xC3\xA9")).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "",
        (try zkcfg.getKeyValuePair(allocator, record, "empty")).?,
    );
    try std.testing.expect(
        (try zkcfg.getKeyValuePair(allocator, record, "malformed")) == null,
    );
}

test "public contract: replaceKeyValuePair leaves unmatched records unchanged" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const original = "===\ntitle: zkcfg\n===";
    const rebuilt = try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.replaceKeyValuePair(
            allocator,
            try zkcfg.parseSourceMem(allocator, original),
            "missing",
            "value",
        ),
    );
    try std.testing.expectEqualSlices(u8, original, rebuilt.sourceBytes);
}

test "public contract: replaceKeyValuePair preserves encoding, BOM, line endings, and faults" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const utf16Le =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\r\x00\n\x00" ++
        "k\x00:\x00 \x00o\x00l\x00d\x00\r\x00\n\x00" ++
        "f\x00:\x00 \x00\x00\xD8\r\x00\n\x00" ++
        "=\x00=\x00=\x00\x99";
    const expectedUtf16Le =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\r\x00\n\x00" ++
        "k\x00:\x00 \x00n\x00e\x00w\x00\r\x00\n\x00" ++
        "f\x00:\x00 \x00\x00\xD8\r\x00\n\x00" ++
        "=\x00=\x00=\x00\x99";

    const rebuilt = try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.replaceKeyValuePair(
            allocator,
            try zkcfg.parseSourceMem(allocator, utf16Le),
            "k",
            "new",
        ),
    );
    try std.testing.expectEqualSlices(u8, expectedUtf16Le, rebuilt.sourceBytes);

    const utf8FaultyKey = "===\nk\xFF: old\n===";
    const rebuiltFaultyKey = try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.replaceKeyValuePair(
            allocator,
            try zkcfg.parseSourceMem(allocator, utf8FaultyKey),
            "k\xFF",
            "new",
        ),
    );
    try std.testing.expectEqualSlices(u8, "===\nk\xFF: new\n===", rebuiltFaultyKey.sourceBytes);
}

test "public contract: appendKeyValuePair builds fenced block from empty record and chains updates" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const built = try zkcfg.appendKeyValuePair(
        allocator,
        try zkcfg.appendKeyValuePair(
            allocator,
            try zkcfg.appendKeyValuePair(
                allocator,
                try zkcfg.parseSourceMem(allocator, ""),
                "title",
                "app",
            ),
            "port",
            "8080",
        ),
        "title",
        "updated",
    );

    const written = try zkcfg.writeSourceMem(allocator, built);
    try std.testing.expectEqualSlices(u8, "===\ntitle: updated\nport: 8080\n===", written.sourceBytes);

    const reloaded = try zkcfg.parseSourceMem(allocator, written.sourceBytes);
    try std.testing.expectEqual(@as(usize, 0), reloaded.alarms.items.len);
    try std.testing.expectEqualSlices(
        u8,
        "updated",
        (try zkcfg.getKeyValuePair(allocator, reloaded, "title")).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "8080",
        (try zkcfg.getKeyValuePair(allocator, reloaded, "port")).?,
    );
}

test "public contract: appendKeyValuePair inserts before closing fence preserving CRLF and BOM" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const input = "\xEF\xBB\xBF===\r\ntitle: app\r\n===";
    const rebuilt = try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.appendKeyValuePair(
            allocator,
            try zkcfg.parseSourceMem(allocator, input),
            "port",
            "8080",
        ),
    );
    try std.testing.expectEqualSlices(
        u8,
        "\xEF\xBB\xBF===\r\ntitle: app\r\nport: 8080\r\n===",
        rebuilt.sourceBytes,
    );
}

test "public contract: appendKeyValuePair preserves CR-only line endings" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const closed = try zkcfg.appendKeyValuePair(
        allocator,
        try zkcfg.parseSourceMem(allocator, "===\rtitle: app\r==="),
        "port",
        "8080",
    );
    const closedBytes = try zkcfg.writeSourceMem(allocator, closed);
    try std.testing.expectEqualSlices(u8, "===\rtitle: app\rport: 8080\r===", closedBytes.sourceBytes);
    try std.testing.expectEqual(@as(usize, 0), closed.alarms.items.len);

    const unclosed = try zkcfg.appendKeyValuePair(
        allocator,
        try zkcfg.parseSourceMem(allocator, "===\rtitle: app"),
        "port",
        "8080",
    );
    const unclosedBytes = try zkcfg.writeSourceMem(allocator, unclosed);
    try std.testing.expectEqualSlices(u8, "===\rtitle: app\rport: 8080", unclosedBytes.sourceBytes);
}

test "public contract: appendKeyValuePair appends at EOF on unclosed block preserving ALARM-0024" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const rebuilt = try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.appendKeyValuePair(
            allocator,
            try zkcfg.parseSourceMem(allocator, "===\ntitle: app"),
            "port",
            "8080",
        ),
    );
    try std.testing.expectEqualSlices(u8, "===\ntitle: app\nport: 8080", rebuilt.sourceBytes);

    const reloaded = try zkcfg.parseSourceMem(allocator, rebuilt.sourceBytes);
    try std.testing.expectEqual(@as(usize, 1), reloaded.alarms.items.len);
    try std.testing.expectEqual(@as(usize, 24), reloaded.alarms.items[0].id);
}

test "public contract: appendKeyValuePair inserts into empty fenced block and preceding-only doc" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const fromEmptyFence = try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.appendKeyValuePair(
            allocator,
            try zkcfg.parseSourceMem(allocator, "===\n==="),
            "title",
            "app",
        ),
    );
    try std.testing.expectEqualSlices(u8, "===\ntitle: app\n===", fromEmptyFence.sourceBytes);

    const fromPrecedingOnly = try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.appendKeyValuePair(
            allocator,
            try zkcfg.parseSourceMem(allocator, "note"),
            "title",
            "app",
        ),
    );
    try std.testing.expectEqualSlices(u8, "note\n===\ntitle: app\n===", fromPrecedingOnly.sourceBytes);
}

test "public contract: appendKeyValuePair inserts before leading whitespace on closing fence line" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const rebuilt = try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.appendKeyValuePair(
            allocator,
            try zkcfg.parseSourceMem(allocator, "===\ntitle: app\n   ==="),
            "port",
            "8080",
        ),
    );
    try std.testing.expectEqualSlices(
        u8,
        "===\ntitle: app\nport: 8080\n   ===",
        rebuilt.sourceBytes,
    );
}

test "public contract: replaceKeyValuePair rejects empty and multiline values" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const record = try zkcfg.parseSourceMem(allocator, "===\ntitle: app\n===");

    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.EmptyValue,
        zkcfg.replaceKeyValuePair(allocator, record, "title", ""),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.ValueContainsLineEnding,
        zkcfg.replaceKeyValuePair(allocator, record, "title", "app\ninjected: 1"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.ValueContainsLineEnding,
        zkcfg.replaceKeyValuePair(allocator, record, "title", "app\r==="),
    );
}

test "public contract: appendKeyValuePair rejects malformed keys and values" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const record = try zkcfg.parseSourceMem(allocator, "===\ntitle: app\n===");

    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.EmptyKey,
        zkcfg.appendKeyValuePair(allocator, record, "", "value"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyStartsWithLeadingWhitespace,
        zkcfg.appendKeyValuePair(allocator, record, " port", "8080"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyStartsWithLeadingWhitespace,
        zkcfg.appendKeyValuePair(allocator, record, "\tport", "8080"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyStartsWithClosingIndicator,
        zkcfg.appendKeyValuePair(allocator, record, "=port", "8080"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyStartsWithClosingIndicator,
        zkcfg.appendKeyValuePair(allocator, record, "===", "8080"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyContainsSeparator,
        zkcfg.appendKeyValuePair(allocator, record, "a: b", "value"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyContainsLineEnding,
        zkcfg.appendKeyValuePair(allocator, record, "a\nb", "value"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.KeyContainsLineEnding,
        zkcfg.appendKeyValuePair(allocator, record, "a\rb", "value"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.EmptyValue,
        zkcfg.appendKeyValuePair(allocator, record, "port", ""),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.ValueContainsLineEnding,
        zkcfg.appendKeyValuePair(allocator, record, "port", "8080\nextra: 1"),
    );
    try std.testing.expectError(
        zkcfg.reconciled.KeyValuePairError.ValueContainsLineEnding,
        zkcfg.appendKeyValuePair(allocator, record, "port", "8080\r==="),
    );
}

test "public contract: appendKeyValuePair round-trips keys containing colons without trailing space" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const updated = try zkcfg.appendKeyValuePair(
        allocator,
        try zkcfg.appendKeyValuePair(
            allocator,
            try zkcfg.parseSourceMem(allocator, "===\ntitle: app\n==="),
            "ns:key",
            "one",
        ),
        "trailing:",
        "two",
    );
    const rebuilt = try zkcfg.writeSourceMem(allocator, updated);
    try std.testing.expectEqualSlices(
        u8,
        "===\ntitle: app\nns:key: one\ntrailing:: two\n===",
        rebuilt.sourceBytes,
    );

    const reloaded = try zkcfg.parseSourceMem(allocator, rebuilt.sourceBytes);
    try std.testing.expectEqual(@as(usize, 0), reloaded.alarms.items.len);
    try std.testing.expectEqualSlices(
        u8,
        "one",
        (try zkcfg.getKeyValuePair(allocator, reloaded, "ns:key")).?,
    );
    try std.testing.expectEqualSlices(
        u8,
        "two",
        (try zkcfg.getKeyValuePair(allocator, reloaded, "trailing:")).?,
    );
}

test "public contract: replaceKeyValuePair refreshes alarms and encoding faults on returned record" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const emptyVal = try zkcfg.parseSourceMem(allocator, "===\ntitle: \n===");
    try std.testing.expectEqual(@as(usize, 1), emptyVal.alarms.items.len);
    try std.testing.expectEqual(@as(usize, 29), emptyVal.alarms.items[0].id);

    const fixedVal = try zkcfg.replaceKeyValuePair(allocator, emptyVal, "title", "app");
    try std.testing.expectEqual(@as(usize, 0), fixedVal.alarms.items.len);

    const faulty = try zkcfg.parseSourceMem(allocator, "===\nk: \xFF\n===");
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf8Fault,
        zkcfg.validateEncoding(faulty),
    );
    const faultyList = try zkcfg.listEncodingFaults(allocator, faulty);
    try std.testing.expectEqual(@as(usize, 1), faultyList.items.len);

    const cleaned = try zkcfg.replaceKeyValuePair(allocator, faulty, "k", "clean");
    _ = try zkcfg.validateEncoding(cleaned);
    const cleanedList = try zkcfg.listEncodingFaults(allocator, cleaned);
    try std.testing.expectEqual(@as(usize, 0), cleanedList.items.len);

    const reFaulted = try zkcfg.replaceKeyValuePair(allocator, cleaned, "k", "\xFE");
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf8Fault,
        zkcfg.validateEncoding(reFaulted),
    );
    const reFaultedList = try zkcfg.listEncodingFaults(allocator, reFaulted);
    try std.testing.expectEqual(@as(usize, 1), reFaultedList.items.len);
    try std.testing.expectEqual(@as(?u8, 0xFE), reFaultedList.items[0].utf8);
}

test "public contract: appendKeyValuePair refreshes alarms, positions, and bufferEnd on returned record" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const emptyFence = try zkcfg.parseSourceMem(allocator, "===\n===");
    try std.testing.expectEqual(@as(usize, 1), emptyFence.alarms.items.len);
    try std.testing.expectEqual(@as(usize, 16), emptyFence.alarms.items[0].id);

    const filledFence = try zkcfg.appendKeyValuePair(allocator, emptyFence, "title", "app");
    try std.testing.expectEqual(@as(usize, 0), filledFence.alarms.items.len);
    try std.testing.expectEqual(@as(usize, 2), filledFence.bufferEnd.lineNumber);
    try std.testing.expectEqual(@as(usize, 3), filledFence.bufferEnd.columnNumber);
    const closingSlot = filledFence.slots.items[filledFence.slots.items.len - 1];
    try std.testing.expect(closingSlot.closingIndicator != null);
    try std.testing.expectEqual(@as(usize, 2), closingSlot.position.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), closingSlot.position.columnNumber);

    const blankLineFence = try zkcfg.parseSourceMem(allocator, "===\n\n===");
    try std.testing.expectEqual(@as(usize, 1), blankLineFence.alarms.items.len);
    try std.testing.expectEqual(@as(usize, 17), blankLineFence.alarms.items[0].id);

    const filledBlank = try zkcfg.appendKeyValuePair(allocator, blankLineFence, "title", "app");
    try std.testing.expectEqual(@as(usize, 0), filledBlank.alarms.items.len);

    const unclosed = try zkcfg.parseSourceMem(allocator, "===\ntitle: app");
    try std.testing.expectEqual(@as(usize, 1), unclosed.alarms.items.len);
    try std.testing.expectEqual(@as(usize, 24), unclosed.alarms.items[0].id);
    try std.testing.expectEqual(@as(usize, 1), unclosed.alarms.items[0].location.beginning.lineNumber);

    const appendedUnclosed = try zkcfg.appendKeyValuePair(allocator, unclosed, "port", "8080");
    try std.testing.expectEqual(@as(usize, 1), appendedUnclosed.alarms.items.len);
    try std.testing.expectEqual(@as(usize, 24), appendedUnclosed.alarms.items[0].id);
    try std.testing.expectEqual(@as(usize, 2), appendedUnclosed.alarms.items[0].location.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 10), appendedUnclosed.alarms.items[0].location.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), appendedUnclosed.bufferEnd.lineNumber);
    try std.testing.expectEqual(@as(usize, 10), appendedUnclosed.bufferEnd.columnNumber);
}
