const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

fn expectStandardSinglePair(
    buffer: zkcfg.parserTypes.DocumentBuffer,
    expectedKey: []const zkcfg.parserTypes.CodePoint,
    expectedValue: []const zkcfg.parserTypes.CodePoint,
) !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), buffer);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    const separatorColumn = expectedKey.len;
    const spaceColumn = expectedKey.len + 1;
    const valueStartColumn = expectedKey.len + 2;
    const valueEndColumn = expectedKey.len + 1 + expectedValue.len;
    try testHelpers.expectCodePointsEqual(expectedKey, pair.key.items);
    try testHelpers.expectCodePointsEqual(expectedValue, pair.value.items);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, ':'), pair.colon);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, ' '), pair.space);
    try testHelpers.expectLocationEqual(1, 0, 1, expectedKey.len - 1, pair.keyLocation);
    try testHelpers.expectPositionEqual(1, separatorColumn, pair.colonPosition);
    try testHelpers.expectPositionEqual(1, spaceColumn, pair.spacePosition);
    try testHelpers.expectLocationEqual(
        1,
        valueStartColumn,
        1,
        valueEndColumn,
        pair.valueLocation,
    );
    try testHelpers.expectLocationEqual(1, 0, 1, valueEndColumn, pair.keyValuePairLocation);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try testHelpers.expectPositionEqual(2, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(2, 1, closing.closingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(2, 2, closing.closingIndicatorThirdPosition);
    try std.testing.expectEqual(@as(usize, 0), closing.closingIndicatorContent.items.len);
    arena.deinit();
}

test "parser: a single-character key and value have inclusive locations" {
    const testCondition = [12]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'a', ':', ' ', 'b', '\n', '=', '=', '=',
    };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'a'};
    const expectedValue = [1]zkcfg.parserTypes.CodePoint{'b'};
    try expectStandardSinglePair(&testCondition, &expectedKey, &expectedValue);
}

test "parser: a key containing spaces and tabs preserves them through the separator" {
    const testCondition = [28]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        'k',  'e', 'y', ' ',
        'n',  'a', 'm', 'e',
        '\t', 'p', 'a', 'r',
        't',  ':', ' ', 'v',
        'a',  'l', 'u', 'e',
        '\n', '=', '=', '=',
    };
    const expectedKey = [13]zkcfg.parserTypes.CodePoint{
        'k', 'e', 'y', ' ', 'n', 'a', 'm', 'e', '\t', 'p', 'a', 'r', 't',
    };
    const expectedValue = [5]zkcfg.parserTypes.CodePoint{ 'v', 'a', 'l', 'u', 'e' };
    try expectStandardSinglePair(&testCondition, &expectedKey, &expectedValue);
}

test "parser: a value containing colons preserves every colon" {
    const testCondition = [18]zkcfg.parserTypes.CodePoint{
        '=', '=', '=',  '\n',
        'u', 'r', 'l',  ':',
        ' ', 'a', ':',  'b',
        ':', 'c', '\n', '=',
        '=', '=',
    };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'u', 'r', 'l' };
    const expectedValue = [5]zkcfg.parserTypes.CodePoint{ 'a', ':', 'b', ':', 'c' };
    try expectStandardSinglePair(&testCondition, &expectedKey, &expectedValue);
}

test "parser: a value containing equals signs preserves them and keeps closing on line two" {
    const testCondition = [20]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        'u',  'r', 'l', ':',
        ' ',  'a', '=', 'b',
        '=',  '=', '=', 'c',
        '\n', '=', '=', '=',
    };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'u', 'r', 'l' };
    const expectedValue = [7]zkcfg.parserTypes.CodePoint{
        'a', '=', 'b', '=', '=', '=', 'c',
    };
    try expectStandardSinglePair(&testCondition, &expectedKey, &expectedValue);
}

test "parser: a value containing tabs and interior spaces preserves them" {
    const testCondition = [19]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        'n',  'o', 't', 'e',
        ':',  ' ', 'a', ' ',
        '\t', ' ', 'b', '\n',
        '=',  '=', '=',
    };
    const expectedKey = [4]zkcfg.parserTypes.CodePoint{ 'n', 'o', 't', 'e' };
    const expectedValue = [5]zkcfg.parserTypes.CodePoint{ 'a', ' ', '\t', ' ', 'b' };
    try expectStandardSinglePair(&testCondition, &expectedKey, &expectedValue);
}

test "parser: a value beginning with an extra space records that space as content" {
    const testCondition = [13]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'k', ':', ' ', ' ', 'v', '\n', '=', '=', '=',
    };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'k'};
    const expectedValue = [2]zkcfg.parserTypes.CodePoint{ ' ', 'v' };
    try expectStandardSinglePair(&testCondition, &expectedKey, &expectedValue);
}

test "parser: a key containing colons preserves them through the colon-space separator" {
    const testCondition = [22]zkcfg.parserTypes.CodePoint{
        '=', '=', '=',  '\n',
        'n', 's', ':',  'a',
        ':', 'b', ':',  ' ',
        'x', ':', 'y',  ':',
        ' ', 'z', '\n', '=',
        '=', '=',
    };
    const expectedKey = [6]zkcfg.parserTypes.CodePoint{ 'n', 's', ':', 'a', ':', 'b' };
    const expectedValue = [6]zkcfg.parserTypes.CodePoint{ 'x', ':', 'y', ':', ' ', 'z' };
    try expectStandardSinglePair(&testCondition, &expectedKey, &expectedValue);
}
