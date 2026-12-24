const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "parser: a complete frontmatter document records opening indicator, key-value pairs, and closing indicator" {
    const testCondition = [32]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        't',  'i', 't', 'l',
        'e',  ':', ' ', 'H',
        'e',  'l', 'l', 'o',
        '\n', 'a', 'u', 't',
        'h',  'o', 'r', ':',
        ' ',  'A', 'd', 'a',
        '\n', '=', '=', '=',
    };
    const expectedTitleKey = [5]zkcfg.parserTypes.CodePoint{ 't', 'i', 't', 'l', 'e' };
    const expectedTitleValue = [5]zkcfg.parserTypes.CodePoint{ 'H', 'e', 'l', 'l', 'o' };
    const expectedAuthorKey = [6]zkcfg.parserTypes.CodePoint{ 'a', 'u', 't', 'h', 'o', 'r' };
    const expectedAuthorValue = [3]zkcfg.parserTypes.CodePoint{ 'A', 'd', 'a' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(usize, 1), opening.openingIndicatorSecondPosition.columnNumber);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 2), opening.openingIndicatorThirdPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorContent.items.len);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorContentPosition.items.len);
    try std.testing.expectEqual(@as(usize, 0), opening.alarms0021.items.len);
    try std.testing.expectEqual(@as(usize, 0), opening.alarms0022.items.len);
    try std.testing.expectEqual(@as(usize, 0), opening.alarms0023.items.len);
    try std.testing.expectEqual(@as(usize, 2), testHelpers.countKeyValuePairs(frontmatter));
    const titlePair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 5), titlePair.key.items.len);
    var expectedIndex: usize = 0;
    for (titlePair.key.items) |codePoint| {
        try std.testing.expectEqual(expectedTitleKey[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), titlePair.separator);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), titlePair.space);
    try std.testing.expectEqual(@as(usize, 5), titlePair.value.items.len);
    expectedIndex = 0;
    for (titlePair.value.items) |codePoint| {
        try std.testing.expectEqual(expectedTitleValue[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 1), titlePair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), titlePair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), titlePair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 11), titlePair.keyValuePairLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), titlePair.keyLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), titlePair.keyLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), titlePair.keyLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), titlePair.separatorPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), titlePair.separatorPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), titlePair.spacePosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 6), titlePair.spacePosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), titlePair.valueLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 7), titlePair.valueLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 11), titlePair.valueLocation.end.columnNumber);
    const authorPair = testHelpers.getKeyValuePair(frontmatter, 1) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 6), authorPair.key.items.len);
    expectedIndex = 0;
    for (authorPair.key.items) |codePoint| {
        try std.testing.expectEqual(expectedAuthorKey[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 3), authorPair.value.items.len);
    expectedIndex = 0;
    for (authorPair.value.items) |codePoint| {
        try std.testing.expectEqual(expectedAuthorValue[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 2), authorPair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), authorPair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), authorPair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 10), authorPair.keyValuePairLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), authorPair.keyLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), authorPair.keyLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 5), authorPair.keyLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), authorPair.separatorPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 6), authorPair.separatorPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), authorPair.spacePosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 7), authorPair.spacePosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), authorPair.valueLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 8), authorPair.valueLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 10), authorPair.valueLocation.end.columnNumber);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 3), closing.closingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorSecond);
    try std.testing.expectEqual(@as(usize, 1), closing.closingIndicatorSecondPosition.columnNumber);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorThirdPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorContent.items.len);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorContentPosition.items.len);
    try std.testing.expectEqual(@as(usize, 0), closing.alarms0013.items.len);
    try std.testing.expectEqual(@as(usize, 0), closing.alarms0018.items.len);
    try std.testing.expectEqual(@as(usize, 0), closing.alarms0019.items.len);
    try std.testing.expectEqual(@as(usize, 0), closing.alarms0020.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0011.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0012.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0017.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0024.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0025.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0029.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0030.items.len);
    arena.deinit();
}

