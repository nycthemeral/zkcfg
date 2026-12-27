const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

const noCodePoints = [0]zkcfg.parserTypes.CodePoint{};

test "parser: a minimal frontmatter block fence records both indicators without pairs" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try testHelpers.expectPositionEqual(0, 0, opening.openingIndicatorFirstPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try testHelpers.expectPositionEqual(0, 1, opening.openingIndicatorSecondPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try testHelpers.expectPositionEqual(0, 2, opening.openingIndicatorThirdPosition);
    try testHelpers.expectCodePointsEqual(&noCodePoints, opening.openingIndicatorContent.items);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorContentPosition.items.len);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try testHelpers.expectPositionEqual(1, 0, closing.closingIndicatorFirstPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorSecond);
    try testHelpers.expectPositionEqual(1, 1, closing.closingIndicatorSecondPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorThird);
    try testHelpers.expectPositionEqual(1, 2, closing.closingIndicatorThirdPosition);
    try testHelpers.expectCodePointsEqual(&noCodePoints, closing.closingIndicatorContent.items);
    arena.deinit();
}

test "parser: multiple blank lines after the opening indicator precede line-three pair" {
    const testCondition = [14]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=',  '\n',
        '\n', '\n', 'k',  ':',
        ' ',  'v',  '\n', '=',
        '=',  '=',
    };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'k'};
    const expectedValue = [1]zkcfg.parserTypes.CodePoint{'v'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedKey, pair.key.items);
    try testHelpers.expectCodePointsEqual(&expectedValue, pair.value.items);
    try testHelpers.expectLocationEqual(3, 0, 3, 3, pair.keyValuePairLocation);
    try testHelpers.expectPositionEqual(3, 0, pair.keyLocation.beginning);
    try testHelpers.expectPositionEqual(3, 0, pair.keyLocation.end);
    try testHelpers.expectPositionEqual(3, 1, pair.colonPosition);
    try testHelpers.expectPositionEqual(3, 2, pair.spacePosition);
    try testHelpers.expectLocationEqual(3, 3, 3, 3, pair.valueLocation);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(4, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(4, 2, closing.closingIndicatorThirdPosition);
    arena.deinit();
}

test "parser: blank lines between pairs and before closing indicator add no records" {
    const testCondition = [19]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=',  '\n',
        'a',  ':',  ' ',  '1',
        '\n', '\n', 'b',  ':',
        ' ',  '2',  '\n', '\n',
        '=',  '=',  '=',
    };
    const expectedFirstKey = [1]zkcfg.parserTypes.CodePoint{'a'};
    const expectedFirstValue = [1]zkcfg.parserTypes.CodePoint{'1'};
    const expectedSecondKey = [1]zkcfg.parserTypes.CodePoint{'b'};
    const expectedSecondValue = [1]zkcfg.parserTypes.CodePoint{'2'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 2), testHelpers.countKeyValuePairs(frontmatter));
    const firstPair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedFirstKey, firstPair.key.items);
    try testHelpers.expectCodePointsEqual(&expectedFirstValue, firstPair.value.items);
    try testHelpers.expectLocationEqual(1, 0, 1, 3, firstPair.keyValuePairLocation);
    const secondPair = testHelpers.getKeyValuePair(frontmatter, 1) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedSecondKey, secondPair.key.items);
    try testHelpers.expectCodePointsEqual(&expectedSecondValue, secondPair.value.items);
    try testHelpers.expectLocationEqual(3, 0, 3, 3, secondPair.keyValuePairLocation);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(5, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(5, 2, closing.closingIndicatorThirdPosition);
    arena.deinit();
}

