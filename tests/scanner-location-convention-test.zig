const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

const conventionDocument = [32]zkcfg.parserTypes.CodePoint{
    '\t', '=',  '=',  '=', ' ', 'o', 'p', 'e', 'n', '\n',
    ' ',  '\t', 'k',  'e', 'y', ':', ' ', 'v', 'a', 'l',
    'u',  'e',  '\n', '=', '=', '=', ' ', 'c', 'l', 'o',
    's',  'e',
};

const expectedOpeningContent = [5]zkcfg.parserTypes.CodePoint{ ' ', 'o', 'p', 'e', 'n' };
const expectedClosingContent = [6]zkcfg.parserTypes.CodePoint{ ' ', 'c', 'l', 'o', 's', 'e' };
const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'k', 'e', 'y' };
const expectedValue = [5]zkcfg.parserTypes.CodePoint{ 'v', 'a', 'l', 'u', 'e' };

test "parser: all record locations use inclusive end positions in one document" {
    const expectedWhitespace = [3]zkcfg.parserTypes.CodePoint{ '\t', ' ', '\t' };
    const expectedWhitespaceLines = [3]usize{ 0, 1, 1 };
    const expectedWhitespaceColumns = [3]usize{ 0, 0, 1 };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &conventionDocument);
    try std.testing.expectEqual(@as(usize, 3), frontmatter.leadingWhitespace.items.len);
    for (frontmatter.leadingWhitespace.items, 0..) |record, index| {
        try testHelpers.expectPositionEqual(
            expectedWhitespaceLines[index],
            expectedWhitespaceColumns[index],
            record.leadingWhitespacePosition,
        );
        try std.testing.expectEqual(expectedWhitespace[index], record.leadingWhitespace);
    }
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try testHelpers.expectPositionEqual(0, 1, opening.openingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(0, 2, opening.openingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(0, 3, opening.openingIndicatorThirdPosition);
    try testHelpers.expectCodePointsEqual(&expectedOpeningContent, opening.openingIndicatorContent.items);
    try testHelpers.expectPositionEqual(0, 4, opening.openingIndicatorContentPosition.items[0]);
    try testHelpers.expectPositionEqual(0, 8, opening.openingIndicatorContentPosition.items[4]);
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedKey, pair.key.items);
    try testHelpers.expectLocationEqual(1, 2, 1, 4, pair.keyLocation);
    try testHelpers.expectPositionEqual(1, 5, pair.separatorPosition);
    try testHelpers.expectPositionEqual(1, 6, pair.spacePosition);
    try testHelpers.expectCodePointsEqual(&expectedValue, pair.value.items);
    try testHelpers.expectLocationEqual(1, 7, 1, 11, pair.valueLocation);
    try testHelpers.expectLocationEqual(1, 2, 1, 11, pair.keyValuePairLocation);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedClosingContent, closing.closingIndicatorContent.items);
    try testHelpers.expectPositionEqual(2, 0, closing.closingIndicatorFirstPosition);
    try testHelpers.expectPositionEqual(2, 1, closing.closingIndicatorSecondPosition);
    try testHelpers.expectPositionEqual(2, 2, closing.closingIndicatorThirdPosition);
    try testHelpers.expectPositionEqual(2, 3, closing.closingIndicatorContentPosition.items[0]);
    try testHelpers.expectPositionEqual(2, 8, closing.closingIndicatorContentPosition.items[5]);
    try testHelpers.expectPositionEqual(2, 9, frontmatter.bufferEnd);
    arena.deinit();
}

fn expectPositionsMatchCodePoints(
    expectedCodePoints: []const zkcfg.parserTypes.CodePoint,
    codePoints: []const zkcfg.parserTypes.CodePoint,
    positions: []const zkcfg.parserTypes.Position,
    expectedLine: usize,
    expectedStartColumn: usize,
) !void {
    try testHelpers.expectCodePointsEqual(expectedCodePoints, codePoints);
    try std.testing.expectEqual(expectedCodePoints.len, positions.len);
    for (positions, 0..) |position, index| {
        try testHelpers.expectPositionEqual(
            expectedLine,
            expectedStartColumn + index,
            position,
        );
    }
}

test "parser: recorded position arrays match recorded code point arrays" {
    const expectedWhitespace = [3]zkcfg.parserTypes.CodePoint{ '\t', ' ', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &conventionDocument);
    try std.testing.expectEqual(@as(usize, 3), frontmatter.leadingWhitespace.items.len);
    for (frontmatter.leadingWhitespace.items, 0..) |record, index| {
        try std.testing.expectEqual(expectedWhitespace[index], record.leadingWhitespace);
        if (index == 0) {
            try testHelpers.expectPositionEqual(0, 0, record.leadingWhitespacePosition);
        } else {
            try testHelpers.expectPositionEqual(1, index - 1, record.leadingWhitespacePosition);
        }
    }
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try expectPositionsMatchCodePoints(
        &expectedOpeningContent,
        opening.openingIndicatorContent.items,
        opening.openingIndicatorContentPosition.items,
        0,
        4,
    );
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try expectPositionsMatchCodePoints(
        &expectedClosingContent,
        closing.closingIndicatorContent.items,
        closing.closingIndicatorContentPosition.items,
        2,
        3,
    );
    try std.testing.expectEqual(@as(usize, 1), testHelpers.countKeyValuePairs(frontmatter));
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedKey, pair.key.items);
    try testHelpers.expectCodePointsEqual(&expectedValue, pair.value.items);
    try std.testing.expectEqual(pair.key.items.len, pair.keyLocation.end.columnNumber -
        pair.keyLocation.beginning.columnNumber + 1);
    try std.testing.expectEqual(pair.value.items.len, pair.valueLocation.end.columnNumber -
        pair.valueLocation.beginning.columnNumber + 1);
    try testHelpers.expectPositionEqual(1, pair.keyLocation.beginning.columnNumber, pair.keyLocation.beginning);
    try testHelpers.expectPositionEqual(
        1,
        pair.valueLocation.beginning.columnNumber,
        pair.valueLocation.beginning,
    );
    arena.deinit();
}
