//! Tests for the independent recognizers specified in design.md and
//! the frontmatter grammar rules in zkcfg-grammar.md.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");

test "leading whitespace: recognizes space and tab with Alarm0001 and advances by one" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), " \ta");
    const spaceRes = (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        h.makeCursor(buffer, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, ' '), spaceRes.leadingWhitespace.space);
    try h.expectOptionalPosition(0, 0, spaceRes.leadingWhitespace.spacePosition);
    try std.testing.expectEqual(@as(usize, 1), spaceRes.leadingWhitespace.alarms0001.items.len);
    try h.expectCursor(spaceRes.cursor, 1, 0, 1, '\t');

    const tabRes = (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        spaceRes.cursor,
    )).?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\t'), tabRes.leadingWhitespace.tab);
    try h.expectOptionalPosition(0, 1, tabRes.leadingWhitespace.tabPosition);
    try std.testing.expectEqual(@as(usize, 1), tabRes.leadingWhitespace.alarms0001.items.len);
    try h.expectCursor(tabRes.cursor, 2, 0, 2, 'a');

    try std.testing.expect(
        (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(arena.allocator(), tabRes.cursor)) == null,
    );
}

test "opening indicator: recognizes exact === and stops before line ending" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\n");
    const res = (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        h.makeCursor(buffer, 0, 0, 0),
    )).?;

    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.openingIndicator.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.openingIndicator.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.openingIndicator.openingIndicatorThird);
    try h.expectOptionalPosition(0, 0, res.openingIndicator.openingIndicatorFirstPosition);
    try h.expectOptionalPosition(0, 1, res.openingIndicator.openingIndicatorSecondPosition);
    try h.expectOptionalPosition(0, 2, res.openingIndicator.openingIndicatorThirdPosition);
    try std.testing.expectEqual(@as(usize, 0), res.openingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 0), res.openingIndicator.alarms0021.items.len);
    try std.testing.expectEqual(@as(usize, 0), res.openingIndicator.alarms0022.items.len);
    try std.testing.expectEqual(@as(usize, 0), res.openingIndicator.alarms0023.items.len);
    try std.testing.expectEqual(@as(usize, 0), res.openingIndicator.alarms0027.items.len);
    try h.expectCursor(res.cursor, 3, 0, 3, '\n');
}

test "opening indicator: preserves partial and interrupted sequences losslessly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const nonMatch = try h.toCodePoints(arena.allocator(), "abc");
    try std.testing.expect(
        (try zkcfg.openingIndicator.recognizeOpeningIndicator(
            arena.allocator(),
            h.makeCursor(nonMatch, 0, 0, 0),
        )) == null,
    );

    const interrupted = try h.toCodePoints(arena.allocator(), "= =\tx");
    const res = (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        h.makeCursor(interrupted, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.openingIndicator.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.openingIndicator.openingIndicatorSecond);
    try std.testing.expect(res.openingIndicator.openingIndicatorThird == null);
    try h.expectOptionalPosition(0, 0, res.openingIndicator.openingIndicatorFirstPosition);
    try h.expectOptionalPosition(0, 2, res.openingIndicator.openingIndicatorSecondPosition);
    try std.testing.expectEqual(@as(usize, 3), res.openingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 1), res.openingIndicator.alarms0021.items.len);
    try std.testing.expectEqual(@as(usize, 1), res.openingIndicator.alarms0022.items.len);
    try std.testing.expectEqual(@as(usize, 1), res.openingIndicator.alarms0023.items.len);
    try std.testing.expectEqual(@as(usize, 1), res.openingIndicator.alarms0027.items.len);
    try h.expectPosition(0, 0, res.openingIndicator.alarms0027.items[0].alarmPosition);
    try h.expectCursor(res.cursor, 5, 0, 5, null);

    const single = try h.toCodePoints(arena.allocator(), "=foo\n");
    const singleRes = (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        h.makeCursor(single, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '='),
        singleRes.openingIndicator.openingIndicatorFirst,
    );
    try std.testing.expect(singleRes.openingIndicator.openingIndicatorSecond == null);
    try std.testing.expect(singleRes.openingIndicator.openingIndicatorThird == null);
    try std.testing.expectEqual(@as(usize, 3), singleRes.openingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 1), singleRes.openingIndicator.alarms0027.items.len);
    try h.expectPosition(0, 0, singleRes.openingIndicator.alarms0027.items[0].alarmPosition);
    try h.expectCursor(singleRes.cursor, 4, 0, 4, '\n');

    const pair = try h.toCodePoints(arena.allocator(), "==");
    const pairRes = (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        h.makeCursor(pair, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), pairRes.openingIndicator.openingIndicatorFirst);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '='),
        pairRes.openingIndicator.openingIndicatorSecond,
    );
    try std.testing.expect(pairRes.openingIndicator.openingIndicatorThird == null);
    try std.testing.expectEqual(@as(usize, 0), pairRes.openingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 1), pairRes.openingIndicator.alarms0027.items.len);
    try h.expectPosition(0, 0, pairRes.openingIndicator.alarms0027.items[0].alarmPosition);
    try h.expectCursor(pairRes.cursor, 2, 0, 2, null);
}

