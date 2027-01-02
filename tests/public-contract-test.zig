//! Public API contract tests against the minimal root `zkcfg` module.
const std = @import("std");
const zkcfg = @import("zkcfg");

fn expectCodePoints(expectedUtf8: []const u8, actual: []const u21) !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    var expected: std.ArrayList(u21) = .empty;
    var view = try std.unicode.Utf8View.init(expectedUtf8);
    var iter = view.iterator();
    while (iter.nextCodepoint()) |cp| {
        try expected.append(arena.allocator(), cp);
    }
    try std.testing.expectEqualSlices(u21, expected.items, actual);
}

fn countKeyValuePairs(record: zkcfg.reconciled.ZkcfgRecord) usize {
    var count: usize = 0;
    for (record.slots.items) |slot| {
        if (slot.keyValuePair != null) count += 1;
    }
    return count;
}

fn getKeyValuePairIndex(record: zkcfg.reconciled.ZkcfgRecord, targetIndex: usize) ?usize {
    var seen: usize = 0;
    for (record.slots.items, 0..) |slot, slotIndex| {
        if (slot.keyValuePair != null) {
            if (seen == targetIndex) return slotIndex;
            seen += 1;
        }
    }
    return null;
}

fn countFaultReplacementOrigins(record: zkcfg.reconciled.ZkcfgRecord) usize {
    var count: usize = 0;
    for (record.slots.items) |slot| {
        count += slot.faultReplacementOrigins.len;
    }
    return count;
}

fn countAlarm(record: zkcfg.reconciled.ZkcfgRecord, id: usize) usize {
    var count: usize = 0;
    for (record.alarms.items) |alarm| {
        if (alarm.id == id) count += 1;
    }
    return count;
}

test "public contract: parseSourceFile reads valid UTF-8 file via relative and absolute paths" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const fileName = "valid.zk";
    try tmp.dir.writeFile(std.testing.io, .{
        .sub_path = fileName,
        .data = "\xEF\xBB\xBF===\ntitle: zkcfg\ncount: 42\n===",
    });

    const relPath = try std.fs.path.join(
        allocator,
        &.{ ".zig-cache", "tmp", &tmp.sub_path, fileName },
    );
    const absPath = try tmp.dir.realPathFileAlloc(std.testing.io, fileName, allocator);

    const paths = [_][]const u8{ relPath, absPath };
    for (paths) |filePath| {
        const record = try zkcfg.parseSourceFile(allocator, std.testing.io, filePath);

        try std.testing.expectEqualSlices(
            u8,
            zkcfg.decodeTypes.ByteOrderMark.utf8,
            record.byteOrderMark.?,
        );
        _ = try zkcfg.validateEncoding(record);
        const faults = try zkcfg.listEncodingFaults(allocator, record);
        try std.testing.expectEqual(@as(usize, 0), faults.items.len);
        try std.testing.expectEqual(@as(usize, 0), record.alarms.items.len);
        try std.testing.expectEqual(@as(usize, 0), record.bufferStart.lineNumber);
        try std.testing.expectEqual(@as(usize, 0), record.bufferStart.columnNumber);
        try std.testing.expectEqual(@as(usize, 3), record.bufferEnd.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), record.bufferEnd.columnNumber);

        try std.testing.expectEqual(@as(usize, 2), countKeyValuePairs(record));
        const firstPair = record.slots.items[getKeyValuePairIndex(record, 0).?].keyValuePair.?;
        const secondPair = record.slots.items[getKeyValuePairIndex(record, 1).?].keyValuePair.?;
        try expectCodePoints("title", firstPair.key.items);
        try expectCodePoints("zkcfg", firstPair.value.items);
        try expectCodePoints("count", secondPair.key.items);
        try expectCodePoints("42", secondPair.value.items);
    }
}

test "public contract: parseSourceFile reads empty file cleanly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.writeFile(std.testing.io, .{ .sub_path = "empty.zk", .data = "" });
    const absPath = try tmp.dir.realPathFileAlloc(std.testing.io, "empty.zk", allocator);

    const record = try zkcfg.parseSourceFile(allocator, std.testing.io, absPath);
    try std.testing.expect(record.byteOrderMark == null);
    _ = try zkcfg.validateEncoding(record);
    const faults = try zkcfg.listEncodingFaults(allocator, record);
    try std.testing.expectEqual(@as(usize, 0), faults.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.slots.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.alarms.items.len);
}

