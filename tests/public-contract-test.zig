//! Public API contract tests for the root `zkcfg` entry points and exports.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");
const rh = @import("reconcile-helpers.zig");

test "public contract: parseSource reads valid UTF-8 file via relative and absolute paths" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const fileName = "valid.zkcfg";
    try tmp.dir.writeFile(std.testing.io, .{
        .sub_path = fileName,
        .data = "\xEF\xBB\xBF===\ntitle: zkcfg\ncount: 42\n===\n",
    });

    const relPath = try std.fs.path.join(
        allocator,
        &.{ ".zig-cache", "tmp", &tmp.sub_path, fileName },
    );
    const absPath = try tmp.dir.realPathFileAlloc(std.testing.io, fileName, allocator);

    const paths = [_][]const u8{ relPath, absPath };
    for (paths) |filePath| {
        const result = try zkcfg.parseSource(allocator, std.testing.io, filePath);

        try std.testing.expectEqualSlices(
            u8,
            zkcfg.decodeTypes.ByteOrderMark.utf8,
            result.byteOrderMark.?,
        );
        try h.expectByteDeque(&[_]u8{}, result.utf8Faults);
        try h.expectWordDeque(&[_]u16{}, result.utf16Faults);
        try h.expectDwordDeque(&[_]u32{}, result.utf32Faults);
        try std.testing.expect(result.trailingBytes == null);
        try std.testing.expectEqual(@as(usize, 0), result.frontmatter.alarms.items.len);
        try h.expectPosition(0, 0, result.frontmatter.bufferStart);
        try h.expectPosition(4, 0, result.frontmatter.bufferEnd);
        try std.testing.expectEqual(@as(usize, 2), h.countKeyValuePairs(result.frontmatter));
        try h.expectCodePoints("title", h.getKeyValuePair(result.frontmatter, 0).?.key.items);
        try h.expectCodePoints("zkcfg", h.getKeyValuePair(result.frontmatter, 0).?.value.items);
        try h.expectCodePoints("count", h.getKeyValuePair(result.frontmatter, 1).?.key.items);
        try h.expectCodePoints("42", h.getKeyValuePair(result.frontmatter, 1).?.value.items);
    }
}

test "public contract: parseSource reads empty file cleanly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.writeFile(std.testing.io, .{ .sub_path = "empty.zkcfg", .data = "" });
    const absPath = try tmp.dir.realPathFileAlloc(std.testing.io, "empty.zkcfg", allocator);

    const result = try zkcfg.parseSource(allocator, std.testing.io, absPath);
    try std.testing.expect(result.byteOrderMark == null);
    try h.expectByteDeque(&[_]u8{}, result.utf8Faults);
    try h.expectWordDeque(&[_]u16{}, result.utf16Faults);
    try h.expectDwordDeque(&[_]u32{}, result.utf32Faults);
    try std.testing.expect(result.trailingBytes == null);
    try std.testing.expectEqual(@as(usize, 0), result.frontmatter.slots.items.len);
    try std.testing.expectEqual(@as(usize, 0), result.frontmatter.alarms.items.len);
    try h.expectPosition(0, 0, result.frontmatter.bufferStart);
    try h.expectPosition(0, 0, result.frontmatter.bufferEnd);
}

test "public contract: parseSource propagates encoding faults, trailing bytes, and alarms" {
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
    try tmp.dir.writeFile(std.testing.io, .{ .sub_path = "faulty.zkcfg", .data = utf16Le });
    const absPath = try tmp.dir.realPathFileAlloc(std.testing.io, "faulty.zkcfg", allocator);

    const result = try zkcfg.parseSource(allocator, std.testing.io, absPath);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        result.byteOrderMark.?,
    );
    try h.expectWordDeque(&[_]u16{0xD800}, result.utf16Faults);
    try h.expectByteDeque(&[_]u8{0x99}, result.trailingBytes.?);
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
        .{ .utf16 = 0xD800 },
        .{ .trailingBytes = &[_]u8{0x99} },
    }, result.faultReplacementOrigins);
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(result.frontmatter.alarms, 1));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(result.frontmatter.alarms, 20));
    try std.testing.expectEqualSlices(
        zkcfg.parserTypes.CodePoint,
        &[_]zkcfg.parserTypes.CodePoint{0xFFFD},
        h.getKeyValuePair(result.frontmatter, 0).?.value.items,
    );
}

test "public contract: parseSource returns FileNotFound for missing file" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const missingPath = try std.fs.path.join(
        allocator,
        &.{ ".zig-cache", "tmp", &tmp.sub_path, "does-not-exist.zkcfg" },
    );
    try std.testing.expectError(
        error.FileNotFound,
        zkcfg.parseSource(allocator, std.testing.io, missingPath),
    );
}