test "opening indicator: records space, tab, and content alarms after === and stops at line ending or EOF" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const withNewline = try h.toCodePoints(arena.allocator(), "=== \tx\n");
    const nlRes = (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        h.makeCursor(withNewline, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), nlRes.openingIndicator.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), nlRes.openingIndicator.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), nlRes.openingIndicator.openingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 3), nlRes.openingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 1), nlRes.openingIndicator.alarms0021.items.len);
    try std.testing.expectEqual(@as(usize, 1), nlRes.openingIndicator.alarms0022.items.len);
    try std.testing.expectEqual(@as(usize, 1), nlRes.openingIndicator.alarms0023.items.len);
    try h.expectCursor(nlRes.cursor, 6, 0, 6, '\n');

    const atEof = try h.toCodePoints(arena.allocator(), "=== \tx");
    const eofRes = (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        h.makeCursor(atEof, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(usize, 1), eofRes.openingIndicator.alarms0021.items.len);
    try std.testing.expectEqual(@as(usize, 1), eofRes.openingIndicator.alarms0022.items.len);
    try std.testing.expectEqual(@as(usize, 1), eofRes.openingIndicator.alarms0023.items.len);
    try h.expectCursor(eofRes.cursor, 6, 0, 6, null);
}

test "closing indicator: recognizes exact === and stops before line ending" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\r\n");
    const res = (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        h.makeCursor(buffer, 0, 0, 0),
    )).?;

    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.closingIndicator.closingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.closingIndicator.closingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.closingIndicator.closingIndicatorThird);
    try h.expectOptionalPosition(0, 0, res.closingIndicator.closingIndicatorFirstPosition);
    try h.expectOptionalPosition(0, 1, res.closingIndicator.closingIndicatorSecondPosition);
    try h.expectOptionalPosition(0, 2, res.closingIndicator.closingIndicatorThirdPosition);
    try std.testing.expectEqual(@as(usize, 0), res.closingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 0), res.closingIndicator.alarms0028.items.len);
    try h.expectCursor(res.cursor, 3, 0, 3, '\r');
}

test "closing indicator: preserves partial and interrupted sequences losslessly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const nonMatch = try h.toCodePoints(arena.allocator(), "key: value");
    try std.testing.expect(
        (try zkcfg.closingIndicator.recognizeClosingIndicator(
            arena.allocator(),
            h.makeCursor(nonMatch, 0, 0, 0),
        )) == null,
    );

    const interrupted = try h.toCodePoints(arena.allocator(), "= =\tx");
    const res = (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        h.makeCursor(interrupted, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.closingIndicator.closingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.closingIndicator.closingIndicatorSecond);
    try std.testing.expect(res.closingIndicator.closingIndicatorThird == null);
    try h.expectOptionalPosition(0, 0, res.closingIndicator.closingIndicatorFirstPosition);
    try h.expectOptionalPosition(0, 2, res.closingIndicator.closingIndicatorSecondPosition);
    try std.testing.expectEqual(@as(usize, 3), res.closingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 1), res.closingIndicator.alarms0018.items.len);
    try std.testing.expectEqual(@as(usize, 1), res.closingIndicator.alarms0019.items.len);
    try std.testing.expectEqual(@as(usize, 1), res.closingIndicator.alarms0020.items.len);
    try std.testing.expectEqual(@as(usize, 1), res.closingIndicator.alarms0028.items.len);
    try h.expectPosition(0, 0, res.closingIndicator.alarms0028.items[0].alarmPosition);
    try h.expectCursor(res.cursor, 5, 0, 5, null);

    const single = try h.toCodePoints(arena.allocator(), "=foo\n");
    const singleRes = (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        h.makeCursor(single, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '='),
        singleRes.closingIndicator.closingIndicatorFirst,
    );
    try std.testing.expect(singleRes.closingIndicator.closingIndicatorSecond == null);
    try std.testing.expect(singleRes.closingIndicator.closingIndicatorThird == null);
    try std.testing.expectEqual(@as(usize, 3), singleRes.closingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 1), singleRes.closingIndicator.alarms0028.items.len);
    try h.expectPosition(0, 0, singleRes.closingIndicator.alarms0028.items[0].alarmPosition);
    try h.expectCursor(singleRes.cursor, 4, 0, 4, '\n');

    const pair = try h.toCodePoints(arena.allocator(), "==");
    const pairRes = (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        h.makeCursor(pair, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), pairRes.closingIndicator.closingIndicatorFirst);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '='),
        pairRes.closingIndicator.closingIndicatorSecond,
    );
    try std.testing.expect(pairRes.closingIndicator.closingIndicatorThird == null);
    try std.testing.expectEqual(@as(usize, 0), pairRes.closingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 1), pairRes.closingIndicator.alarms0028.items.len);
    try h.expectPosition(0, 0, pairRes.closingIndicator.alarms0028.items[0].alarmPosition);
    try h.expectCursor(pairRes.cursor, 2, 0, 2, null);
}

