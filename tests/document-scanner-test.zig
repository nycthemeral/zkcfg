//! Tests for the document scanner, alarm collection, and lossless preservation
//! specified in design.md and zkcfg-grammar.md.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");

test "document: valid frontmatter with multiple entries produces zero alarms and is lossless" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\ntitle: zkcfg\ncount: 42\nflag: true\n===");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expect(h.findOpeningIndicator(record) != null);
    try std.testing.expect(h.findClosingIndicator(record) != null);
    try std.testing.expectEqual(@as(usize, 3), h.countKeyValuePairs(record));
    try h.expectCodePoints("title", h.getKeyValuePair(record, 0).?.key.items);
    try h.expectCodePoints("zkcfg", h.getKeyValuePair(record, 0).?.value.items);
    try h.expectCodePoints("count", h.getKeyValuePair(record, 1).?.key.items);
    try h.expectCodePoints("42", h.getKeyValuePair(record, 1).?.value.items);
    try h.expectCodePoints("flag", h.getKeyValuePair(record, 2).?.key.items);
    try h.expectCodePoints("true", h.getKeyValuePair(record, 2).?.value.items);
    try std.testing.expectEqual(@as(usize, 0), record.alarms.items.len);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: valid frontmatter without trailing newline produces zero alarms and is lossless" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\nname: zkcfg\n===");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expectEqual(@as(usize, 1), h.countKeyValuePairs(record));
    try std.testing.expectEqual(@as(usize, 0), record.alarms.items.len);
    try h.expectPosition(2, 3, record.bufferEnd);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: empty buffer produces no slots and no alarms" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expectEqual(@as(usize, 0), record.slots.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.alarms.items.len);
    try h.expectPosition(0, 0, record.bufferStart);
    try h.expectPosition(0, 0, record.bufferEnd);
}

test "document: leading whitespace triggers Alarm0001 and preserves input" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), " ===\n\tk: v\n ===");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expectEqual(@as(usize, 3), h.countAlarm(record.alarms, 1));
    try std.testing.expectEqual(@as(usize, 3), record.alarms.items.len);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: blank line at start of document emits Alarm0012 only" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        "\n===\nk: v\n===",
        "\r\n===\nk: v\n===",
    };

    for (cases) |raw| {
        const buffer = try h.toCodePoints(arena.allocator(), raw);
        const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

        try h.expectAlarmIds(record.alarms, &[_]usize{12});
        try h.expectPosition(0, 0, record.alarms.items[0].location.beginning);
        try h.expectOptionalPosition(1, 0, h.findOpeningIndicator(record).?.openingIndicatorFirstPosition);
        try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
    }
}

test "document: content before fence emits Alarm0011 and blank line before fence emits Alarm0012" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "hi\r\n\r\n===\nk: v\n===\n");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expect(h.countAlarm(record.alarms, 11) > 0);
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 12));
    for (record.alarms.items) |alarm| {
        if (alarm.id == 11) {
            try std.testing.expectEqual(@as(usize, 0), alarm.location.beginning.lineNumber);
        }
        if (alarm.id == 12) {
            try h.expectPosition(1, 0, alarm.location.beginning);
        }
    }
    try std.testing.expectEqual(@as(usize, 1), record.precedingLineEndings.items.len);
    try h.expectOptionalPosition(1, 0, record.precedingLineEndings.items[0].carriageReturnPosition);
    try h.expectOptionalPosition(1, 1, record.precedingLineEndings.items[0].lineFeedPosition);
    try h.expectOptionalPosition(2, 0, h.findOpeningIndicator(record).?.openingIndicatorFirstPosition);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: every complete === after close emits Alarm0013" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\na: 1\n===\n===\nb: 2\n===\n");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expectEqual(@as(usize, 2), h.countAlarm(record.alarms, 13));
    var matchIndex: usize = 0;
    for (record.alarms.items) |alarm| {
        if (alarm.id == 13) {
            const expectedLine: usize = if (matchIndex == 0) 3 else 5;
            try h.expectPosition(expectedLine, 0, alarm.location.beginning);
            matchIndex += 1;
        }
    }
    try std.testing.expect(h.countAlarm(record.alarms, 20) > 0);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: empty fence with zero interior lines emits Alarm0016" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\n===");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try h.expectAlarmIds(record.alarms, &[_]usize{16});
    try h.expectPosition(1, 0, record.alarms.items[0].location.beginning);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: empty fence with only blank lines emits Alarm0017 for LF, CRLF, and whitespace" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        "===\n\n===\n",
        "===\r\n\r\n===\r\n",
        "===\n  \n===\n",
    };

    for (cases, 0..) |raw, idx| {
        const buffer = try h.toCodePoints(arena.allocator(), raw);
        const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

        try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 17));
        try std.testing.expectEqual(@as(usize, 0), h.countAlarm(record.alarms, 16));
        if (idx == 2) {
            try std.testing.expectEqual(@as(usize, 2), h.countAlarm(record.alarms, 1));
        }
        try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
    }
}

