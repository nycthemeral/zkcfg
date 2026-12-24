const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "parser: trailing spaces in a value belong to the value" {
    const testCondition = [13]zkcfg.parserTypes.CodePoint{
        '=', '=',  '=', '\n',
        'k', ':',  ' ', 'v',
        ' ', '\n', '=', '=',
        '=',
    };
    const expectedValue = [2]zkcfg.parserTypes.CodePoint{ 'v', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const keyValuePair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), keyValuePair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), keyValuePair.keyValuePairLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), keyValuePair.value.items.len);
    var expectedIndex: usize = 0;
    for (keyValuePair.value.items) |codePoint| {
        try std.testing.expectEqual(expectedValue[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 3), keyValuePair.valueLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), keyValuePair.valueLocation.end.columnNumber);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorFirstPosition.lineNumber);
    arena.deinit();
}

test "parser: a space before the separator belongs to the key" {
    const testCondition = [13]zkcfg.parserTypes.CodePoint{
        '=', '=',  '=', '\n',
        'k', ' ',  ':', ' ',
        'v', '\n', '=', '=',
        '=',
    };
    const expectedKey = [2]zkcfg.parserTypes.CodePoint{ 'k', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const keyValuePair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 2), keyValuePair.key.items.len);
    var expectedIndex: usize = 0;
    for (keyValuePair.key.items) |codePoint| {
        try std.testing.expectEqual(expectedKey[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 0), keyValuePair.keyLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyLocation.end.columnNumber);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), keyValuePair.separator);
    try std.testing.expectEqual(@as(usize, 2), keyValuePair.separatorPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 3), keyValuePair.spacePosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.value.items.len);
    for (keyValuePair.value.items) |codePoint| {
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'v'), codePoint);
    }
    try std.testing.expectEqual(@as(usize, 4), keyValuePair.valueLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), keyValuePair.valueLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), keyValuePair.keyValuePairLocation.end.columnNumber);
    arena.deinit();
}

test "parser: non-ASCII code points are preserved and positions count code points" {
    const testCondition = [19]zkcfg.parserTypes.CodePoint{
        '=',    '=',    '=',     '\n',
        0x03BB, 0x6F22, 0x1F600, ':',
        ' ',    'v',    'a',     'l',
        'u',    'e',    0x1F600, '\n',
        '=',    '=',    '=',
    };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 0x03BB, 0x6F22, 0x1F600 };
    const expectedValue = [6]zkcfg.parserTypes.CodePoint{ 'v', 'a', 'l', 'u', 'e', 0x1F600 };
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
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), keyValuePair.keyLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), keyValuePair.keyLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 3), keyValuePair.separatorPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), keyValuePair.spacePosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 6), keyValuePair.value.items.len);
    expectedIndex = 0;
    for (keyValuePair.value.items) |codePoint| {
        try std.testing.expectEqual(expectedValue[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 5), keyValuePair.valueLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 10), keyValuePair.valueLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 10), keyValuePair.keyValuePairLocation.end.columnNumber);
    arena.deinit();
}

test "parser: the maximum Unicode code point is preserved in key and value" {
    const testCondition = [13]zkcfg.parserTypes.CodePoint{
        '=',      '=',     '=', '\n',
        0x10FFFF, 0x1F600, ':', ' ',
        0x10FFFF, '\n',    '=', '=',
        '=',
    };
    const expectedKey = [2]zkcfg.parserTypes.CodePoint{ 0x10FFFF, 0x1F600 };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const keyValuePair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 2), keyValuePair.key.items.len);
    var expectedIndex: usize = 0;
    for (keyValuePair.key.items) |codePoint| {
        try std.testing.expectEqual(expectedKey[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 0), keyValuePair.keyLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), keyValuePair.separatorPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 3), keyValuePair.spacePosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.value.items.len);
    for (keyValuePair.value.items) |codePoint| {
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0x10FFFF), codePoint);
    }
    try std.testing.expectEqual(@as(usize, 4), keyValuePair.valueLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), keyValuePair.valueLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), keyValuePair.keyValuePairLocation.end.columnNumber);
    arena.deinit();
}

test "parser: a line beginning with a single equals sign is recorded as a key-value pair" {
    const testCondition = [19]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n',
        '=', 'k', 'e', 'y',
        ':', ' ', 'v', 'a',
        'l', 'u', 'e', '\n',
        '=', '=', '=',
    };
    const expectedKey = [4]zkcfg.parserTypes.CodePoint{ '=', 'k', 'e', 'y' };
    const expectedValue = [5]zkcfg.parserTypes.CodePoint{ 'v', 'a', 'l', 'u', 'e' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const keyValuePair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedKey, keyValuePair.key.items);
    try testHelpers.expectLocationEqual(1, 0, 1, 3, keyValuePair.keyLocation);
    try testHelpers.expectPositionEqual(1, 4, keyValuePair.separatorPosition);
    try testHelpers.expectPositionEqual(1, 5, keyValuePair.spacePosition);
    try testHelpers.expectCodePointsEqual(&expectedValue, keyValuePair.value.items);
    try testHelpers.expectLocationEqual(1, 6, 1, 10, keyValuePair.valueLocation);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(2, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(2, 1, closing.closingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(2, 2, closing.closingIndicatorThirdPosition);
    arena.deinit();
}