test "closing indicator: records space, tab, and content alarms after ===" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "=== \tx\n");
    const res = (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        h.makeCursor(buffer, 0, 0, 0),
    )).?;

    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.closingIndicator.closingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.closingIndicator.closingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), res.closingIndicator.closingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 3), res.closingIndicator.unexpectedContent.items.len);
    try std.testing.expectEqual(@as(usize, 1), res.closingIndicator.alarms0018.items.len);
    try std.testing.expectEqual(@as(usize, 1), res.closingIndicator.alarms0019.items.len);
    try std.testing.expectEqual(@as(usize, 1), res.closingIndicator.alarms0020.items.len);
    try std.testing.expectEqual(@as(usize, 0), res.closingIndicator.alarms0028.items.len);
    try h.expectCursor(res.cursor, 6, 0, 6, '\n');
}

test "key-value pair: preserves raw uninterpreted Unicode key and value" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "a:b: caf\xC3\xA9 \xF0\x9F\x98\x80\n");
    const res = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(buffer, 1, 0, 0),
    )).?;

    try h.expectCodePoints("a:b", res.keyValuePair.key.items);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, ':'), res.keyValuePair.colon);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, ' '), res.keyValuePair.space);
    try h.expectCodePoints("caf\xC3\xA9 \xF0\x9F\x98\x80", res.keyValuePair.value.items);
    try h.expectLocation(1, 0, 1, 10, res.keyValuePair.keyValuePairLocation);
    try std.testing.expectEqual(@as(usize, 0), res.keyValuePair.alarms0025.items.len);
    try std.testing.expectEqual(@as(usize, 0), res.keyValuePair.alarms0026.items.len);
    try std.testing.expectEqual(@as(usize, 0), res.keyValuePair.alarms0029.items.len);
    try h.expectCursor(res.cursor, 11, 1, 11, '\n');

    const rawValues = try h.toCodePoints(arena.allocator(), "raw:  \"#ff00\" = true: 42 \t\n");
    const rawRes = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(rawValues, 0, 0, 0),
    )).?;
    try h.expectCodePoints("raw", rawRes.keyValuePair.key.items);
    try h.expectCodePoints(" \"#ff00\" = true: 42 \t", rawRes.keyValuePair.value.items);
    try std.testing.expectEqual(@as(usize, 0), rawRes.keyValuePair.alarms0025.items.len);
}

test "key-value pair: allows leading colon in key without Alarm0026" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), ":x: y\n");
    const res = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(buffer, 1, 0, 0),
    )).?;

    try h.expectCodePoints(":x", res.keyValuePair.key.items);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, ':'), res.keyValuePair.colon);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, ' '), res.keyValuePair.space);
    try h.expectCodePoints("y", res.keyValuePair.value.items);
    try std.testing.expectEqual(@as(usize, 0), res.keyValuePair.alarms0025.items.len);
    try std.testing.expectEqual(@as(usize, 0), res.keyValuePair.alarms0026.items.len);
    try std.testing.expectEqual(@as(usize, 0), res.keyValuePair.alarms0029.items.len);
    try h.expectCursor(res.cursor, 5, 1, 5, '\n');
}

