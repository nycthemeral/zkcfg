//! Edge-case tests for the document scanner, duplicate key detection,
//! slot chains, and collected alarm metadata across all 19 alarm IDs.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");

fn expectAlarmMetadata(
    alarms: zkcfg.alarmRecord.List,
    expectedId: usize,
    expectedLine: usize,
    expectedCol: usize,
    expectedCondition: []const u8,
    expectedCause: []const u8,
) !void {
    for (alarms.items) |alarm| {
        if (alarm.id == expectedId and
            alarm.location.beginning.lineNumber == expectedLine and
            alarm.location.beginning.columnNumber == expectedCol)
        {
            try h.expectPosition(expectedLine, expectedCol, alarm.location.end);
            try std.testing.expectEqualStrings(expectedCondition, alarm.condition);
            try std.testing.expectEqualStrings(expectedCause, alarm.cause);
            return;
        }
    }
    return error.TestUnexpectedResult;
}

test "document: preceding-only document emits Alarm0011 and Alarm0012 (LF/CR/CRLF) without Alarm0024" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "\n\r\r\nhi\r\r\n");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expectEqual(@as(usize, 0), record.slots.items.len);
    try std.testing.expectEqual(@as(usize, 0), h.countAlarm(record.alarms, 24));
    try std.testing.expectEqual(@as(usize, 2), h.countAlarm(record.alarms, 11));
    try std.testing.expectEqual(@as(usize, 4), h.countAlarm(record.alarms, 12));
    try std.testing.expectEqual(@as(usize, 4), record.precedingLineEndings.items.len);

    // Line 0: LF, Line 1: lone CR, Line 2: CRLF, Line 3: hi + CR (lineEndings), Line 4: CRLF
    try std.testing.expect(record.precedingLineEndings.items[0].carriageReturn == null);
    try h.expectOptionalPosition(0, 0, record.precedingLineEndings.items[0].lineFeedPosition);
    try h.expectOptionalPosition(1, 0, record.precedingLineEndings.items[1].carriageReturnPosition);
    try std.testing.expect(record.precedingLineEndings.items[1].lineFeed == null);
    try h.expectOptionalPosition(2, 0, record.precedingLineEndings.items[2].carriageReturnPosition);
    try h.expectOptionalPosition(2, 1, record.precedingLineEndings.items[2].lineFeedPosition);
    try h.expectOptionalPosition(4, 0, record.precedingLineEndings.items[3].carriageReturnPosition);
    try h.expectOptionalPosition(4, 1, record.precedingLineEndings.items[3].lineFeedPosition);
    try h.expectPosition(5, 0, record.bufferEnd);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: postLineEndings handle LF, lone CR, CRLF, and post-fence leading whitespace" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\nk: v\n===\n\n\r\r\n \n\tpost");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expectEqual(@as(usize, 5), record.postLineEndings.items.len);
    try h.expectOptionalPosition(2, 3, record.postLineEndings.items[0].lineFeedPosition);
    try std.testing.expect(record.postLineEndings.items[0].carriageReturn == null);
    try h.expectOptionalPosition(3, 0, record.postLineEndings.items[1].lineFeedPosition);
    try std.testing.expect(record.postLineEndings.items[1].carriageReturn == null);
    try h.expectOptionalPosition(4, 0, record.postLineEndings.items[2].carriageReturnPosition);
    try std.testing.expect(record.postLineEndings.items[2].lineFeed == null);
    try h.expectOptionalPosition(5, 0, record.postLineEndings.items[3].carriageReturnPosition);
    try h.expectOptionalPosition(5, 1, record.postLineEndings.items[3].lineFeedPosition);
    try h.expectOptionalPosition(6, 1, record.postLineEndings.items[4].lineFeedPosition);
    try std.testing.expectEqual(@as(usize, 2), record.leadingWhitespace.items.len);
    try h.expectOptionalPosition(6, 0, record.leadingWhitespace.items[0].spacePosition);
    try h.expectOptionalPosition(7, 0, record.leadingWhitespace.items[1].tabPosition);
    try std.testing.expectEqual(@as(usize, 2), h.countAlarm(record.alarms, 1));
    try std.testing.expectEqual(@as(usize, 9), h.countAlarm(record.alarms, 20));
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: line endings after postContent and second openingIndicator record postLineEndings and Alarm0020" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const A = zkcfg.frontmatterTypes.Frontmatter.Alarms;

    const postBuf = try h.toCodePoints(arena.allocator(), "===\nk: v\n===\npost\n");
    const postRec = try zkcfg.parser.zkSourceScan(arena.allocator(), postBuf);
    try std.testing.expectEqual(@as(usize, 2), postRec.lineEndings.items.len);
    try std.testing.expectEqual(@as(usize, 2), postRec.postLineEndings.items.len);
    try h.expectOptionalPosition(2, 3, postRec.postLineEndings.items[0].lineFeedPosition);
    try h.expectOptionalPosition(3, 4, postRec.postLineEndings.items[1].lineFeedPosition);
    try std.testing.expectEqual(@as(usize, 6), h.countAlarm(postRec.alarms, 20));
    try expectAlarmMetadata(postRec.alarms, 20, 2, 3, A.Alarm0020.condition, A.Alarm0020.cause);
    try expectAlarmMetadata(postRec.alarms, 20, 3, 4, A.Alarm0020.condition, A.Alarm0020.cause);
    try h.expectLosslessReconstruction(arena.allocator(), postBuf, postRec);

    const secondFenceBuf = try h.toCodePoints(arena.allocator(), "===\nk: v\n===\n===\n");
    const secondFenceRec = try zkcfg.parser.zkSourceScan(arena.allocator(), secondFenceBuf);
    try std.testing.expectEqual(@as(usize, 2), secondFenceRec.lineEndings.items.len);
    try std.testing.expectEqual(@as(usize, 2), secondFenceRec.postLineEndings.items.len);
    try h.expectOptionalPosition(2, 3, secondFenceRec.postLineEndings.items[0].lineFeedPosition);
    try h.expectOptionalPosition(3, 3, secondFenceRec.postLineEndings.items[1].lineFeedPosition);
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(secondFenceRec.alarms, 13));
    try std.testing.expectEqual(@as(usize, 2), h.countAlarm(secondFenceRec.alarms, 20));
    try expectAlarmMetadata(secondFenceRec.alarms, 20, 2, 3, A.Alarm0020.condition, A.Alarm0020.cause);
    try expectAlarmMetadata(secondFenceRec.alarms, 20, 3, 3, A.Alarm0020.condition, A.Alarm0020.cause);
    try h.expectLosslessReconstruction(arena.allocator(), secondFenceBuf, secondFenceRec);
}