test "public contract: parseSourceFile propagates encoding faults, trailing bytes, and alarms" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const utf16Le =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        " \x00k\x00:\x00 \x00\x00\xD8\n\x00" ++
        "=\x00=\x00=\x00\n\x00\x99";
    try tmp.dir.writeFile(std.testing.io, .{ .sub_path = "faulty.zk", .data = utf16Le });
    const absPath = try tmp.dir.realPathFileAlloc(std.testing.io, "faulty.zk", allocator);

    const record = try zkcfg.parseSourceFile(allocator, std.testing.io, absPath);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        record.byteOrderMark.?,
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf16Fault,
        zkcfg.validateEncoding(record),
    );
    const faults = try zkcfg.listEncodingFaults(allocator, record);
    try std.testing.expectEqual(@as(usize, 2), faults.items.len);
    try std.testing.expectEqual(@as(?u16, 0xD800), faults.items[0].utf16);
    try std.testing.expectEqual(@as(usize, 1), faults.items[1].utf16TrailingBytes.?.len);
    try std.testing.expectEqual(@as(?u8, 0x99), faults.items[1].utf16TrailingBytes.?.front());
    try std.testing.expectEqual(@as(usize, 2), countFaultReplacementOrigins(record));
    try std.testing.expectEqual(@as(usize, 1), countAlarm(record, 1));
    try std.testing.expectEqual(@as(usize, 2), countAlarm(record, 20));

    const pairSlot = record.slots.items[getKeyValuePairIndex(record, 0).?];
    try std.testing.expectEqual(@as(usize, 1), pairSlot.faultReplacementOrigins.len);
    try std.testing.expectEqual(@as(?u16, 0xD800), pairSlot.faultReplacementOrigins.front().?.utf16);
    const pair = pairSlot.keyValuePair.?;
    try std.testing.expectEqualSlices(u21, &[_]u21{0xFFFD}, pair.value.items);

    const trailingSlot = record.slots.items[record.slots.items.len - 1];
    try std.testing.expectEqual(@as(usize, 1), trailingSlot.faultReplacementOrigins.len);
    try std.testing.expectEqual(
        @as(?u8, 0x99),
        trailingSlot.faultReplacementOrigins.front().?.utf16TrailingBytes.?.front(),
    );
}

test "public contract: parseSourceFile returns FileNotFound for missing file" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const missingPath = try std.fs.path.join(
        allocator,
        &.{ ".zig-cache", "tmp", &tmp.sub_path, "does-not-exist.zk" },
    );
    try std.testing.expectError(
        error.FileNotFound,
        zkcfg.parseSourceFile(allocator, std.testing.io, missingPath),
    );
}

test "public contract: parseSourceFile and writeSourceFile round-trip disk files across all 6 encodings" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const cases = [_]struct {
        name: []const u8,
        data: []const u8,
    }{
        .{
            .name = "utf8-no-bom.zk",
            .data = " hi\n===\nk: \xC3\xA9\xFF\n===\npost\n",
        },
        .{
            .name = "utf8-bom.zk",
            .data = "\xEF\xBB\xBF===\nk: \xF0\x9F\x98\x80\n===\n",
        },
        .{
            .name = "utf16le.zk",
            .data = "\xFF\xFE" ++
                "=\x00=\x00=\x00\n\x00" ++
                "k\x00:\x00 \x00\x00\xD8\n\x00" ++
                "=\x00=\x00=\x00\n\x00\x99",
        },
        .{
            .name = "utf16be.zk",
            .data = "\xFE\xFF" ++
                "\x00=\x00=\x00=\x00\n" ++
                "\x00k\x00:\x00 \xD8\x00\x00\n" ++
                "\x00=\x00=\x00=\x00\n\x99",
        },
        .{
            .name = "utf32le.zk",
            .data = "\xFF\xFE\x00\x00" ++
                "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
                "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00\x00\x00\x00\x80\n\x00\x00\x00" ++
                "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00\xAA\xBB",
        },
        .{
            .name = "utf32be.zk",
            .data = "\x00\x00\xFE\xFF" ++
                "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n" ++
                "\x00\x00\x00k\x00\x00\x00:\x00\x00\x00 \x80\x00\x00\x00\x00\x00\x00\n" ++
                "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\xAA\xBB",
        },
    };

    for (cases) |case| {
        try tmp.dir.writeFile(std.testing.io, .{ .sub_path = case.name, .data = case.data });
        const inPath = try tmp.dir.realPathFileAlloc(std.testing.io, case.name, allocator);

        const outName = try std.fmt.allocPrint(allocator, "out-{s}", .{case.name});
        const outPath = try std.fs.path.join(
            allocator,
            &.{ ".zig-cache", "tmp", &tmp.sub_path, outName },
        );

        const record = try zkcfg.parseSourceFile(allocator, std.testing.io, inPath);
        const rebuilt = try zkcfg.writeSourceFile(allocator, std.testing.io, outPath, record);
        try std.testing.expectEqualSlices(u8, case.data, rebuilt.sourceBytes);

        const onDisk = try tmp.dir.readFileAlloc(
            std.testing.io,
            outName,
            allocator,
            zkcfg.decodeTypes.ReadLimit.unlimited,
        );
        try std.testing.expectEqualSlices(u8, case.data, onDisk);
    }
}