test "key-value pair: returns null on line endings, EOF, and leading '='" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{ "", "\n", "\r", "=", "===", "=key: value" };
    for (cases) |raw| {
        const buffer = try h.toCodePoints(arena.allocator(), raw);
        try std.testing.expect(
            (try zkcfg.keyValuePair.recognizeKeyValuePair(
                arena.allocator(),
                h.makeCursor(buffer, 0, 0, 0),
            )) == null,
        );
    }

    const midEq = try h.toCodePoints(arena.allocator(), "a=b: c\n");
    const midEqRes = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(midEq, 0, 0, 0),
    )).?;
    try h.expectCodePoints("a=b", midEqRes.keyValuePair.key.items);
    try h.expectCodePoints("c", midEqRes.keyValuePair.value.items);
}

test "key-value pair: flags missing separator (0025), empty key (0026), and empty value (0029)" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const missingCases = [_][]const u8{ "plain", "a:b", "a:", "a:\tb" };
    for (missingCases) |raw| {
        const buffer = try h.toCodePoints(arena.allocator(), raw);
        const res = (try zkcfg.keyValuePair.recognizeKeyValuePair(
            arena.allocator(),
            h.makeCursor(buffer, 0, 0, 0),
        )).?;
        try h.expectCodePoints(raw, res.keyValuePair.key.items);
        try std.testing.expectEqual(@as(usize, 1), res.keyValuePair.alarms0025.items.len);
    }

    const emptyKey = try h.toCodePoints(arena.allocator(), ": value");
    const emptyKeyRes = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(emptyKey, 0, 0, 0),
    )).?;
    try std.testing.expectEqual(@as(usize, 0), emptyKeyRes.keyValuePair.key.items.len);
    try std.testing.expectEqual(@as(usize, 1), emptyKeyRes.keyValuePair.alarms0026.items.len);
    try h.expectCodePoints("value", emptyKeyRes.keyValuePair.value.items);

    const emptyValue = try h.toCodePoints(arena.allocator(), "key: ");
    const emptyValueRes = (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        h.makeCursor(emptyValue, 0, 0, 0),
    )).?;
    try h.expectCodePoints("key", emptyValueRes.keyValuePair.key.items);
    try std.testing.expectEqual(@as(usize, 0), emptyValueRes.keyValuePair.value.items.len);
    try std.testing.expectEqual(@as(usize, 1), emptyValueRes.keyValuePair.alarms0029.items.len);
}

// Note: src/root.zig does not yet export the standalone line-ending recognizer,
// so line-ending preservation is verified here through the document scanner.
test "line endings: LF, lone CR, and CRLF are preserved verbatim with exact positions" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "===\r\na: 1\nb: 2\r===\r\n");
    const record = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);

    try std.testing.expectEqual(@as(usize, 3), record.lineEndings.items.len);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\r'), record.lineEndings.items[0].carriageReturn);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), record.lineEndings.items[0].lineFeed);
    try h.expectOptionalPosition(0, 3, record.lineEndings.items[0].carriageReturnPosition);
    try h.expectOptionalPosition(0, 4, record.lineEndings.items[0].lineFeedPosition);

    try std.testing.expect(record.lineEndings.items[1].carriageReturn == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), record.lineEndings.items[1].lineFeed);
    try h.expectOptionalPosition(1, 4, record.lineEndings.items[1].lineFeedPosition);

    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\r'), record.lineEndings.items[2].carriageReturn);
    try std.testing.expect(record.lineEndings.items[2].lineFeed == null);
    try h.expectOptionalPosition(2, 4, record.lineEndings.items[2].carriageReturnPosition);

    try std.testing.expectEqual(@as(usize, 1), record.postLineEndings.items.len);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        record.postLineEndings.items[0].carriageReturn,
    );
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\n'),
        record.postLineEndings.items[0].lineFeed,
    );
    try h.expectOptionalPosition(3, 3, record.postLineEndings.items[0].carriageReturnPosition);
    try h.expectOptionalPosition(3, 4, record.postLineEndings.items[0].lineFeedPosition);
    try h.expectAlarmIds(record.alarms, &[_]usize{20});

    try h.expectPosition(4, 0, record.bufferEnd);
    try h.expectLosslessReconstruction(arena.allocator(), buffer, record);
}