test "document: interrupted and incomplete fences open and close block with exact slot chains" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(
        arena.allocator(),
        "=a=b=c\nk: v\n=x=y=z\n=== \tx\n",
    );
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expectEqual(@as(usize, 4), record.slots.items.len);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 1 }, &record.slots.items[0].slotChain.slots);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 2 }, &record.slots.items[1].slotChain.slots);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 3 }, &record.slots.items[2].slotChain.slots);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 4 }, &record.slots.items[3].slotChain.slots);

    try std.testing.expect(record.slots.items[0].openingIndicator != null);
    try std.testing.expect(record.slots.items[1].keyValuePair != null);
    try std.testing.expect(record.slots.items[2].closingIndicator != null);
    try std.testing.expect(record.slots.items[3].openingIndicator != null);

    try h.expectCodePoints("k", record.slots.items[1].keyValuePair.?.key.items);
    try h.expectCodePoints("v", record.slots.items[1].keyValuePair.?.value.items);
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 13));
    try std.testing.expectEqual(@as(usize, 0), h.countAlarm(record.alarms, 18));
    try std.testing.expectEqual(@as(usize, 5), h.countAlarm(record.alarms, 20));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 21));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 22));
    try std.testing.expectEqual(@as(usize, 4), h.countAlarm(record.alarms, 23));
    try std.testing.expectEqual(@as(usize, 0), h.countAlarm(record.alarms, 24));
    try std.testing.expectEqual(@as(usize, 0), h.countAlarm(record.alarms, 27));
    try std.testing.expectEqual(@as(usize, 0), h.countAlarm(record.alarms, 28));
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);

    const partial = try h.toCodePoints(arena.allocator(), "=a=b\nk: v\n= =\n");
    const partialRec = try zkcfg.parser.zkSourceScan(arena.allocator(), partial);
    try std.testing.expectEqual(@as(usize, 3), partialRec.slots.items.len);
    try std.testing.expect(partialRec.slots.items[0].openingIndicator != null);
    try std.testing.expect(partialRec.slots.items[1].keyValuePair != null);
    try std.testing.expect(partialRec.slots.items[2].closingIndicator != null);
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(partialRec.alarms, 27));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(partialRec.alarms, 28));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(partialRec.alarms, 18));
    try std.testing.expectEqual(@as(usize, 0), h.countAlarm(partialRec.alarms, 24));
    try h.expectLosslessReconstruction(arena.allocator(), partial, partialRec);
}

