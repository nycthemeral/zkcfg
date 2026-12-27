const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "alarm 0013: equals signs on a line after closing indicator emit ALARM-0013 and ALARM-0020" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const firstResult = (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) orelse return error.TestUnexpectedResult;
    try testHelpers.expectTestCursor(firstResult.cursor, 3, 0, 3, '\n');
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        firstResult.closingIndicator,
        testHelpers.makeTestCursor(&testCondition, 1, 0, 4),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.alarms0013.items.len);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.alarms0013.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(1, 1, result.closingIndicator.alarms0013.items[1].alarmPosition);
        try testHelpers.expectPositionEqual(1, 2, result.closingIndicator.alarms0013.items[2].alarmPosition);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.alarms0020.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "alarm 0013: extra equals signs on the same line as closing indicator do not emit ALARM-0013" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0013.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0020.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "alarm 0013: parser emits ALARM-0013 for a second frontmatter block after closing fence" {
    const testCondition = [25]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=', '\n',
        'k',  ':',  ' ', 'v',
        '\n', '=',  '=', '=',
        '\n', '=',  '=', '=',
        '\n', 'a',  ':', ' ',
        'b',  '\n', '=', '=',
        '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 6), closing.alarms0013.items.len);
    try testHelpers.expectPositionEqual(3, 0, closing.alarms0013.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(3, 1, closing.alarms0013.items[1].alarmPosition);
    try testHelpers.expectPositionEqual(3, 2, closing.alarms0013.items[2].alarmPosition);
    try testHelpers.expectPositionEqual(5, 0, closing.alarms0013.items[3].alarmPosition);
    try testHelpers.expectPositionEqual(5, 1, closing.alarms0013.items[4].alarmPosition);
    try testHelpers.expectPositionEqual(5, 2, closing.alarms0013.items[5].alarmPosition);
    arena.deinit();
}

test "alarms 0013, 0018, 0019, 0020: non-equals body text after closing fence emits no ALARM-0013" {
    const testCondition = [19]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=',  '\n',
        'k',  ':', ' ',  'v',
        '\n', '=', '=',  '=',
        '\n', ' ', '\t', 'b',
        'o',  'd', 'y',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.leadingWhitespace.items.len);
    try testHelpers.expectPositionEqual(3, 0, frontmatter.leadingWhitespace.items[0].alarm0001.alarmPosition);
    try testHelpers.expectPositionEqual(3, 1, frontmatter.leadingWhitespace.items[1].alarm0001.alarmPosition);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 0), closing.alarms0013.items.len);
    try std.testing.expectEqual(@as(usize, 0), closing.alarms0018.items.len);
    try std.testing.expectEqual(@as(usize, 0), closing.alarms0019.items.len);
    try std.testing.expectEqual(@as(usize, 4), closing.alarms0020.items.len);
    try testHelpers.expectPositionEqual(3, 2, closing.alarms0020.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(3, 5, closing.alarms0020.items[3].alarmPosition);
    arena.deinit();
}

test "alarm 0013: single equals sign inside post-closing body text emits ALARM-0013 and ALARM-0020" {
    const testCondition = [16]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        'k',  ':', ' ', 'v',
        '\n', '=', '=', '=',
        '\n', 'a', '=', 'b',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), closing.alarms0013.items.len);
    try testHelpers.expectPositionEqual(3, 1, closing.alarms0013.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 3), closing.alarms0020.items.len);
    try testHelpers.expectPositionEqual(3, 0, closing.alarms0020.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(3, 1, closing.alarms0020.items[1].alarmPosition);
    try testHelpers.expectPositionEqual(3, 2, closing.alarms0020.items[2].alarmPosition);
    arena.deinit();
}

test "alarm 0013: CRLF and CR line endings before a subsequent fence emit ALARM-0013" {
    const crlfDocument = [17]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=', '\n',
        'k',  ':',  ' ', 'v',
        '\n', '=',  '=', '=',
        '\r', '\n', '=', '=',
        '=',
    };
    const crDocument = [16]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        'k',  ':', ' ', 'v',
        '\n', '=', '=', '=',
        '\r', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const crlfFrontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &crlfDocument);
    const crlfClosing = testHelpers.findClosingIndicator(crlfFrontmatter) orelse
        return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 3), crlfClosing.alarms0013.items.len);
    try testHelpers.expectPositionEqual(3, 0, crlfClosing.alarms0013.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(3, 2, crlfClosing.alarms0013.items[2].alarmPosition);

    const crFrontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &crDocument);
    const crClosing = testHelpers.findClosingIndicator(crFrontmatter) orelse
        return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 3), crClosing.alarms0013.items.len);
    try testHelpers.expectPositionEqual(3, 0, crClosing.alarms0013.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(3, 2, crClosing.alarms0013.items[2].alarmPosition);
    arena.deinit();
}

test "alarms 0018, 0019, 0020: parser records trailing closing fence alarms at exact positions" {
    const testCondition = [15]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=', '\n',
        'k',  ':',  ' ', 'v',
        '\n', '=',  '=', '=',
        ' ',  '\t', 'x',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), closing.alarms0018.items.len);
    try testHelpers.expectPositionEqual(2, 3, closing.alarms0018.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), closing.alarms0019.items.len);
    try testHelpers.expectPositionEqual(2, 4, closing.alarms0019.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), closing.alarms0020.items.len);
    try testHelpers.expectPositionEqual(2, 5, closing.alarms0020.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), closing.alarms0013.items.len);
    arena.deinit();
}

