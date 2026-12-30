//! Edge-case tests for independent parser recognizers:
//! leading whitespace, opening/closing indicators, key-value pairs, and line endings.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");

test "leading whitespace: rejects EOF, line endings, and non-ASCII whitespace; records exact fields" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const nonMatches = [_][]const u8{ "", "\n", "\r", "\xC2\xA0" }; // includes U+00A0 NBSP
    for (nonMatches) |raw| {
        const buf = try h.toCodePoints(arena.allocator(), raw);
        try std.testing.expect(
            (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
                arena.allocator(),
                h.makeCursor(buf, 0, 0, 0),
            )) == null,
        );
    }

    const buf = try h.toCodePoints(arena.allocator(), " \t");
    const spaceRes = (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        h.makeCursor(buf, 3, 2, 0),
    )).?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, ' '), spaceRes.leadingWhitespace.space);
    try h.expectOptionalPosition(3, 2, spaceRes.leadingWhitespace.spacePosition);
    try std.testing.expect(spaceRes.leadingWhitespace.tab == null);
    try std.testing.expect(spaceRes.leadingWhitespace.tabPosition == null);
    try std.testing.expectEqual(@as(usize, 1), spaceRes.leadingWhitespace.alarms0001.items.len);
    try h.expectPosition(3, 2, spaceRes.leadingWhitespace.alarms0001.items[0].alarmPosition);
    try h.expectCursor(spaceRes.cursor, 1, 3, 3, '\t');

    const tabRes = (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        spaceRes.cursor,
    )).?;
    try std.testing.expect(tabRes.leadingWhitespace.space == null);
    try std.testing.expect(tabRes.leadingWhitespace.spacePosition == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\t'), tabRes.leadingWhitespace.tab);
    try h.expectOptionalPosition(3, 3, tabRes.leadingWhitespace.tabPosition);
    try std.testing.expectEqual(@as(usize, 1), tabRes.leadingWhitespace.alarms0001.items.len);
    try h.expectPosition(3, 3, tabRes.leadingWhitespace.alarms0001.items[0].alarmPosition);
    try h.expectCursor(tabRes.cursor, 2, 3, 4, null);
}