test "document: empty fence with CRLF, CR, or incomplete == emits Alarm0016; unclosed == emits Alarm0024" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const emptyCases = [_][]const u8{ "===\r\n===", "===\r===" };
    for (emptyCases) |raw| {
        const buffer = try h.toCodePoints(arena.allocator(), raw);
        const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);
        try h.expectAlarmIds(record.alarms, &[_]usize{16});
        try h.expectPosition(1, 0, record.alarms.items[0].location.beginning);
        try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
    }

    const partialClose = try h.toCodePoints(arena.allocator(), "pre\n===\n==\n");
    const partialCloseRec = try zkcfg.parser.zkSourceScan(arena.allocator(), partialClose);
    try std.testing.expectEqual(@as(usize, 3), h.countAlarm(partialCloseRec.alarms, 11));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(partialCloseRec.alarms, 16));
    try std.testing.expectEqual(@as(usize, 0), h.countAlarm(partialCloseRec.alarms, 17));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(partialCloseRec.alarms, 20));
    try std.testing.expectEqual(@as(usize, 0), h.countAlarm(partialCloseRec.alarms, 24));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(partialCloseRec.alarms, 28));
    try h.expectLosslessReconstruction(arena.allocator(), partialClose, partialCloseRec);

    const unclosedPartial = try h.toCodePoints(arena.allocator(), "pre\n==\nk: v");
    const unclosedPartialRec = try zkcfg.parser.zkSourceScan(arena.allocator(), unclosedPartial);
    try std.testing.expectEqual(@as(usize, 3), h.countAlarm(unclosedPartialRec.alarms, 11));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(unclosedPartialRec.alarms, 24));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(unclosedPartialRec.alarms, 27));
    try std.testing.expectEqual(@as(usize, 1), h.countKeyValuePairs(unclosedPartialRec));
    try h.expectLosslessReconstruction(arena.allocator(), unclosedPartial, unclosedPartialRec);
}