test "document: incomplete = lines still open and close fences losslessly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const incompleteFence = try h.toCodePoints(arena.allocator(), "==\na: 1\n==\n");
    const incompleteRec = try zkcfg.parser.zkSourceScan(arena.allocator(), incompleteFence);
    try h.expectOptionalPosition(0, 0, h.findOpeningIndicator(incompleteRec).?.openingIndicatorFirstPosition);
    try h.expectOptionalPosition(2, 0, h.findClosingIndicator(incompleteRec).?.closingIndicatorFirstPosition);
    try std.testing.expectEqual(@as(usize, 1), h.countKeyValuePairs(incompleteRec));
    try h.expectCodePoints("a", h.getKeyValuePair(incompleteRec, 0).?.key.items);
    try h.expectCodePoints("1", h.getKeyValuePair(incompleteRec, 0).?.value.items);
    try h.expectAlarmIds(incompleteRec.alarms, &[_]usize{ 20, 27, 28 });
    try h.expectLosslessReconstruction(arena.allocator(), incompleteFence, incompleteRec);

    const buffer = try h.toCodePoints(arena.allocator(), "=pre\n===\n=mid\na: 1\n===\n=post\n");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try h.expectOptionalPosition(0, 0, h.findOpeningIndicator(record).?.openingIndicatorFirstPosition);
    try h.expectOptionalPosition(1, 0, h.findClosingIndicator(record).?.closingIndicatorFirstPosition);
    try std.testing.expectEqual(@as(usize, 3), h.countAlarm(record.alarms, 13));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 16));
    try std.testing.expectEqual(@as(usize, 0), h.countAlarm(record.alarms, 17));
    try std.testing.expectEqual(@as(usize, 0), h.countKeyValuePairs(record));
    try std.testing.expect(h.countAlarm(record.alarms, 23) > 0);
    try std.testing.expect(h.countAlarm(record.alarms, 20) > 0);
    try std.testing.expectEqual(@as(usize, 3), h.countAlarm(record.alarms, 27));
    try std.testing.expectEqual(@as(usize, 0), h.countAlarm(record.alarms, 28));
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: bare = and == emit Alarm0027, Alarm0028, and Alarm0024 across regions" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "=\n==\n===\n=\n==\nk: v\n===\n==\n");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expectEqual(@as(usize, 4), h.countAlarm(record.alarms, 27));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 28));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 16));
    try std.testing.expectEqual(@as(usize, 5), h.countAlarm(record.alarms, 13));
    try std.testing.expect(h.countAlarm(record.alarms, 20) > 0);
    try std.testing.expectEqual(@as(usize, 0), h.countKeyValuePairs(record));
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);

    const onlyPair = try h.toCodePoints(arena.allocator(), "==");
    const onlyPairRec = try zkcfg.parser.zkSourceScan(arena.allocator(), onlyPair);
    try h.expectAlarmIds(onlyPairRec.alarms, &[_]usize{ 24, 27 });
    try h.expectLosslessReconstruction(arena.allocator(), onlyPair, onlyPairRec);
}