test "parser: content on earlier lines before a fence is recorded as opening indicator content" {
    const testCondition = [15]zkcfg.parserTypes.CodePoint{
        'b', 'a', 'n', 'n', 'e',  'r', '\n',
        'k', ':', ' ', 'v', '\n', '=', '=',
        '=',
    };
    const expectedOpeningContent = [10]zkcfg.parserTypes.CodePoint{
        'b', 'a', 'n', 'n', 'e', 'r', 'k', ':', ' ', 'v',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try testHelpers.expectPositionEqual(2, 0, opening.openingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(2, 2, opening.openingIndicatorThirdPosition);
    try testHelpers.expectCodePointsEqual(&expectedOpeningContent, opening.openingIndicatorContent.items);
    try std.testing.expectEqual(@as(usize, 10), opening.openingIndicatorContentPosition.items.len);
    try testHelpers.expectPositionEqual(0, 0, opening.openingIndicatorContentPosition.items[0]);
    try testHelpers.expectPositionEqual(1, 0, opening.openingIndicatorContentPosition.items[6]);
    try testHelpers.expectPositionEqual(1, 3, opening.openingIndicatorContentPosition.items[9]);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    arena.deinit();
}

test "parser: a whitespace-only line containing a tab records every code point" {
    const testCondition = [11]zkcfg.parserTypes.CodePoint{
        '=', '=',  '=', '\n',
        ' ', '\t', ' ', '\n',
        '=', '=',  '=',
    };
    const expectedColumns = [3]usize{ 0, 1, 2 };
    const expectedWhitespace = [3]zkcfg.parserTypes.CodePoint{ ' ', '\t', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 3), frontmatter.leadingWhitespace.items.len);
    for (frontmatter.leadingWhitespace.items, 0..) |record, index| {
        try testHelpers.expectPositionEqual(1, expectedColumns[index], record.leadingWhitespacePosition);
        try std.testing.expectEqual(expectedWhitespace[index], record.leadingWhitespace);
    }
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(2, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(2, 1, closing.closingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(2, 2, closing.closingIndicatorThirdPosition);
    arena.deinit();
}

test "parser: a blank frontmatter line alone produces no pairs or leading whitespace" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(0, 0, opening.openingIndicatorFirstPosition);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(2, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(2, 2, closing.closingIndicatorThirdPosition);
    arena.deinit();
}

fn expectBareOpeningWithTrailingLineEnding(buffer: zkcfg.parserTypes.DocumentBuffer) !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try testHelpers.expectPositionEqual(0, 0, opening.openingIndicatorFirstPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try testHelpers.expectPositionEqual(0, 1, opening.openingIndicatorSecondPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try testHelpers.expectPositionEqual(0, 2, opening.openingIndicatorThirdPosition);
    try testHelpers.expectCodePointsEqual(&noCodePoints, opening.openingIndicatorContent.items);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    arena.deinit();
}

test "parser: trailing line endings at the end of the buffer add no records" {
    const lineFeedBuffer = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n' };
    const carriageReturnBuffer = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\r' };
    const carriageReturnLineFeedBuffer = [5]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\r', '\n' };
    try expectBareOpeningWithTrailingLineEnding(&lineFeedBuffer);
    try expectBareOpeningWithTrailingLineEnding(&carriageReturnBuffer);
    try expectBareOpeningWithTrailingLineEnding(&carriageReturnLineFeedBuffer);
}

fn expectWhitespaceOnlyBuffer(
    buffer: zkcfg.parserTypes.DocumentBuffer,
    expectedWhitespace: []const zkcfg.parserTypes.CodePoint,
) !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);
    try std.testing.expectEqual(expectedWhitespace.len, frontmatter.leadingWhitespace.items.len);
    for (frontmatter.leadingWhitespace.items, 0..) |record, index| {
        try testHelpers.expectPositionEqual(0, index, record.leadingWhitespacePosition);
        try std.testing.expectEqual(expectedWhitespace[index], record.leadingWhitespace);
        try testHelpers.expectPositionEqual(0, index, record.alarm0001.alarmPosition);
    }
    try std.testing.expectEqual(@as(usize, 0), frontmatter.slots.items.len);
    arena.deinit();
}

test "parser: whitespace-only buffers record leading whitespace and no indicators" {
    const spaceBuffer = [1]zkcfg.parserTypes.CodePoint{' '};
    const tabBuffer = [1]zkcfg.parserTypes.CodePoint{'\t'};
    const mixedBuffer = [3]zkcfg.parserTypes.CodePoint{ ' ', '\t', ' ' };
    const expectedSpace = [1]zkcfg.parserTypes.CodePoint{' '};
    const expectedTab = [1]zkcfg.parserTypes.CodePoint{'\t'};
    const expectedMixed = [3]zkcfg.parserTypes.CodePoint{ ' ', '\t', ' ' };
    try expectWhitespaceOnlyBuffer(&spaceBuffer, &expectedSpace);
    try expectWhitespaceOnlyBuffer(&tabBuffer, &expectedTab);
    try expectWhitespaceOnlyBuffer(&mixedBuffer, &expectedMixed);
}