test "document: duplicate key edge cases (shorter after longer, empty value, colons, indented)" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    // Shorter key after longer prefix is distinct.
    const prefixBuf = try h.toCodePoints(arena.allocator(), "===\nab: 1\na: 2\n===");
    const prefixRec = try zkcfg.parser.zkSourceScan(arena.allocator(), prefixBuf);
    try std.testing.expectEqual(@as(usize, 0), prefixRec.alarms.items.len);

    // Duplicate key when first entry has empty value.
    const emptyValBuf = try h.toCodePoints(arena.allocator(), "===\na: \na: 1\n===");
    const emptyValRec = try zkcfg.parser.zkSourceScan(arena.allocator(), emptyValBuf);
    try h.expectAlarmIds(emptyValRec.alarms, &[_]usize{ 29, 30 });
    try h.expectPosition(2, 0, emptyValRec.alarms.items[0].location.beginning);
    try h.expectPosition(1, 3, emptyValRec.alarms.items[1].location.beginning);

    // Duplicate keys containing embedded colons.
    const colonKeyBuf = try h.toCodePoints(arena.allocator(), "===\na:b: 1\na:b: 2\n===");
    const colonKeyRec = try zkcfg.parser.zkSourceScan(arena.allocator(), colonKeyBuf);
    try h.expectAlarmIds(colonKeyRec.alarms, &[_]usize{30});
    try h.expectPosition(2, 0, colonKeyRec.alarms.items[0].location.beginning);

    // Indented duplicate key reports Alarm0001 at col 0 and Alarm0030 at col 1.
    const indentedBuf = try h.toCodePoints(arena.allocator(), "===\na: 1\n a: 2\n===");
    const indentedRec = try zkcfg.parser.zkSourceScan(arena.allocator(), indentedBuf);
    try h.expectAlarmIds(indentedRec.alarms, &[_]usize{ 1, 30 });
    try expectAlarmMetadata(
        indentedRec.alarms,
        1,
        2,
        0,
        zkcfg.frontmatterTypes.Frontmatter.Alarms.Alarm0001.condition,
        zkcfg.frontmatterTypes.Frontmatter.Alarms.Alarm0001.cause,
    );
    try expectAlarmMetadata(
        indentedRec.alarms,
        30,
        2,
        1,
        zkcfg.frontmatterTypes.Frontmatter.Alarms.Alarm0030.condition,
        zkcfg.frontmatterTypes.Frontmatter.Alarms.Alarm0030.cause,
    );

    // Indented empty key followed by col-0 empty key: Alarm0001 + two Alarm0026 + Alarm0030.
    const indEmptyBuf = try h.toCodePoints(arena.allocator(), "===\n : 1\n: 2\n===");
    const indEmptyRec = try zkcfg.parser.zkSourceScan(arena.allocator(), indEmptyBuf);
    try h.expectAlarmIds(indEmptyRec.alarms, &[_]usize{ 1, 26, 26, 30 });
    try expectAlarmMetadata(
        indEmptyRec.alarms,
        26,
        1,
        1,
        zkcfg.frontmatterTypes.Frontmatter.Alarms.Alarm0026.condition,
        zkcfg.frontmatterTypes.Frontmatter.Alarms.Alarm0026.cause,
    );
    try expectAlarmMetadata(
        indEmptyRec.alarms,
        26,
        2,
        0,
        zkcfg.frontmatterTypes.Frontmatter.Alarms.Alarm0026.condition,
        zkcfg.frontmatterTypes.Frontmatter.Alarms.Alarm0026.cause,
    );
    try h.expectLosslessReconstruction(arena.allocator(), indEmptyBuf, indEmptyRec);
}