test "parser: carriage return and line feed endings advance line numbers" {
    const testCondition = [20]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=', '\r', '\n',
        'k',  'e',  'y', ':',  ' ',
        'v',  'a',  'l', 'u',  'e',
        '\r', '\n', '=', '=',  '=',
    };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'k', 'e', 'y' };
    const expectedValue = [5]zkcfg.parserTypes.CodePoint{ 'v', 'a', 'l', 'u', 'e' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorThirdPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 2), opening.openingIndicatorThirdPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const keyValuePair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), keyValuePair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 9), keyValuePair.keyValuePairLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 3), keyValuePair.key.items.len);
    var expectedIndex: usize = 0;
    for (keyValuePair.key.items) |codePoint| {
        try std.testing.expectEqual(expectedKey[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.separatorPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 3), keyValuePair.separatorPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.spacePosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 4), keyValuePair.spacePosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 5), keyValuePair.value.items.len);
    expectedIndex = 0;
    for (keyValuePair.value.items) |codePoint| {
        try std.testing.expectEqual(expectedValue[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorThirdPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorThirdPosition.columnNumber);
    arena.deinit();
}

test "parser: carriage return endings advance line numbers" {
    const testCondition = [18]zkcfg.parserTypes.CodePoint{
        '=', '=', '=',  '\r',
        'k', 'e', 'y',  ':',
        ' ', 'v', 'a',  'l',
        'u', 'e', '\r', '=',
        '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const keyValuePair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), keyValuePair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 9), keyValuePair.keyValuePairLocation.end.columnNumber);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorThirdPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 2), closing.closingIndicatorThirdPosition.columnNumber);
    arena.deinit();
}

test "parser: an empty buffer returns a frontmatter record with default values" {
    const testCondition = [0]zkcfg.parserTypes.CodePoint{};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.slots.items.len);
    arena.deinit();
}

test "parser: an opening indicator at the end of the buffer records no key-value pairs" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), opening.openingIndicatorSecondPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), opening.openingIndicatorThirdPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 0), opening.openingIndicatorContent.items.len);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    arena.deinit();
}

test "parser: a document without a closing indicator keeps the closing indicator at its default values" {
    const testCondition = [15]zkcfg.parserTypes.CodePoint{
        '=', '=', '=',  '\n',
        'k', 'e', 'y',  ':',
        ' ', 'v', 'a',  'l',
        'u', 'e', '\n',
    };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'k', 'e', 'y' };
    const expectedValue = [5]zkcfg.parserTypes.CodePoint{ 'v', 'a', 'l', 'u', 'e' };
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
    try std.testing.expectEqual(@as(usize, 5), keyValuePair.value.items.len);
    expectedIndex = 0;
    for (keyValuePair.value.items) |codePoint| {
        try std.testing.expectEqual(expectedValue[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), keyValuePair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 9), keyValuePair.keyValuePairLocation.end.columnNumber);
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    arena.deinit();
}

test "parser: a key-value pair at the end of the buffer without a line ending is recorded" {
    const testCondition = [14]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n',
        'k', 'e', 'y', ':',
        ' ', 'v', 'a', 'l',
        'u', 'e',
    };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'k', 'e', 'y' };
    const expectedValue = [5]zkcfg.parserTypes.CodePoint{ 'v', 'a', 'l', 'u', 'e' };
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
    try std.testing.expectEqual(@as(usize, 5), keyValuePair.value.items.len);
    expectedIndex = 0;
    for (keyValuePair.value.items) |codePoint| {
        try std.testing.expectEqual(expectedValue[expectedIndex], codePoint);
        expectedIndex += 1;
    }
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), keyValuePair.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), keyValuePair.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 9), keyValuePair.keyValuePairLocation.end.columnNumber);
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    arena.deinit();
}

test "parser: duplicate keys emit one alarm 0030 per repeated key occurrence" {
    const testCondition = [36]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        'i',  'd', ':', ' ',
        '1',  '\n', 'i', 'd',
        ':',  ' ', '2', '\n',
        'i',  'd', ':', ' ',
        '3',  '\n', 'i', 'd',
        ':',  ' ', '4', '\n',
        '=',  '=', '=', '\n',
        ' ',  ' ', ' ', ' ',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), testCondition[0..31]);
    try std.testing.expectEqual(@as(usize, 3), frontmatter.alarms0030.items.len);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.alarms0030.items[0].alarmPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0030.items[0].alarmPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 3), frontmatter.alarms0030.items[1].alarmPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0030.items[1].alarmPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), frontmatter.alarms0030.items[2].alarmPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0030.items[2].alarmPosition.columnNumber);
    arena.deinit();
}

test "parser: prefixes, extensions, case variants, anagrams, and empty keys do not emit alarm 0030" {
    const testCondition = [59]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        't',  'i', 't', 'l',
        'e',  ':', ' ', 'A',
        '\n', 't', 'i', 't',
        ':',  ' ', 'B', '\n',
        't',  'i', 't', 'l',
        'e',  's', ':', ' ',
        'C',  '\n', 'T', 'i',
        't',  'l', 'e', ':',
        ' ',  'D', '\n', 'a',
        'b',  ':', ' ', 'E',
        '\n', 'b', 'a', ':',
        ' ',  'F', '\n', ':',
        ' ',  'G', '\n', ':',
        ' ',  'H', '\n',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0030.items.len);
    arena.deinit();
}