test "opening indicator: handles EOF, non-zero cursor, interrupted ===, ====, and lone CR" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const empty = try h.toCodePoints(arena.allocator(), "");
    try std.testing.expect(
        (try zkcfg.openingIndicator.recognizeOpeningIndicator(
            arena.allocator(),
            h.makeCursor(empty, 0, 0, 0),
        )) == null,
    );

    const interrupted = try h.toCodePoints(arena.allocator(), "=a=b=c d\r");
    const res = (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        h.makeCursor(interrupted, 2, 1, 0),
    )).?;
    const rec = res.openingIndicator;
    try h.expectOptionalPosition(2, 1, rec.openingIndicatorFirstPosition);
    try h.expectOptionalPosition(2, 3, rec.openingIndicatorSecondPosition);
    try h.expectOptionalPosition(2, 5, rec.openingIndicatorThirdPosition);
    try std.testing.expectEqual(@as(usize, 5), rec.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 5), rec.unexpectedContentPosition.items.len);
    const expectedUnexpected = [_]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c', ' ', 'd' };
    const expectedCols = [_]usize{ 2, 4, 6, 7, 8 };
    for (expectedUnexpected, expectedCols, 0..) |cp, col, idx| {
        try std.testing.expectEqual(cp, rec.unexpectedContent.items[idx].unexpectedContent);
        try h.expectPosition(2, col, rec.unexpectedContentPosition.items[idx].unexpectedContentPosition);
    }
    try std.testing.expectEqual(@as(usize, 1), rec.alarms0021.items.len);
    try h.expectPosition(2, 7, rec.alarms0021.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), rec.alarms0022.items.len);
    try std.testing.expectEqual(@as(usize, 4), rec.alarms0023.items.len);
    try h.expectPosition(2, 2, rec.alarms0023.items[0].alarmPosition);
    try h.expectPosition(2, 4, rec.alarms0023.items[1].alarmPosition);
    try h.expectPosition(2, 6, rec.alarms0023.items[2].alarmPosition);
    try h.expectPosition(2, 8, rec.alarms0023.items[3].alarmPosition);
    try h.expectCursor(res.cursor, 8, 2, 9, '\r');

    // Spaces and tabs between all indicator characters.
    const wsBuf = try h.toCodePoints(arena.allocator(), "= \t= = \t\r");
    const wsRes = (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        h.makeCursor(wsBuf, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(usize, 3), wsRes.openingIndicator.alarms0021.items.len);
    try h.expectPosition(0, 1, wsRes.openingIndicator.alarms0021.items[0].alarmPosition);
    try h.expectPosition(0, 4, wsRes.openingIndicator.alarms0021.items[1].alarmPosition);
    try h.expectPosition(0, 6, wsRes.openingIndicator.alarms0021.items[2].alarmPosition);
    try std.testing.expectEqual(@as(usize, 2), wsRes.openingIndicator.alarms0022.items.len);
    try h.expectPosition(0, 2, wsRes.openingIndicator.alarms0022.items[0].alarmPosition);
    try h.expectPosition(0, 7, wsRes.openingIndicator.alarms0022.items[1].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), wsRes.openingIndicator.alarms0023.items.len);

    // Fourth '=' is treated as unexpected content with Alarm0023.
    const fourEq = try h.toCodePoints(arena.allocator(), "====\n");
    const fourRes = (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        h.makeCursor(fourEq, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(usize, 1), fourRes.openingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(
        @as(zkcfg.parserTypes.CodePoint, '='),
        fourRes.openingIndicator.unexpectedContent.items[0].unexpectedContent,
    );
    try h.expectPosition(
        0,
        3,
        fourRes.openingIndicator.unexpectedContentPosition.items[0].unexpectedContentPosition,
    );
    try std.testing.expectEqual(@as(usize, 1), fourRes.openingIndicator.alarms0023.items.len);
    try h.expectPosition(0, 3, fourRes.openingIndicator.alarms0023.items[0].alarmPosition);
}

test "closing indicator: handles EOF, non-zero cursor, interrupted ===, ====, and lone CR" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const empty = try h.toCodePoints(arena.allocator(), "");
    try std.testing.expect(
        (try zkcfg.closingIndicator.recognizeClosingIndicator(
            arena.allocator(),
            h.makeCursor(empty, 0, 0, 0),
        )) == null,
    );

    const interrupted = try h.toCodePoints(arena.allocator(), "=a=b=c d\r");
    const res = (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        h.makeCursor(interrupted, 4, 2, 0),
    )).?;
    const rec = res.closingIndicator;
    try h.expectOptionalPosition(4, 2, rec.closingIndicatorFirstPosition);
    try h.expectOptionalPosition(4, 4, rec.closingIndicatorSecondPosition);
    try h.expectOptionalPosition(4, 6, rec.closingIndicatorThirdPosition);
    try std.testing.expectEqual(@as(usize, 5), rec.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 1), rec.alarms0018.items.len);
    try h.expectPosition(4, 8, rec.alarms0018.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), rec.alarms0019.items.len);
    try std.testing.expectEqual(@as(usize, 4), rec.alarms0020.items.len);
    try h.expectPosition(4, 3, rec.alarms0020.items[0].alarmPosition);
    try h.expectPosition(4, 5, rec.alarms0020.items[1].alarmPosition);
    try h.expectPosition(4, 7, rec.alarms0020.items[2].alarmPosition);
    try h.expectPosition(4, 9, rec.alarms0020.items[3].alarmPosition);
    try h.expectCursor(res.cursor, 8, 4, 10, '\r');

    const wsBuf = try h.toCodePoints(arena.allocator(), "= \t= = \t\r");
    const wsRes = (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        h.makeCursor(wsBuf, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(usize, 3), wsRes.closingIndicator.alarms0018.items.len);
    try h.expectPosition(0, 1, wsRes.closingIndicator.alarms0018.items[0].alarmPosition);
    try h.expectPosition(0, 4, wsRes.closingIndicator.alarms0018.items[1].alarmPosition);
    try h.expectPosition(0, 6, wsRes.closingIndicator.alarms0018.items[2].alarmPosition);
    try std.testing.expectEqual(@as(usize, 2), wsRes.closingIndicator.alarms0019.items.len);
    try h.expectPosition(0, 2, wsRes.closingIndicator.alarms0019.items[0].alarmPosition);
    try h.expectPosition(0, 7, wsRes.closingIndicator.alarms0019.items[1].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), wsRes.closingIndicator.alarms0020.items.len);

    const fourEq = try h.toCodePoints(arena.allocator(), "====\r");
    const fourRes = (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        h.makeCursor(fourEq, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(usize, 1), fourRes.closingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(
        @as(zkcfg.parserTypes.CodePoint, '='),
        fourRes.closingIndicator.unexpectedContent.items[0].unexpectedContent,
    );
    try std.testing.expectEqual(@as(usize, 1), fourRes.closingIndicator.alarms0020.items.len);
    try h.expectPosition(0, 3, fourRes.closingIndicator.alarms0020.items[0].alarmPosition);
    try h.expectCursor(fourRes.cursor, 4, 0, 4, '\r');
}

test "key-value pair: exact locations, firstColonPosition, double colon, spaces in key, and CR stop" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const multiColon = try h.toCodePoints(arena.allocator(), "a:b: v\r\n");
    const res = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(multiColon, 2, 1, 0),
    )).?;
    const pair = res.keyValuePair;
    try h.expectCodePoints("a:b", pair.key.items);
    try h.expectLocation(2, 1, 2, 3, pair.keyLocation);
    try h.expectOptionalPosition(2, 2, pair.firstColonPosition);
    try h.expectPosition(2, 4, pair.colonPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, ':'), pair.colon);
    try h.expectPosition(2, 5, pair.spacePosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, ' '), pair.space);
    try h.expectCodePoints("v", pair.value.items);
    try h.expectLocation(2, 6, 2, 6, pair.valueLocation);
    try h.expectLocation(2, 1, 2, 6, pair.keyValuePairLocation);
    try std.testing.expectEqual(@as(usize, 0), pair.alarms0025.items.len);
    try std.testing.expectEqual(@as(usize, 0), pair.alarms0026.items.len);
    try std.testing.expectEqual(@as(usize, 0), pair.alarms0029.items.len);
    try h.expectCursor(res.cursor, 6, 2, 7, '\r');

    const doubleColon = try h.toCodePoints(arena.allocator(), "a:: v\r");
    const dcRes = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(doubleColon, 0, 0, 0),
    )).?;
    try h.expectCodePoints("a:", dcRes.keyValuePair.key.items);
    try h.expectCodePoints("v", dcRes.keyValuePair.value.items);
    try h.expectOptionalPosition(0, 1, dcRes.keyValuePair.firstColonPosition);
    try h.expectPosition(0, 2, dcRes.keyValuePair.colonPosition);
    try h.expectPosition(0, 3, dcRes.keyValuePair.spacePosition);
    try h.expectCursor(dcRes.cursor, 5, 0, 5, '\r');

    const spacedKey = try h.toCodePoints(arena.allocator(), "my key\t1: val\r");
    const skRes = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(spacedKey, 0, 0, 0),
    )).?;
    try h.expectCodePoints("my key\t1", skRes.keyValuePair.key.items);
    try h.expectCodePoints("val", skRes.keyValuePair.value.items);
    try std.testing.expectEqual(@as(usize, 0), skRes.keyValuePair.alarms0025.items.len);
    try h.expectCursor(skRes.cursor, 13, 0, 13, '\r');

    const noSpace = try h.toCodePoints(arena.allocator(), "a:b\r");
    const nsRes = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(noSpace, 1, 0, 0),
    )).?;
    try h.expectCodePoints("a:b", nsRes.keyValuePair.key.items);
    try h.expectOptionalPosition(1, 1, nsRes.keyValuePair.firstColonPosition);
    try std.testing.expect(nsRes.keyValuePair.colon == null);
    try std.testing.expect(nsRes.keyValuePair.space == null);
    try std.testing.expectEqual(@as(usize, 1), nsRes.keyValuePair.alarms0025.items.len);
    try h.expectPosition(1, 0, nsRes.keyValuePair.alarms0025.items[0].alarmPosition);
    try h.expectCursor(nsRes.cursor, 3, 1, 3, '\r');
}