test "document: =key: value inside fence closes block as incomplete closing indicator" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\n=key: value\n===\n");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try h.expectOptionalPosition(0, 0, h.findOpeningIndicator(record).?.openingIndicatorFirstPosition);
    try h.expectOptionalPosition(1, 0, h.findClosingIndicator(record).?.closingIndicatorFirstPosition);
    try std.testing.expectEqual(@as(usize, 0), h.countKeyValuePairs(record));
    const partial = record.slots.items[1].closingIndicator.?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), partial.closingIndicatorFirst);
    try std.testing.expect(partial.closingIndicatorSecond == null);
    try std.testing.expect(partial.closingIndicatorThird == null);
    try std.testing.expectEqual(@as(usize, 10), partial.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 13));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 16));
    try std.testing.expectEqual(@as(usize, 0), h.countAlarm(record.alarms, 17));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 18));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 28));
    try std.testing.expect(h.countAlarm(record.alarms, 20) > 0);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: trailing content on opening and closing lines emits respective alarms" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "=== \tx\nk: v\n=== \ty");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 21));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 22));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 23));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 18));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 19));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(record.alarms, 20));
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: post-fence blank line and content emit Alarm0020 with accurate positions" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\nk: v\n===\n\r\nxy");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expect(h.countAlarm(record.alarms, 20) > 0);
    try std.testing.expectEqual(@as(usize, 2), record.postLineEndings.items.len);
    try h.expectOptionalPosition(2, 3, record.postLineEndings.items[0].lineFeedPosition);
    try h.expectOptionalPosition(3, 0, record.postLineEndings.items[1].carriageReturnPosition);
    try h.expectOptionalPosition(3, 1, record.postLineEndings.items[1].lineFeedPosition);
    try h.expectPosition(4, 2, record.bufferEnd);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: unclosed fence emits Alarm0024 at exact EOF and retains parsed entries" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const openingOnly = try h.toCodePoints(arena.allocator(), "===");
    const openingRecord = try zkcfg.parser.zkSourceScan(arena.allocator(), openingOnly);
    try h.expectAlarmIds(openingRecord.alarms, &[_]usize{24});
    try h.expectPosition(0, 3, openingRecord.alarms.items[0].location.beginning);
    try h.expectPosition(0, 3, openingRecord.bufferEnd);
    try h.expectLosslessReconstruction(arena.allocator(), openingOnly, openingRecord);

    const withEntry = try h.toCodePoints(arena.allocator(), "===\nk: v");
    const entryRecord = try zkcfg.parser.zkSourceScan(arena.allocator(), withEntry);
    try h.expectAlarmIds(entryRecord.alarms, &[_]usize{24});
    try h.expectPosition(1, 4, entryRecord.alarms.items[0].location.beginning);
    try h.expectPosition(1, 4, entryRecord.bufferEnd);
    try std.testing.expectEqual(@as(usize, 1), h.countKeyValuePairs(entryRecord));
    try h.expectCodePoints("k", h.getKeyValuePair(entryRecord, 0).?.key.items);
    try h.expectCodePoints("v", h.getKeyValuePair(entryRecord, 0).?.value.items);
    try h.expectLosslessReconstruction(arena.allocator(), withEntry, entryRecord);
}

