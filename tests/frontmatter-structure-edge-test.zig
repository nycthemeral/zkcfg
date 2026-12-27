const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "parser: a frontmatter block fence containing only blank lines records no key-value pairs" {
    const testCondition = [9]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', '\n', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), opening.openingIndicatorSecondPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), opening.openingIndicatorThirdPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorContent.items.len);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 3), closing.closingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), closing.closingIndicatorSecondPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorThirdPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorContent.items.len);
    arena.deinit();
}

test "parser: a key-value-shaped document without an opening indicator records opening indicator content" {
    const testCondition = [17]zkcfg.parserTypes.CodePoint{
        'k', ':', ' ', 'v', '\n',
        'o', 't', 'h', 'e', 'r',
        ':', ' ', 't', 'h', 'i',
        'n', 'g',
    };
    const expectedOpeningContent = [16]zkcfg.parserTypes.CodePoint{
        'k', ':', ' ', 'v', 'o', 't', 'h', 'e', 'r', ':', ' ', 't', 'h', 'i', 'n', 'g',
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
    try testHelpers.expectPositionEqual(1, 0, opening.openingIndicatorContentPosition.items[4]);
    try testHelpers.expectPositionEqual(1, 11, opening.openingIndicatorContentPosition.items[15]);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    arena.deinit();
}

test "parser: a blank line before an opening indicator still recognizes the frontmatter block" {
    const testCondition = [13]zkcfg.parserTypes.CodePoint{
        '\n', '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(1, 0, opening.openingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(1, 1, opening.openingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(1, 2, opening.openingIndicatorThirdPosition);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorContent.items.len);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try testHelpers.expectLocationEqual(2, 0, 2, 3, pair.keyValuePairLocation);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(3, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(3, 1, closing.closingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(3, 2, closing.closingIndicatorThirdPosition);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorContent.items.len);
    arena.deinit();
}

test "parser: whitespace-only lines before an opening indicator record leading whitespace and frontmatter" {
    const testCondition = [15]zkcfg.parserTypes.CodePoint{
        ' ', '\t', '\n', '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', '=', '=', '=',
    };
    const expectedLines = [2]usize{ 0, 0 };
    const expectedColumns = [2]usize{ 0, 1 };
    const expectedWhitespace = [2]zkcfg.parserTypes.CodePoint{ ' ', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.leadingWhitespace.items.len);
    var expectedIndex: usize = 0;
    for (frontmatter.leadingWhitespace.items) |leadingWhitespaceRecord| {
        try testHelpers.expectPositionEqual(
            expectedLines[expectedIndex],
            expectedColumns[expectedIndex],
            leadingWhitespaceRecord.leadingWhitespacePosition,
        );
        try std.testing.expectEqual(expectedWhitespace[expectedIndex], leadingWhitespaceRecord.leadingWhitespace);
        expectedIndex += 1;
    }
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(1, 0, opening.openingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(1, 2, opening.openingIndicatorThirdPosition);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try testHelpers.expectLocationEqual(2, 0, 2, 3, pair.keyValuePairLocation);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(3, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(3, 1, closing.closingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(3, 2, closing.closingIndicatorThirdPosition);
    arena.deinit();
}

test "parser: document content before an opening indicator is recorded as opening indicator content" {
    const testCondition = [20]zkcfg.parserTypes.CodePoint{
        'p', 'r',  'e', 'f', 'a',  'c',
        'e', '\n', '=', '=', '=',  '\n',
        'k', ':',  ' ', 'v', '\n', '=',
        '=', '=',
    };
    const expectedOpeningContent = [7]zkcfg.parserTypes.CodePoint{ 'p', 'r', 'e', 'f', 'a', 'c', 'e' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try testHelpers.expectPositionEqual(1, 0, opening.openingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(1, 2, opening.openingIndicatorThirdPosition);
    try testHelpers.expectCodePointsEqual(&expectedOpeningContent, opening.openingIndicatorContent.items);
    try std.testing.expectEqual(@as(usize, 7), opening.openingIndicatorContentPosition.items.len);
    for (opening.openingIndicatorContentPosition.items, 0..) |position, index| {
        try testHelpers.expectPositionEqual(0, index, position);
    }
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try testHelpers.expectLocationEqual(2, 0, 2, 3, pair.keyValuePairLocation);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try testHelpers.expectPositionEqual(3, 0, closing.closingIndicatorFirstPosition);
    arena.deinit();
}

test "parser: a repeated closing indicator leaves the first closing indicator intact" {
    const testCondition = [22]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=',  '\n',
        'k',  ':', ' ',  '1',
        '\n', '=', '=',  '=',
        ' ',  'e', 'x',  't',
        'r',  'a', '\n', '=',
        '=',  '=',
    };
    const expectedClosingContent = [9]zkcfg.parserTypes.CodePoint{
        ' ', 'e', 'x', 't', 'r', 'a', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const keyValuePair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.value.items.len);
    for (keyValuePair.value.items) |codePoint| {
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '1'), codePoint);
    }
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(2, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(2, 1, closing.closingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(2, 2, closing.closingIndicatorThirdPosition);
    try testHelpers.expectCodePointsEqual(&expectedClosingContent, closing.closingIndicatorContent.items);
    try std.testing.expectEqual(@as(usize, 9), closing.closingIndicatorContentPosition.items.len);
    try testHelpers.expectPositionEqual(2, 3, closing.closingIndicatorContentPosition.items[0]);
    try testHelpers.expectPositionEqual(2, 8, closing.closingIndicatorContentPosition.items[5]);
    try testHelpers.expectPositionEqual(3, 0, closing.closingIndicatorContentPosition.items[6]);
    try testHelpers.expectPositionEqual(3, 2, closing.closingIndicatorContentPosition.items[8]);
    arena.deinit();
}

test "parser: equals signs inside preface lines are recorded losslessly before the opening fence" {
    const testCondition = [21]zkcfg.parserTypes.CodePoint{
        'a',  '=',  'b', '\n',
        'c',  '=',  '=', 'd',
        '\n', '=',  '=', '=',
        '\n', 'k',  ':', ' ',
        'v',  '\n', '=', '=',
        '=',
    };
    const expectedOpeningContent = [7]zkcfg.parserTypes.CodePoint{
        'a', '=', 'b', 'c', '=', '=', 'd',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try testHelpers.expectPositionEqual(2, 0, opening.openingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(2, 1, opening.openingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(2, 2, opening.openingIndicatorThirdPosition);
    try testHelpers.expectCodePointsEqual(&expectedOpeningContent, opening.openingIndicatorContent.items);
    try std.testing.expectEqual(@as(usize, 7), opening.openingIndicatorContentPosition.items.len);
    try testHelpers.expectPositionEqual(0, 0, opening.openingIndicatorContentPosition.items[0]);
    try testHelpers.expectPositionEqual(0, 1, opening.openingIndicatorContentPosition.items[1]);
    try testHelpers.expectPositionEqual(0, 2, opening.openingIndicatorContentPosition.items[2]);
    try testHelpers.expectPositionEqual(1, 0, opening.openingIndicatorContentPosition.items[3]);
    try testHelpers.expectPositionEqual(1, 1, opening.openingIndicatorContentPosition.items[4]);
    try testHelpers.expectPositionEqual(1, 2, opening.openingIndicatorContentPosition.items[5]);
    try testHelpers.expectPositionEqual(1, 3, opening.openingIndicatorContentPosition.items[6]);
    try std.testing.expectEqual(@as(usize, 7), opening.alarms0023.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0011.items.len);
    try testHelpers.expectPositionEqual(2, 0, frontmatter.alarms0011.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0012.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0024.items.len);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try testHelpers.expectLocationEqual(3, 0, 3, 3, pair.keyValuePairLocation);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(4, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(4, 1, closing.closingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(4, 2, closing.closingIndicatorThirdPosition);
    arena.deinit();
}

test "parser: a frontmatter-less document with equals signs records all content losslessly" {
    const testCondition = [28]zkcfg.parserTypes.CodePoint{
        't', 'i',  't',  'l', 'e', ' ', '=', ' ', 'n', 'o', 't', 'e', '\n',
        '=', '=',  '\n', 'b', 'o', 'd', 'y', ' ', '=', ' ', 't', 'e', 'x',
        't', '\n',
    };
    const expectedOpeningContent = [25]zkcfg.parserTypes.CodePoint{
        't', 'i', 't', 'l', 'e', ' ', '=', ' ', 'n', 'o', 't', 'e',
        '=', '=', 'b', 'o', 'd', 'y', ' ', '=', ' ', 't', 'e', 'x',
        't',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), opening.openingIndicatorThird);
    try testHelpers.expectCodePointsEqual(&expectedOpeningContent, opening.openingIndicatorContent.items);
    try std.testing.expectEqual(@as(usize, 25), opening.openingIndicatorContentPosition.items.len);
    try testHelpers.expectPositionEqual(0, 0, opening.openingIndicatorContentPosition.items[0]);
    try testHelpers.expectPositionEqual(0, 6, opening.openingIndicatorContentPosition.items[6]);
    try testHelpers.expectPositionEqual(1, 0, opening.openingIndicatorContentPosition.items[12]);
    try testHelpers.expectPositionEqual(1, 1, opening.openingIndicatorContentPosition.items[13]);
    try testHelpers.expectPositionEqual(2, 0, opening.openingIndicatorContentPosition.items[14]);
    try testHelpers.expectPositionEqual(2, 5, opening.openingIndicatorContentPosition.items[19]);
    try testHelpers.expectPositionEqual(2, 10, opening.openingIndicatorContentPosition.items[24]);
    try std.testing.expectEqual(@as(usize, 4), opening.alarms0021.items.len);
    try std.testing.expectEqual(@as(usize, 0), opening.alarms0022.items.len);
    try std.testing.expectEqual(@as(usize, 21), opening.alarms0023.items.len);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0011.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0012.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0017.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0024.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0025.items.len);
    try testHelpers.expectPositionEqual(3, 0, frontmatter.bufferEnd);
    arena.deinit();
}