test "key-value pair: empty key + empty value together and indented empty key" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const bothEmpty = try h.toCodePoints(arena.allocator(), ": \n");
    const bothRes = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(bothEmpty, 1, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(usize, 0), bothRes.keyValuePair.key.items.len);
    try std.testing.expectEqual(@as(usize, 0), bothRes.keyValuePair.value.items.len);
    try std.testing.expectEqual(@as(usize, 0), bothRes.keyValuePair.alarms0025.items.len);
    try std.testing.expectEqual(@as(usize, 1), bothRes.keyValuePair.alarms0026.items.len);
    try h.expectPosition(1, 0, bothRes.keyValuePair.alarms0026.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), bothRes.keyValuePair.alarms0029.items.len);
    try h.expectPosition(1, 2, bothRes.keyValuePair.alarms0029.items[0].alarmPosition);
    try h.expectLocation(1, 0, 1, 0, bothRes.keyValuePair.keyLocation);
    try h.expectLocation(1, 2, 1, 2, bothRes.keyValuePair.valueLocation);
    try h.expectLocation(1, 0, 1, 1, bothRes.keyValuePair.keyValuePairLocation);
    try h.expectCursor(bothRes.cursor, 2, 1, 2, '\n');

    // Empty key starting at col 1 (after leading whitespace) still emits Alarm0026 at col 1.
    const indented = try h.toCodePoints(arena.allocator(), ": val\n");
    const indRes = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(indented, 1, 1, 0),
    )).?;
    try std.testing.expectEqual(@as(usize, 0), indRes.keyValuePair.key.items.len);
    try h.expectCodePoints("val", indRes.keyValuePair.value.items);
    try h.expectPosition(1, 1, indRes.keyValuePair.colonPosition);
    try std.testing.expectEqual(@as(usize, 0), indRes.keyValuePair.alarms0025.items.len);
    try std.testing.expectEqual(@as(usize, 1), indRes.keyValuePair.alarms0026.items.len);
    try h.expectPosition(1, 1, indRes.keyValuePair.alarms0026.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), indRes.keyValuePair.alarms0029.items.len);
}