test "alarms: all 19 alarm IDs populate exact condition, cause, and location bounds" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const A = zkcfg.frontmatterTypes.Frontmatter.Alarms;

    // Covers 0001, 0011, 0012, 0013, 0018, 0019, 0020, 0021, 0022, 0023, 0025, 0026, 0029, 0030.
    const mainDoc = try h.toCodePoints(
        arena.allocator(),
        "\npre\n === \tx\nplain\n: v\nempty: \na: 1\na: 2\n=== \ty\n===\npost\n",
    );
    const mainRec = try zkcfg.parser.zkSourceScan(arena.allocator(), mainDoc);
    try expectAlarmMetadata(mainRec.alarms, 1, 2, 0, A.Alarm0001.condition, A.Alarm0001.cause);
    try expectAlarmMetadata(mainRec.alarms, 11, 1, 0, A.Alarm0011.condition, A.Alarm0011.cause);
    try expectAlarmMetadata(mainRec.alarms, 12, 0, 0, A.Alarm0012.condition, A.Alarm0012.cause);
    try expectAlarmMetadata(mainRec.alarms, 13, 9, 0, A.Alarm0013.condition, A.Alarm0013.cause);
    try expectAlarmMetadata(mainRec.alarms, 18, 8, 3, A.Alarm0018.condition, A.Alarm0018.cause);
    try expectAlarmMetadata(mainRec.alarms, 19, 8, 4, A.Alarm0019.condition, A.Alarm0019.cause);
    try expectAlarmMetadata(mainRec.alarms, 20, 8, 5, A.Alarm0020.condition, A.Alarm0020.cause);
    try expectAlarmMetadata(mainRec.alarms, 20, 10, 0, A.Alarm0020.condition, A.Alarm0020.cause);
    try expectAlarmMetadata(mainRec.alarms, 21, 2, 4, A.Alarm0021.condition, A.Alarm0021.cause);
    try expectAlarmMetadata(mainRec.alarms, 22, 2, 5, A.Alarm0022.condition, A.Alarm0022.cause);
    try expectAlarmMetadata(mainRec.alarms, 23, 2, 6, A.Alarm0023.condition, A.Alarm0023.cause);
    try expectAlarmMetadata(mainRec.alarms, 25, 3, 0, A.Alarm0025.condition, A.Alarm0025.cause);
    try expectAlarmMetadata(mainRec.alarms, 26, 4, 0, A.Alarm0026.condition, A.Alarm0026.cause);
    try expectAlarmMetadata(mainRec.alarms, 29, 5, 7, A.Alarm0029.condition, A.Alarm0029.cause);
    try expectAlarmMetadata(mainRec.alarms, 30, 7, 0, A.Alarm0030.condition, A.Alarm0030.cause);

    // Covers 0016 (immediate empty fence).
    const emptyRec = try zkcfg.parser.zkSourceScan(
        arena.allocator(),
        try h.toCodePoints(arena.allocator(), "===\n===\n"),
    );
    try expectAlarmMetadata(emptyRec.alarms, 16, 1, 0, A.Alarm0016.condition, A.Alarm0016.cause);

    // Covers 0017 (blank-line-only empty fence).
    const blankRec = try zkcfg.parser.zkSourceScan(
        arena.allocator(),
        try h.toCodePoints(arena.allocator(), "===\n\n===\n"),
    );
    try expectAlarmMetadata(blankRec.alarms, 17, 2, 0, A.Alarm0017.condition, A.Alarm0017.cause);

    // Covers 0024 (unclosed fence at EOF).
    const unclosedRec = try zkcfg.parser.zkSourceScan(
        arena.allocator(),
        try h.toCodePoints(arena.allocator(), "===\nk: v"),
    );
    try expectAlarmMetadata(unclosedRec.alarms, 24, 1, 4, A.Alarm0024.condition, A.Alarm0024.cause);

    // Covers 0027 (incomplete opening indicator) and 0028 (incomplete closing indicator).
    const incompleteRec = try zkcfg.parser.zkSourceScan(
        arena.allocator(),
        try h.toCodePoints(arena.allocator(), "==\nk: v\n=="),
    );
    try expectAlarmMetadata(incompleteRec.alarms, 27, 0, 0, A.Alarm0027.condition, A.Alarm0027.cause);
    try expectAlarmMetadata(incompleteRec.alarms, 28, 2, 0, A.Alarm0028.condition, A.Alarm0028.cause);
}

test "document: large frontmatter detects duplicate keys and ignores malformed pairs" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var raw: std.ArrayList(u8) = .empty;
    try raw.appendSlice(allocator, "===\n");
    try raw.appendSlice(allocator, "key0\n");
    var index: usize = 0;
    while (index < 1000) : (index += 1) {
        var lineBuf: [32]u8 = undefined;
        const line = try std.fmt.bufPrint(&lineBuf, "key{d}: value-{d}\n", .{ index, index });
        try raw.appendSlice(allocator, line);
    }
    try raw.appendSlice(allocator, "key0: dup-first\n");
    try raw.appendSlice(allocator, "key999: dup-last\n");
    try raw.appendSlice(allocator, "===");

    const buffer = try h.toCodePoints(allocator, raw.items);
    const record = try zkcfg.parser.zkSourceScan(allocator, buffer);
    try h.expectAlarmIds(record.alarms, &[_]usize{ 25, 30, 30 });
    try std.testing.expectEqual(@as(usize, 1000), record.seenKeys.count());
}
