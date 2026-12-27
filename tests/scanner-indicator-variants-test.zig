const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

const noCodePoints = [0]zkcfg.parserTypes.CodePoint{};

fn expectOpeningVariant(
    buffer: zkcfg.parserTypes.DocumentBuffer,
    expectedFirst: ?zkcfg.parserTypes.CodePoint,
    expectedFirstColumn: usize,
    expectedSecond: ?zkcfg.parserTypes.CodePoint,
    expectedSecondColumn: usize,
    expectedThird: ?zkcfg.parserTypes.CodePoint,
    expectedThirdColumn: usize,
    expectedContent: []const zkcfg.parserTypes.CodePoint,
    expectedContentStartColumn: usize,
) !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(expectedFirst, opening.openingIndicatorFirst);
    try testHelpers.expectPositionEqual(0, expectedFirstColumn, opening.openingIndicatorFirstPosition);
    try std.testing.expectEqual(expectedSecond, opening.openingIndicatorSecond);
    try testHelpers.expectPositionEqual(0, expectedSecondColumn, opening.openingIndicatorSecondPosition);
    try std.testing.expectEqual(expectedThird, opening.openingIndicatorThird);
    try testHelpers.expectPositionEqual(0, expectedThirdColumn, opening.openingIndicatorThirdPosition);
    try testHelpers.expectCodePointsEqual(expectedContent, opening.openingIndicatorContent.items);
    try std.testing.expectEqual(expectedContent.len, opening.openingIndicatorContentPosition.items.len);
    for (opening.openingIndicatorContentPosition.items, 0..) |position, index| {
        try testHelpers.expectPositionEqual(0, expectedContentStartColumn + index, position);
    }
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try testHelpers.expectPositionEqual(1, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(1, 1, closing.closingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(1, 2, closing.closingIndicatorThirdPosition);
    try testHelpers.expectCodePointsEqual(&noCodePoints, closing.closingIndicatorContent.items);
    arena.deinit();
}

fn expectIncompleteOpeningLineBeforeFence(
    buffer: zkcfg.parserTypes.DocumentBuffer,
    expectedContent: []const zkcfg.parserTypes.CodePoint,
) !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try testHelpers.expectPositionEqual(1, 0, opening.openingIndicatorFirstPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try testHelpers.expectPositionEqual(1, 1, opening.openingIndicatorSecondPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try testHelpers.expectPositionEqual(1, 2, opening.openingIndicatorThirdPosition);
    try testHelpers.expectCodePointsEqual(expectedContent, opening.openingIndicatorContent.items);
    try std.testing.expectEqual(expectedContent.len, opening.openingIndicatorContentPosition.items.len);
    for (opening.openingIndicatorContentPosition.items, 0..) |position, index| {
        try testHelpers.expectPositionEqual(0, index, position);
    }
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0011.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0011.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0024.items.len);
    try testHelpers.expectPositionEqual(1, 3, frontmatter.alarms0024.items[0].alarmPosition);
    arena.deinit();
}

test "parser: a single equals sign before a fence is recorded as opening indicator content" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ '=', '\n', '=', '=', '=' };
    const expectedContent = [1]zkcfg.parserTypes.CodePoint{'='};
    try expectIncompleteOpeningLineBeforeFence(&testCondition, &expectedContent);
}

test "parser: two equals signs before a fence are recorded as opening indicator content" {
    const testCondition = [6]zkcfg.parserTypes.CodePoint{ '=', '=', '\n', '=', '=', '=' };
    const expectedContent = [2]zkcfg.parserTypes.CodePoint{ '=', '=' };
    try expectIncompleteOpeningLineBeforeFence(&testCondition, &expectedContent);
}

test "parser: a mismatched second code point before a fence is recorded as opening indicator content" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ '=', 'x', '=', '\n', '=', '=', '=' };
    const expectedContent = [3]zkcfg.parserTypes.CodePoint{ '=', 'x', '=' };
    try expectIncompleteOpeningLineBeforeFence(&testCondition, &expectedContent);
}

test "parser: a mismatched third code point before a fence is recorded as opening indicator content" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ '=', '=', 'x', '\n', '=', '=', '=' };
    const expectedContent = [3]zkcfg.parserTypes.CodePoint{ '=', '=', 'x' };
    try expectIncompleteOpeningLineBeforeFence(&testCondition, &expectedContent);
}

test "parser: content before two equals signs before a fence is recorded as opening indicator content" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ 'x', '=', '=', '\n', '=', '=', '=' };
    const expectedContent = [3]zkcfg.parserTypes.CodePoint{ 'x', '=', '=' };
    try expectIncompleteOpeningLineBeforeFence(&testCondition, &expectedContent);
}

test "parser: opening indicator content after all three equals signs is recorded" {
    const testCondition = [13]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', ' ', 'e', 'x', 't', 'r', 'a', '\n', '=', '=', '=',
    };
    const expectedContent = [6]zkcfg.parserTypes.CodePoint{ ' ', 'e', 'x', 't', 'r', 'a' };
    try expectOpeningVariant(&testCondition, '=', 0, '=', 1, '=', 2, &expectedContent, 3);
}