test "line endings: LF followed by CR stays two endings, consecutive CRs, and lone CR at EOF" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\n\rk: v\r\r===\r");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expectEqual(@as(usize, 4), record.lineEndings.items.len);
    // Line 0: LF at (0, 3)
    try std.testing.expect(record.lineEndings.items[0].carriageReturn == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), record.lineEndings.items[0].lineFeed);
    try h.expectOptionalPosition(0, 3, record.lineEndings.items[0].lineFeedPosition);
    // Line 1: lone CR at (1, 0) — NOT merged with previous LF
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\r'), record.lineEndings.items[1].carriageReturn);
    try std.testing.expect(record.lineEndings.items[1].lineFeed == null);
    try h.expectOptionalPosition(1, 0, record.lineEndings.items[1].carriageReturnPosition);
    // Line 2: lone CR at (2, 4)
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\r'), record.lineEndings.items[2].carriageReturn);
    try std.testing.expect(record.lineEndings.items[2].lineFeed == null);
    try h.expectOptionalPosition(2, 4, record.lineEndings.items[2].carriageReturnPosition);
    // Line 3: consecutive lone CR at (3, 0)
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\r'), record.lineEndings.items[3].carriageReturn);
    try std.testing.expect(record.lineEndings.items[3].lineFeed == null);
    try h.expectOptionalPosition(3, 0, record.lineEndings.items[3].carriageReturnPosition);
    // Line 4: lone CR after closing === at EOF (4, 3) emits postLineEnding Alarm0020
    try std.testing.expectEqual(@as(usize, 1), record.postLineEndings.items.len);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        record.postLineEndings.items[0].carriageReturn,
    );
    try std.testing.expect(record.postLineEndings.items[0].lineFeed == null);
    try h.expectOptionalPosition(4, 3, record.postLineEndings.items[0].carriageReturnPosition);
    try h.expectAlarmIds(record.alarms, &[_]usize{20});

    try h.expectPosition(5, 0, record.bufferEnd);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}