test "public contract: full disk pipeline parseSource -> reconcileZkcfgRecord -> serializeZkcfgRecord" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    const source = " hi\n===\nk: \xC3\xA9\n===\npost\n";
    try tmp.dir.writeFile(std.testing.io, .{ .sub_path = "pipeline.zkcfg", .data = source });
    const absPath = try tmp.dir.realPathFileAlloc(std.testing.io, "pipeline.zkcfg", allocator);

    const parseResult = try zkcfg.parseSource(allocator, std.testing.io, absPath);
    const reconciledRecord = try zkcfg.reconcile.reconcileZkcfgRecord(allocator, parseResult);

    const expectedCodePoints = try h.toCodePoints(allocator, source);
    try rh.expectReconciledInvariants(allocator, .{
        .expected = expectedCodePoints,
        .reconciled = reconciledRecord,
    });
    try rh.expectSlotSequence(&[_]rh.ExpectedSlot{
        .{ .kind = .leadingWhitespace, .lineNumber = 0, .columnNumber = 0 },
        .{ .kind = .precedingContent, .lineNumber = 0, .columnNumber = 1 },
        .{ .kind = .precedingContent, .lineNumber = 0, .columnNumber = 2 },
        .{ .kind = .lineEnding, .lineNumber = 0, .columnNumber = 3 },
        .{ .kind = .openingIndicator, .lineNumber = 1, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 1, .columnNumber = 3 },
        .{ .kind = .keyValuePair, .lineNumber = 2, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 2, .columnNumber = 4 },
        .{ .kind = .closingIndicator, .lineNumber = 3, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 3, .columnNumber = 3 },
        .{ .kind = .postContent, .lineNumber = 4, .columnNumber = 0 },
        .{ .kind = .postContent, .lineNumber = 4, .columnNumber = 1 },
        .{ .kind = .postContent, .lineNumber = 4, .columnNumber = 2 },
        .{ .kind = .postContent, .lineNumber = 4, .columnNumber = 3 },
        .{ .kind = .lineEnding, .lineNumber = 4, .columnNumber = 4 },
    }, reconciledRecord.slots.items);

    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(reconciledRecord.alarms, 1));
    try std.testing.expectEqual(@as(usize, 2), h.countAlarm(reconciledRecord.alarms, 11));
    try std.testing.expectEqual(@as(usize, 4), h.countAlarm(reconciledRecord.alarms, 20));

    const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, reconciledRecord);
    try std.testing.expectEqualSlices(
        zkcfg.parserTypes.CodePoint,
        expectedCodePoints,
        serialized.documentBuffer,
    );
    try std.testing.expectEqualSlices(
        zkcfg.parserTypes.CodePoint,
        serialized.codePoints.items,
        serialized.documentBuffer,
    );
    try std.testing.expect(serialized.byteOrderMark == null);

    var writeBuffer: [4096]u8 = undefined;
    const rebuilt = try zkcfg.encode.encodeSource(allocator, serialized, &writeBuffer);
    try std.testing.expectEqualSlices(u8, source, rebuilt.sourceBytes);
    try std.testing.expectEqualSlices(u8, rebuilt.bytes.items, rebuilt.sourceBytes);
    try std.testing.expect(rebuilt.byteOrderMark == null);
}

test "public contract: all exported namespaces and standalone entry functions are callable" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    // Verify exported type and record namespaces remain part of the public contract.
    _ = zkcfg.parserTypes.Position;
    _ = zkcfg.frontmatterTypes.Frontmatter;
    _ = zkcfg.decodeTypes.DecodedSource;
    _ = zkcfg.serializeTypes.SerializedZkcfgRecord;
    _ = zkcfg.encodeTypes.RebuiltSource;
    _ = zkcfg.frontmatter.Result;
    _ = zkcfg.reconciled.ZkcfgRecord;
    _ = zkcfg.leadingWhitespaceRecord.Record;
    _ = zkcfg.lineEnding.Record;
    _ = zkcfg.openingIndicatorRecord.Record;
    _ = zkcfg.closingIndicatorRecord.Record;
    _ = zkcfg.keyValuePairRecord.Record;
    _ = zkcfg.alarmRecord.Record;

    // Decode -> Scan -> Reconcile public entry points.
    const owned = try allocator.dupe(u8, "===\nk: v\n===\n");
    const decoded = try zkcfg.decode.decodeSource(allocator, owned);
    const scanned = try zkcfg.parser.zkSourceScan(allocator, decoded.documentBuffer);
    const reconciledRecord = try zkcfg.reconcile.reconcileZkcfgRecord(allocator, .{
        .frontmatter = scanned,
        .byteOrderMark = decoded.byteOrderMark,
        .utf8Faults = decoded.utf8Faults,
        .utf16Faults = decoded.utf16Faults,
        .utf32Faults = decoded.utf32Faults,
        .trailingBytes = decoded.trailingBytes,
        .faultReplacementOrigins = decoded.faultReplacementOrigins,
    });
    try std.testing.expectEqual(@as(usize, 6), reconciledRecord.slots.items.len);

    const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, reconciledRecord);
    try std.testing.expectEqualSlices(
        zkcfg.parserTypes.CodePoint,
        decoded.documentBuffer,
        serialized.documentBuffer,
    );

    var writeBuffer: [4096]u8 = undefined;
    const rebuilt = try zkcfg.encode.encodeSource(allocator, serialized, &writeBuffer);
    try std.testing.expectEqualSlices(u8, "===\nk: v\n===\n", rebuilt.sourceBytes);

    // Standalone cursor and recognizer entry points.
    const sample = try h.toCodePoints(allocator, " ===\nk: v\n===\n");
    var cursor = h.makeCursor(sample, 0, 0, 0);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, ' '), zkcfg.cursorOps.currentCodePoint(cursor));

    const ws = (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(allocator, cursor)).?;
    cursor = ws.cursor;

    const open = (try zkcfg.openingIndicator.recognizeOpeningIndicator(allocator, cursor)).?;
    cursor = zkcfg.cursorOps.advanceCursorLine(zkcfg.cursorOps.advanceCodePoint(open.cursor));

    const kvp = (try zkcfg.keyValuePair.recognizeKeyValuePair(allocator, cursor)).?;
    cursor = zkcfg.cursorOps.advanceCursorLine(zkcfg.cursorOps.advanceCodePoint(kvp.cursor));

    const close = (try zkcfg.closingIndicator.recognizeClosingIndicator(allocator, cursor)).?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), close.closingIndicator.closingIndicatorThird);
}
