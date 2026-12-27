const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

fn expectDefaultFrontmatter(record: zkcfg.frontmatter.Record) !void {
    try std.testing.expectEqual(@as(usize, 0), record.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.slots.items.len);
}

test "parser: mixed line endings advance one line per CRLF, CR, and LF" {
    const testCondition = [23]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\r', '\n',
        'k', ':', ' ', 'v',  '\r',
        's', 'e', 'c', 'o',  'n',
        'd', ':', ' ', '2',  '\n',
        '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), testHelpers.countKeyValuePairs(frontmatter));
    const firstPair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), firstPair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), firstPair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), firstPair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 3), firstPair.keyValuePairLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), firstPair.key.items.len);
    for (firstPair.key.items) |codePoint| {
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'k'), codePoint);
    }
    try std.testing.expectEqual(@as(usize, 1), firstPair.value.items.len);
    for (firstPair.value.items) |codePoint| {
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'v'), codePoint);
    }
    const secondPair = testHelpers.getKeyValuePair(frontmatter, 1) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 2), secondPair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), secondPair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), secondPair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 8), secondPair.keyValuePairLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 6), secondPair.key.items.len);
    try std.testing.expectEqual(@as(usize, 1), secondPair.value.items.len);
    for (secondPair.value.items) |codePoint| {
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '2'), codePoint);
    }
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 3), closing.closingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorThirdPosition.columnNumber);
    arena.deinit();
}

test "parser: line-ending-only buffers produce default frontmatter records" {
    const lineFeedBuffer = [1]zkcfg.parserTypes.CodePoint{'\n'};
    const carriageReturnBuffer = [1]zkcfg.parserTypes.CodePoint{'\r'};
    const carriageReturnLineFeedBuffer = [2]zkcfg.parserTypes.CodePoint{ '\r', '\n' };
    const lineFeedCarriageReturnLineFeedBuffer = [3]zkcfg.parserTypes.CodePoint{ '\n', '\r', '\n' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const lineFeedResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &lineFeedBuffer);
    try expectDefaultFrontmatter(lineFeedResult);
    try std.testing.expectEqual(@as(usize, 1), lineFeedResult.lineEndings.items.len);
    try std.testing.expect(lineFeedResult.lineEndings.items[0].carriageReturnPosition == null);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, null),
        lineFeedResult.lineEndings.items[0].carriageReturn,
    );
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), lineFeedResult.lineEndings.items[0].lineFeed);
    try testHelpers.expectOptionalPositionEqual(0, 0, lineFeedResult.lineEndings.items[0].lineFeedPosition);

    const carriageReturnResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &carriageReturnBuffer);
    try expectDefaultFrontmatter(carriageReturnResult);
    try std.testing.expectEqual(@as(usize, 1), carriageReturnResult.lineEndings.items.len);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        carriageReturnResult.lineEndings.items[0].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(0, 0, carriageReturnResult.lineEndings.items[0].carriageReturnPosition);
    try std.testing.expect(carriageReturnResult.lineEndings.items[0].lineFeedPosition == null);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, null),
        carriageReturnResult.lineEndings.items[0].lineFeed,
    );

    const carriageReturnLineFeedResult = try zkcfg.parser.zkSourceScan(
        arena.allocator(),
        &carriageReturnLineFeedBuffer,
    );
    try expectDefaultFrontmatter(carriageReturnLineFeedResult);
    try std.testing.expectEqual(@as(usize, 1), carriageReturnLineFeedResult.lineEndings.items.len);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        carriageReturnLineFeedResult.lineEndings.items[0].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(
        0,
        0,
        carriageReturnLineFeedResult.lineEndings.items[0].carriageReturnPosition,
    );
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\n'),
        carriageReturnLineFeedResult.lineEndings.items[0].lineFeed,
    );
    try testHelpers.expectOptionalPositionEqual(
        0,
        1,
        carriageReturnLineFeedResult.lineEndings.items[0].lineFeedPosition,
    );

    const mixedResult = try zkcfg.parser.zkSourceScan(
        arena.allocator(),
        &lineFeedCarriageReturnLineFeedBuffer,
    );
    try expectDefaultFrontmatter(mixedResult);
    try std.testing.expectEqual(@as(usize, 2), mixedResult.lineEndings.items.len);
    try std.testing.expect(mixedResult.lineEndings.items[0].carriageReturnPosition == null);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, null),
        mixedResult.lineEndings.items[0].carriageReturn,
    );
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), mixedResult.lineEndings.items[0].lineFeed);
    try testHelpers.expectOptionalPositionEqual(0, 0, mixedResult.lineEndings.items[0].lineFeedPosition);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        mixedResult.lineEndings.items[1].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(1, 0, mixedResult.lineEndings.items[1].carriageReturnPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), mixedResult.lineEndings.items[1].lineFeed);
    try testHelpers.expectOptionalPositionEqual(1, 1, mixedResult.lineEndings.items[1].lineFeedPosition);
    arena.deinit();
}

test "parser: a single non-indicator line at the end of the buffer is opening indicator content" {
    const testCondition = [6]zkcfg.parserTypes.CodePoint{ 'b', 'a', 'n', 'n', 'e', 'r' };
    const expectedOpeningContent = [6]zkcfg.parserTypes.CodePoint{ 'b', 'a', 'n', 'n', 'e', 'r' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), opening.openingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 6), opening.openingIndicatorContent.items.len);
    var expectedIndex: usize = 0;
    for (opening.openingIndicatorContent.items) |codePoint| {
        try std.testing.expectEqual(expectedOpeningContent[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 6), opening.openingIndicatorContentPosition.items.len);
    expectedIndex = 0;
    for (opening.openingIndicatorContentPosition.items) |position| {
        try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
        try std.testing.expectEqual(expectedIndex, position.columnNumber);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 6), opening.alarms0023.items.len);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    arena.deinit();
}

test "parser: trailing whitespace at the end of the buffer records only leading whitespace" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ ' ', ' ', ' ' };
    const expectedColumns = [3]usize{ 0, 1, 2 };
    const expectedWhitespace = [3]zkcfg.parserTypes.CodePoint{ ' ', ' ', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 3), frontmatter.leadingWhitespace.items.len);
    var expectedIndex: usize = 0;
    for (frontmatter.leadingWhitespace.items) |leadingWhitespaceRecord| {
        try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.leadingWhitespacePosition.lineNumber);
        try std.testing.expectEqual(
            expectedColumns[expectedIndex],
            leadingWhitespaceRecord.leadingWhitespacePosition.columnNumber,
        );
        try std.testing.expectEqual(expectedWhitespace[expectedIndex], leadingWhitespaceRecord.leadingWhitespace);
        try std.testing.expectEqual(
            expectedColumns[expectedIndex],
            leadingWhitespaceRecord.alarm0001.alarmPosition.columnNumber,
        );
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 0), frontmatter.slots.items.len);
    arena.deinit();
}