test "document: collects malformed entry alarms (0025, 0026, 0029) without halting" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\nplain\n: value\nempty: \nok: yes\n===");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try h.expectAlarmIds(record.alarms, &[_]usize{ 25, 26, 29 });
    try std.testing.expectEqual(@as(usize, 4), h.countKeyValuePairs(record));
    try h.expectCodePoints("ok", h.getKeyValuePair(record, 3).?.key.items);
    try h.expectCodePoints("yes", h.getKeyValuePair(record, 3).?.value.items);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: duplicate key emits Alarm0030 and preserves every entry in order" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\na: 1\nab: 2\na: 3\n===");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try h.expectAlarmIds(record.alarms, &[_]usize{30});
    try h.expectPosition(3, 0, record.alarms.items[0].location.beginning);
    try std.testing.expectEqual(@as(usize, 3), h.countKeyValuePairs(record));
    try h.expectCodePoints("a", h.getKeyValuePair(record, 0).?.key.items);
    try h.expectCodePoints("ab", h.getKeyValuePair(record, 1).?.key.items);
    try h.expectCodePoints("a", h.getKeyValuePair(record, 2).?.key.items);
    try h.expectCodePoints("1", h.getKeyValuePair(record, 0).?.value.items);
    try h.expectCodePoints("2", h.getKeyValuePair(record, 1).?.value.items);
    try h.expectCodePoints("3", h.getKeyValuePair(record, 2).?.value.items);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: duplicate empty keys emit Alarm0026 on each and Alarm0030 on every repeat" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\n: 1\n: 2\n: 3\n===");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try h.expectAlarmIds(record.alarms, &[_]usize{ 26, 26, 26, 30, 30 });
    try std.testing.expectEqual(@as(usize, 3), h.countAlarm(record.alarms, 26));
    try std.testing.expectEqual(@as(usize, 2), h.countAlarm(record.alarms, 30));
    var dupIndex: usize = 0;
    for (record.alarms.items) |alarm| {
        if (alarm.id == 30) {
            const expectedLine: usize = if (dupIndex == 0) 2 else 3;
            try h.expectPosition(expectedLine, 0, alarm.location.beginning);
            dupIndex += 1;
        }
    }
    try std.testing.expectEqual(@as(usize, 3), h.countKeyValuePairs(record));
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}

test "document: Alarm0030 fires on every repeat and handles Unicode, case, whitespace, and malformed lines" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const triple = try h.toCodePoints(arena.allocator(), "===\na: 1\na: 2\na: 3\n===");
    const tripleRec = try zkcfg.parser.zkSourceScan(arena.allocator(), triple);
    try h.expectAlarmIds(tripleRec.alarms, &[_]usize{ 30, 30 });
    try h.expectPosition(2, 0, tripleRec.alarms.items[0].location.beginning);
    try h.expectPosition(3, 0, tripleRec.alarms.items[1].location.beginning);

    const unicode = try h.toCodePoints(arena.allocator(), "===\ncaf\xC3\xA9: 1\ncaf\xC3\xA9: 2\n===");
    const unicodeRec = try zkcfg.parser.zkSourceScan(arena.allocator(), unicode);
    try h.expectAlarmIds(unicodeRec.alarms, &[_]usize{30});
    try h.expectPosition(2, 0, unicodeRec.alarms.items[0].location.beginning);

    const diffCase = try h.toCodePoints(arena.allocator(), "===\na: 1\nA: 2\n===");
    const diffCaseRec = try zkcfg.parser.zkSourceScan(arena.allocator(), diffCase);
    try std.testing.expectEqual(@as(usize, 0), diffCaseRec.alarms.items.len);

    const indented = try h.toCodePoints(arena.allocator(), "===\na: 1\n a: 2\n===");
    const indentedRec = try zkcfg.parser.zkSourceScan(arena.allocator(), indented);
    try h.expectAlarmIds(indentedRec.alarms, &[_]usize{ 1, 30 });

    const malformed = try h.toCodePoints(arena.allocator(), "===\nplain\nplain: 1\n===");
    const malformedRec = try zkcfg.parser.zkSourceScan(arena.allocator(), malformed);
    try h.expectAlarmIds(malformedRec.alarms, &[_]usize{25});
}