test "public contract: edited record written via writeSourceFile reloads cleanly via parseSourceFile" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.writeFile(std.testing.io, .{
        .sub_path = "config.zk",
        .data = "===\ntitle: old\n===\n",
    });
    const filePath = try tmp.dir.realPathFileAlloc(std.testing.io, "config.zk", allocator);

    var record = try zkcfg.parseSourceFile(allocator, std.testing.io, filePath);
    const pairSlotIndex = getKeyValuePairIndex(record, 0).?;
    var pair = record.slots.items[pairSlotIndex].keyValuePair.?;
    pair.value = .empty;
    for ([_]u21{ 'n', 'e', 'w' }) |cp| {
        try pair.value.append(allocator, cp);
    }
    record.slots.items[pairSlotIndex].keyValuePair = pair;
    record.byteOrderMark = zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian;

    const written = try zkcfg.writeSourceFile(allocator, std.testing.io, filePath, record);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        written.byteOrderMark.?,
    );

    const reloaded = try zkcfg.parseSourceFile(allocator, std.testing.io, filePath);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        reloaded.byteOrderMark.?,
    );
    const reloadedPair = reloaded.slots.items[getKeyValuePairIndex(reloaded, 0).?].keyValuePair.?;
    try expectCodePoints("title", reloadedPair.key.items);
    try expectCodePoints("new", reloadedPair.value.items);
}

test "public contract: writeSourceFile returns FileNotFound for missing parent directory" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.writeFile(std.testing.io, .{ .sub_path = "ok.zk", .data = "===\nk: v\n===\n" });
    const inPath = try tmp.dir.realPathFileAlloc(std.testing.io, "ok.zk", allocator);
    const record = try zkcfg.parseSourceFile(allocator, std.testing.io, inPath);

    const badOutPath = try std.fs.path.join(
        allocator,
        &.{ ".zig-cache", "tmp", &tmp.sub_path, "missing-dir", "out.zk" },
    );
    try std.testing.expectError(
        error.FileNotFound,
        zkcfg.writeSourceFile(allocator, std.testing.io, badOutPath, record),
    );
}

test "public contract: parseSourceMem reads valid UTF-8 slice and empty slice cleanly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const record = try zkcfg.parseSourceMem(
        allocator,
        "\xEF\xBB\xBF===\ntitle: zkcfg\ncount: 42\n===",
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        record.byteOrderMark.?,
    );
    try std.testing.expectEqual(@as(usize, 0), record.alarms.items.len);
    try std.testing.expectEqual(@as(usize, 2), countKeyValuePairs(record));
    const firstPair = record.slots.items[getKeyValuePairIndex(record, 0).?].keyValuePair.?;
    const secondPair = record.slots.items[getKeyValuePairIndex(record, 1).?].keyValuePair.?;
    try expectCodePoints("title", firstPair.key.items);
    try expectCodePoints("zkcfg", firstPair.value.items);
    try expectCodePoints("count", secondPair.key.items);
    try expectCodePoints("42", secondPair.value.items);

    const empty = try zkcfg.parseSourceMem(allocator, "");
    try std.testing.expect(empty.byteOrderMark == null);
    try std.testing.expectEqual(@as(usize, 0), empty.slots.items.len);
    try std.testing.expectEqual(@as(usize, 0), empty.alarms.items.len);
}

