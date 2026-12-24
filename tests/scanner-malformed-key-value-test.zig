const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "parser: spaces after the required space are non-empty value content" {
    const testCondition = [12]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'k', ':', ' ', ' ', '\n', '=', '=', '=',
    };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'k'};
    const expectedValue = [1]zkcfg.parserTypes.CodePoint{' '};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedKey, pair.key.items);
    try testHelpers.expectLocationEqual(1, 0, 1, 0, pair.keyLocation);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), pair.separator);
    try testHelpers.expectPositionEqual(1, 1, pair.separatorPosition);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), pair.space);
    try testHelpers.expectPositionEqual(1, 2, pair.spacePosition);
    try testHelpers.expectCodePointsEqual(&expectedValue, pair.value.items);
    try testHelpers.expectLocationEqual(1, 3, 1, 3, pair.valueLocation);
    try testHelpers.expectLocationEqual(1, 0, 1, 3, pair.keyValuePairLocation);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(2, 0, closing.closingIndicatorFirstPosition);
    arena.deinit();
}
