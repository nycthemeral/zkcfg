const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "parser: a document without any opening indicator records all content as opening indicator content" {
    const testCondition = [18]zkcfg.parserTypes.CodePoint{
        'b', 'a', 'n', 'n',  'e', 'r', '\n',
        'k', 'e', 'y', ':',  ' ', 'v', 'a',
        'l', 'u', 'e', '\n',
    };
    const expectedOpeningContent = [16]zkcfg.parserTypes.CodePoint{
        'b', 'a', 'n', 'n', 'e', 'r', 'k', 'e', 'y', ':', ' ', 'v', 'a', 'l', 'u', 'e',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), opening.openingIndicatorThird);
    try testHelpers.expectCodePointsEqual(&expectedOpeningContent, opening.openingIndicatorContent.items);
    try std.testing.expectEqual(@as(usize, 16), opening.openingIndicatorContentPosition.items.len);
    try testHelpers.expectPositionEqual(0, 0, opening.openingIndicatorContentPosition.items[0]);
    try testHelpers.expectPositionEqual(0, 5, opening.openingIndicatorContentPosition.items[5]);
    try testHelpers.expectPositionEqual(1, 0, opening.openingIndicatorContentPosition.items[6]);
    try testHelpers.expectPositionEqual(1, 9, opening.openingIndicatorContentPosition.items[15]);
    try std.testing.expectEqual(@as(usize, 1), opening.alarms0021.items.len);
    try std.testing.expectEqual(@as(usize, 0), opening.alarms0022.items.len);
    try std.testing.expectEqual(@as(usize, 15), opening.alarms0023.items.len);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    arena.deinit();
}

test "parser: leading whitespace is recorded at document start and on later lines" {
    const testCondition = [21]zkcfg.parserTypes.CodePoint{
        ' ', ' ', '=', '=', '=',  '\n',
        'k', 'e', 'y', ':', ' ',  'v',
        'a', 'l', 'u', 'e', '\n', '\t',
        '=', '=', '=',
    };
    const expectedLines = [3]usize{ 0, 0, 2 };
    const expectedColumns = [3]usize{ 0, 1, 0 };
    const expectedWhitespace = [3]zkcfg.parserTypes.CodePoint{ ' ', ' ', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 3), frontmatter.leadingWhitespace.items.len);
    var expectedIndex: usize = 0;
    for (frontmatter.leadingWhitespace.items) |leadingWhitespaceRecord| {
        try std.testing.expectEqual(
            expectedLines[expectedIndex],
            leadingWhitespaceRecord.leadingWhitespacePosition.lineNumber,
        );
        try std.testing.expectEqual(
            expectedColumns[expectedIndex],
            leadingWhitespaceRecord.leadingWhitespacePosition.columnNumber,
        );
        try std.testing.expectEqual(expectedWhitespace[expectedIndex], leadingWhitespaceRecord.leadingWhitespace);
        try std.testing.expectEqual(
            expectedLines[expectedIndex],
            leadingWhitespaceRecord.alarm0001.alarmPosition.lineNumber,
        );
        try std.testing.expectEqual(
            expectedColumns[expectedIndex],
            leadingWhitespaceRecord.alarm0001.alarmPosition.columnNumber,
        );
        expectedIndex += 1;
    }
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 2), opening.openingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorSecondPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 3), opening.openingIndicatorSecondPosition.columnNumber);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorThirdPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 4), opening.openingIndicatorThirdPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const keyValuePair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), keyValuePair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 9), keyValuePair.keyValuePairLocation.end.columnNumber);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 1), closing.closingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorSecond);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorSecondPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorSecondPosition.columnNumber);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorThirdPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 3), closing.closingIndicatorThirdPosition.columnNumber);
    arena.deinit();
}

test "parser: blank lines and whitespace-only lines are skipped between key-value pairs" {
    const testCondition = [29]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=', '\n',
        '\n', 'k',  'e', 'y',
        ':',  ' ',  'a', '\n',
        ' ',  ' ',  ' ', '\n',
        '\t', 'o',  't', 'h',
        'e',  'r',  ':', ' ',
        'b',  '\n', '=', '=',
        '=',
    };
    const expectedLines = [4]usize{ 3, 3, 3, 4 };
    const expectedColumns = [4]usize{ 0, 1, 2, 0 };
    const expectedWhitespace = [4]zkcfg.parserTypes.CodePoint{ ' ', ' ', ' ', '\t' };
    const expectedOtherKey = [5]zkcfg.parserTypes.CodePoint{ 'o', 't', 'h', 'e', 'r' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 4), frontmatter.leadingWhitespace.items.len);
    var expectedIndex: usize = 0;
    for (frontmatter.leadingWhitespace.items) |leadingWhitespaceRecord| {
        try std.testing.expectEqual(
            expectedLines[expectedIndex],
            leadingWhitespaceRecord.leadingWhitespacePosition.lineNumber,
        );
        try std.testing.expectEqual(
            expectedColumns[expectedIndex],
            leadingWhitespaceRecord.leadingWhitespacePosition.columnNumber,
        );
        try std.testing.expectEqual(expectedWhitespace[expectedIndex], leadingWhitespaceRecord.leadingWhitespace);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 2), testHelpers.countKeyValuePairs(frontmatter));
    const firstPair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 2), firstPair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), firstPair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), firstPair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), firstPair.keyValuePairLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), firstPair.value.items.len);
    for (firstPair.value.items) |codePoint| {
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'a'), codePoint);
    }
    const secondPair = testHelpers.getKeyValuePair(frontmatter, 1) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 4), secondPair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 1), secondPair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), secondPair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 8), secondPair.keyValuePairLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 5), secondPair.key.items.len);
    expectedIndex = 0;
    for (secondPair.key.items) |codePoint| {
        try std.testing.expectEqual(expectedOtherKey[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 4), secondPair.keyLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 1), secondPair.keyLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 5), secondPair.keyLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), secondPair.colonPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 6), secondPair.colonPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), secondPair.spacePosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 7), secondPair.spacePosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), secondPair.valueLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 8), secondPair.valueLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 8), secondPair.valueLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), secondPair.value.items.len);
    for (secondPair.value.items) |codePoint| {
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'b'), codePoint);
    }
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 5), closing.closingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 5), closing.closingIndicatorThirdPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorThirdPosition.columnNumber);
    arena.deinit();
}

test "parser: an equals sign within a key-value value is not treated as a closing indicator" {
    const testCondition = [16]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        'u',  'r', 'l', ':',
        ' ',  'a', '=', 'b',
        '\n', '=', '=', '=',
    };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'u', 'r', 'l' };
    const expectedValue = [3]zkcfg.parserTypes.CodePoint{ 'a', '=', 'b' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const keyValuePair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 3), keyValuePair.key.items.len);
    var expectedIndex: usize = 0;
    for (keyValuePair.key.items) |codePoint| {
        try std.testing.expectEqual(expectedKey[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 3), keyValuePair.value.items.len);
    expectedIndex = 0;
    for (keyValuePair.value.items) |codePoint| {
        try std.testing.expectEqual(expectedValue[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), keyValuePair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 7), keyValuePair.keyValuePairLocation.end.columnNumber);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorThirdPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorThirdPosition.columnNumber);
    arena.deinit();
}