test "public contract: parseSourceMem propagates encoding faults, trailing bytes, and alarms" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const utf16Le =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        " \x00k\x00:\x00 \x00\x00\xD8\n\x00" ++
        "=\x00=\x00=\x00\n\x00\x99";
    const record = try zkcfg.parseSourceMem(allocator, utf16Le);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        record.byteOrderMark.?,
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf16Fault,
        zkcfg.validateEncoding(record),
    );
    const faults = try zkcfg.listEncodingFaults(allocator, record);
    try std.testing.expectEqual(@as(usize, 2), faults.items.len);
    try std.testing.expectEqual(@as(?u16, 0xD800), faults.items[0].utf16);
    try std.testing.expectEqual(@as(usize, 1), faults.items[1].utf16TrailingBytes.?.len);
    try std.testing.expectEqual(@as(?u8, 0x99), faults.items[1].utf16TrailingBytes.?.front());
    try std.testing.expectEqual(@as(usize, 2), countFaultReplacementOrigins(record));
    try std.testing.expectEqual(@as(usize, 1), countAlarm(record, 1));
    try std.testing.expectEqual(@as(usize, 2), countAlarm(record, 20));

    const pairSlot = record.slots.items[getKeyValuePairIndex(record, 0).?];
    try std.testing.expectEqual(@as(usize, 1), pairSlot.faultReplacementOrigins.len);
    try std.testing.expectEqual(@as(?u16, 0xD800), pairSlot.faultReplacementOrigins.front().?.utf16);

    const trailingSlot = record.slots.items[record.slots.items.len - 1];
    try std.testing.expectEqual(@as(usize, 1), trailingSlot.faultReplacementOrigins.len);
    try std.testing.expectEqual(
        @as(?u8, 0x99),
        trailingSlot.faultReplacementOrigins.front().?.utf16TrailingBytes.?.front(),
    );
}

test "public contract: parseSourceMem and writeSourceMem round-trip all 6 encodings byte-for-byte" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const inputs = [_][]const u8{
        " hi\n===\nk: \xC3\xA9\xFF\n===\npost\n",
        "\xEF\xBB\xBF===\nk: \xF0\x9F\x98\x80\n===\n",
        "\xFF\xFE" ++
            "=\x00=\x00=\x00\n\x00" ++
            "k\x00:\x00 \x00\x00\xD8\n\x00" ++
            "=\x00=\x00=\x00\n\x00\x99",
        "\xFE\xFF" ++
            "\x00=\x00=\x00=\x00\n" ++
            "\x00k\x00:\x00 \xD8\x00\x00\n" ++
            "\x00=\x00=\x00=\x00\n\x99",
        "\xFF\xFE\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
            "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00\x00\x00\x00\x80\n\x00\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00\xAA\xBB",
        "\x00\x00\xFE\xFF" ++
            "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n" ++
            "\x00\x00\x00k\x00\x00\x00:\x00\x00\x00 \x80\x00\x00\x00\x00\x00\x00\n" ++
            "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\xAA\xBB",
    };

    for (inputs) |data| {
        const record = try zkcfg.parseSourceMem(allocator, data);
        const rebuilt = try zkcfg.writeSourceMem(allocator, record);
        try std.testing.expectEqualSlices(u8, data, rebuilt.sourceBytes);
    }
}

test "public contract: edited record encoded via writeSourceMem reloads cleanly via parseSourceMem" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var record = try zkcfg.parseSourceMem(allocator, "===\ntitle: old\n===\n");
    const pairSlotIndex = getKeyValuePairIndex(record, 0).?;
    var pair = record.slots.items[pairSlotIndex].keyValuePair.?;
    pair.value = .empty;
    for ([_]u21{ 'n', 'e', 'w' }) |cp| {
        try pair.value.append(allocator, cp);
    }
    record.slots.items[pairSlotIndex].keyValuePair = pair;
    record.byteOrderMark = zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian;

    const written = try zkcfg.writeSourceMem(allocator, record);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        written.byteOrderMark.?,
    );

    const reloaded = try zkcfg.parseSourceMem(allocator, written.sourceBytes);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        reloaded.byteOrderMark.?,
    );
    const reloadedPair = reloaded.slots.items[getKeyValuePairIndex(reloaded, 0).?].keyValuePair.?;
    try expectCodePoints("title", reloadedPair.key.items);
    try expectCodePoints("new", reloadedPair.value.items);
}

test {
    _ = @import("public-record-lookup-test.zig");
    _ = @import("public-record-lookup-fault-test.zig");
    _ = @import("public-create-test.zig");
    _ = @import("public-record-keys-test.zig");
    _ = @import("public-encoding-faults-test.zig");
}