test "alarms 0021, 0022, 0023: parser records trailing opening fence alarms at exact positions" {
    const testCondition = [15]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', ' ', '\t', 'x', '\n',
        'k', ':', ' ', 'v', '\n', '=', '=',
        '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), opening.alarms0021.items.len);
    try testHelpers.expectPositionEqual(0, 3, opening.alarms0021.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), opening.alarms0022.items.len);
    try testHelpers.expectPositionEqual(0, 4, opening.alarms0022.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), opening.alarms0023.items.len);
    try testHelpers.expectPositionEqual(0, 5, opening.alarms0023.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0026: empty key at a non-zero line emits ALARM-0026 at that line" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ ':', ' ', 'v' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 2, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.alarms0026.items.len);
        try testHelpers.expectPositionEqual(2, 0, result.keyValuePair.alarms0026.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "alarm 0026: colon at a non-zero column does not emit ALARM-0026" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ ':', ' ', 'v' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 1, 1, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: leading colon followed by tab remains part of key with unset separator" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ ':', '\t', 'v' };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ ':', '\t', 'v' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), result.keyValuePair.colon);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: multi-character text after bare colon remains part of key" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ 'a', ':', 'b', 'c' };
    const expectedKey = [4]zkcfg.parserTypes.CodePoint{ 'a', ':', 'b', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 2, 3, 0),
    )) |result| {
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.kvpContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: colon followed by tab at end of line or before newline remains part of key" {
    const endOfBuffer = [3]zkcfg.parserTypes.CodePoint{ 'a', ':', '\t' };
    const beforeNewline = [5]zkcfg.parserTypes.CodePoint{ 'a', ':', '\t', '\n', 'x' };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'a', ':', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&endOfBuffer, 2, 3, 0),
    )) |result| {
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&beforeNewline, 0, 0, 0),
    )) |result| {
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try testHelpers.expectTestCursor(result.cursor, 3, 0, 3, '\n');
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "alarms 0025 and 0026: parser records key-value pair alarms across lines" {
    const testCondition = [29]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=',  '\n',
        ':',  ' ',  'v',  '\n',
        ' ',  ':',  ' ',  'v',
        '\n', 'a',  ':',  'b',
        'c',  '\n', 'd',  ':',
        '\t', 'e',  '\n', ':',
        '\t', '\n', '=',  '=',
        '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 5), testHelpers.countKeyValuePairs(frontmatter));

    const emptyKeyPair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), emptyKeyPair.alarms0026.items.len);
    try testHelpers.expectPositionEqual(1, 0, emptyKeyPair.alarms0026.items[0].alarmPosition);

    const indentedColonPair = testHelpers.getKeyValuePair(frontmatter, 1) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 0), indentedColonPair.alarms0026.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.leadingWhitespace.items.len);
    try testHelpers.expectPositionEqual(2, 0, frontmatter.leadingWhitespace.items[0].alarm0001.alarmPosition);

    try std.testing.expectEqual(@as(usize, 3), frontmatter.alarms0025.items.len);
    try testHelpers.expectPositionEqual(3, 0, frontmatter.alarms0025.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(4, 0, frontmatter.alarms0025.items[1].alarmPosition);
    try testHelpers.expectPositionEqual(5, 0, frontmatter.alarms0025.items[2].alarmPosition);
    arena.deinit();
}

test "key value pair record: alarm init helpers store the given position" {
    const position = zkcfg.parserTypes.Position{ .lineNumber = 3, .columnNumber = 6 };
    const alarm0026 = zkcfg.keyValuePairRecord.Record.Alarm0026.init(position);
    const alarm0027 = zkcfg.keyValuePairRecord.Record.Alarm0027.init(position);
    const alarm0028 = zkcfg.keyValuePairRecord.Record.Alarm0028.init(position);
    try testHelpers.expectPositionEqual(3, 6, alarm0026.alarmPosition);
    try testHelpers.expectPositionEqual(3, 6, alarm0027.alarmPosition);
    try testHelpers.expectPositionEqual(3, 6, alarm0028.alarmPosition);
}

test "alarm 0025: leading colon without space emits ALARM-0025" {
    const testCondition = [12]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', ':', 'v', 'a', 'l', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 0), pair.alarms0026.items.len);
    try std.testing.expectEqual(@as(usize, 0), pair.alarms0027.items.len);
    try std.testing.expectEqual(@as(usize, 0), pair.alarms0028.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0025.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0025.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0029.items.len);
    arena.deinit();
}

test "key value pair: colon followed by tab before CRLF remains part of key and stops on carriage return" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ 'a', ':', '\t', '\r', '\n' };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'a', ':', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try testHelpers.expectTestCursor(result.cursor, 3, 0, 3, '\r');
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: double colons without space remain part of key" {
    const emptyKeyDoubleColon = [2]zkcfg.parserTypes.CodePoint{ ':', ':' };
    const keyedDoubleColon = [4]zkcfg.parserTypes.CodePoint{ 'a', ':', ':', 'b' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&emptyKeyDoubleColon, 0, 0, 0),
    )) |result| {
        try testHelpers.expectCodePointsEqual(&emptyKeyDoubleColon, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.kvpContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&keyedDoubleColon, 0, 0, 0),
    )) |result| {
        try testHelpers.expectCodePointsEqual(&keyedDoubleColon, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.kvpContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}