test "parser: space in opening indicator content is recorded at column three" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{ '=', '=', '=', ' ', '\n', '=', '=', '=' };
    const expectedContent = [1]zkcfg.parserTypes.CodePoint{' '};
    try expectOpeningVariant(&testCondition, '=', 0, '=', 1, '=', 2, &expectedContent, 3);
}

test "parser: tab in opening indicator content is recorded at column three" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\t', '\n', '=', '=', '=' };
    const expectedContent = [1]zkcfg.parserTypes.CodePoint{'\t'};
    try expectOpeningVariant(&testCondition, '=', 0, '=', 1, '=', 2, &expectedContent, 3);
}

test "parser: extra equals sign in opening indicator content is recorded at column three" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '=', '\n', '=', '=', '=' };
    const expectedContent = [1]zkcfg.parserTypes.CodePoint{'='};
    try expectOpeningVariant(&testCondition, '=', 0, '=', 1, '=', 2, &expectedContent, 3);
}

fn expectClosingVariant(
    buffer: zkcfg.parserTypes.DocumentBuffer,
    expectedPairCount: usize,
    closingLine: usize,
    expectedFirst: ?zkcfg.parserTypes.CodePoint,
    expectedFirstColumn: usize,
    expectedSecond: ?zkcfg.parserTypes.CodePoint,
    expectedSecondColumn: usize,
    expectedThird: ?zkcfg.parserTypes.CodePoint,
    expectedThirdColumn: usize,
    expectedContent: []const zkcfg.parserTypes.CodePoint,
    expectedContentStartColumn: usize,
) !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try testHelpers.expectPositionEqual(0, 0, opening.openingIndicatorFirstPosition);
    try std.testing.expectEqual(expectedPairCount, testHelpers.countKeyValuePairs(frontmatter));
    if (expectedPairCount > 0) {
        const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
        try testHelpers.expectPositionEqual(1, 0, pair.keyValuePairLocation.beginning);
    }
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(expectedFirst, closing.closingIndicatorFirst);
    try testHelpers.expectPositionEqual(
        if (expectedFirst == null) 0 else closingLine,
        expectedFirstColumn,
        closing.closingIndicatorFirstPosition,
    );
    try std.testing.expectEqual(expectedSecond, closing.closingIndicatorSecond);
    try testHelpers.expectPositionEqual(
        if (expectedSecond == null) 0 else closingLine,
        expectedSecondColumn,
        closing.closingIndicatorSecondPosition,
    );
    try std.testing.expectEqual(expectedThird, closing.closingIndicatorThird);
    try testHelpers.expectPositionEqual(
        if (expectedThird == null) 0 else closingLine,
        expectedThirdColumn,
        closing.closingIndicatorThirdPosition,
    );
    try testHelpers.expectCodePointsEqual(expectedContent, closing.closingIndicatorContent.items);
    try std.testing.expectEqual(expectedContent.len, closing.closingIndicatorContentPosition.items.len);
    for (closing.closingIndicatorContentPosition.items, 0..) |position, index| {
        try testHelpers.expectPositionEqual(closingLine, expectedContentStartColumn + index, position);
    }
    arena.deinit();
}

test "parser: a trailing single equals sign stays in key-value phase without a closing indicator" {
    const testCondition = [10]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', '=',
    };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'='};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 1) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedKey, pair.key.items);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), pair.colon);
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    arena.deinit();
}

test "parser: a trailing double equals sign stays in key-value phase without a closing indicator" {
    const testCondition = [11]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', '=', '=',
    };
    const expectedKey = [2]zkcfg.parserTypes.CodePoint{ '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 1) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedKey, pair.key.items);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), pair.colon);
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    arena.deinit();
}

test "parser: a trailing mismatched third equals sign stays in key-value phase without a closing indicator" {
    const testCondition = [12]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', '=', '=', 'x',
    };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ '=', '=', 'x' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 1) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedKey, pair.key.items);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), pair.colon);
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    arena.deinit();
}

test "parser: closing indicator content after all three equals signs is recorded" {
    const testCondition = [13]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', '=', '=', '=', ' ', 'e', 'x', 't', 'r', 'a',
    };
    const expectedContent = [6]zkcfg.parserTypes.CodePoint{ ' ', 'e', 'x', 't', 'r', 'a' };
    try expectClosingVariant(&testCondition, 0, 1, '=', 0, '=', 1, '=', 2, &expectedContent, 3);
}

test "parser: space in closing indicator content is recorded at column three" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', '=', '=', '=', ' ',
    };
    const expectedContent = [1]zkcfg.parserTypes.CodePoint{' '};
    try expectClosingVariant(&testCondition, 0, 1, '=', 0, '=', 1, '=', 2, &expectedContent, 3);
}

test "parser: tab in closing indicator content is recorded at column three" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', '=', '=', '=', '\t',
    };
    const expectedContent = [1]zkcfg.parserTypes.CodePoint{'\t'};
    try expectClosingVariant(&testCondition, 0, 1, '=', 0, '=', 1, '=', 2, &expectedContent, 3);
}

test "parser: extra equals sign in closing indicator content is recorded at column three" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', '=', '=', '=', '=',
    };
    const expectedContent = [1]zkcfg.parserTypes.CodePoint{'='};
    try expectClosingVariant(&testCondition, 0, 1, '=', 0, '=', 1, '=', 2, &expectedContent, 3);
}
