const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

const RecordedEntry = struct {
    position: zkcfg.parserTypes.Position,
    codePoint: zkcfg.parserTypes.CodePoint,
};

const testCondition = [55]zkcfg.parserTypes.CodePoint{
    '\t', '=',     '=',  '=',  ' ',  'e',
    'x',  't',     'r',  'a',  '\n', ' ',
    '\t', 'k',     'e',  'y',  ' ',  'n',
    'a',  'm',     'e',  ':',  ' ',  'v',
    'a',  'l',     'u',  'e',  ' ',  0x03BB,
    '\t', 0x1F600, '\n', '\n', 'o',  't',
    'h',  'e',     'r',  ':',  ' ',  0x10FFFF,
    '\n', 'b',     'a',  'd',  '\n', '=',
    '=',  '=',     ' ',  't',  'a',  'i',
    'l',
};

fn appendPositionedEntry(
    allocator: std.mem.Allocator,
    entries: *std.ArrayList(RecordedEntry),
    position: zkcfg.parserTypes.Position,
    codePoint: zkcfg.parserTypes.CodePoint,
) !void {
    try entries.append(allocator, RecordedEntry{
        .position = position,
        .codePoint = codePoint,
    });
}

fn collectRecordedEntries(
    allocator: std.mem.Allocator,
    frontmatter: zkcfg.frontmatterRecord.Record,
) !std.ArrayList(RecordedEntry) {
    var entries = std.ArrayList(RecordedEntry).empty;
    for (frontmatter.leadingWhitespace.items) |record| {
        try appendPositionedEntry(
            allocator,
            &entries,
            record.leadingWhitespacePosition,
            record.leadingWhitespace,
        );
    }
    for (frontmatter.slots.items) |slot| {
        if (slot.openingIndicator) |opening| {
            if (opening.openingIndicatorFirst != 0) {
                try appendPositionedEntry(
                    allocator,
                    &entries,
                    opening.openingIndicatorFirstPosition,
                    opening.openingIndicatorFirst,
                );
            }
            if (opening.openingIndicatorSecond != 0) {
                try appendPositionedEntry(
                    allocator,
                    &entries,
                    opening.openingIndicatorSecondPosition,
                    opening.openingIndicatorSecond,
                );
            }
            if (opening.openingIndicatorThird != 0) {
                try appendPositionedEntry(
                    allocator,
                    &entries,
                    opening.openingIndicatorThirdPosition,
                    opening.openingIndicatorThird,
                );
            }
            for (opening.openingIndicatorContent.items, 0..) |codePoint, index| {
                try appendPositionedEntry(
                    allocator,
                    &entries,
                    opening.openingIndicatorContentPosition.items[index],
                    codePoint,
                );
            }
        }
        if (slot.keyValuePair) |pair| {
            for (pair.key.items, 0..) |codePoint, index| {
                try appendPositionedEntry(
                    allocator,
                    &entries,
                    zkcfg.parserTypes.Position{
                        .lineNumber = pair.keyLocation.beginning.lineNumber,
                        .columnNumber = pair.keyLocation.beginning.columnNumber + index,
                    },
                    codePoint,
                );
            }
            if (pair.separator != 0) {
                try appendPositionedEntry(allocator, &entries, pair.separatorPosition, pair.separator);
            }
            if (pair.space != 0) {
                try appendPositionedEntry(allocator, &entries, pair.spacePosition, pair.space);
            }
            for (pair.kvpContent.items, 0..) |codePoint, index| {
                try appendPositionedEntry(
                    allocator,
                    &entries,
                    pair.kvpContentPosition.items[index],
                    codePoint,
                );
            }
            for (pair.value.items, 0..) |codePoint, index| {
                try appendPositionedEntry(
                    allocator,
                    &entries,
                    zkcfg.parserTypes.Position{
                        .lineNumber = pair.valueLocation.beginning.lineNumber,
                        .columnNumber = pair.valueLocation.beginning.columnNumber + index,
                    },
                    codePoint,
                );
            }
        }
        if (slot.closingIndicator) |closing| {
            if (closing.closingIndicatorFirst != 0) {
                try appendPositionedEntry(
                    allocator,
                    &entries,
                    closing.closingIndicatorFirstPosition,
                    closing.closingIndicatorFirst,
                );
            }
            if (closing.closingIndicatorSecond != 0) {
                try appendPositionedEntry(
                    allocator,
                    &entries,
                    closing.closingIndicatorSecondPosition,
                    closing.closingIndicatorSecond,
                );
            }
            if (closing.closingIndicatorThird != 0) {
                try appendPositionedEntry(
                    allocator,
                    &entries,
                    closing.closingIndicatorThirdPosition,
                    closing.closingIndicatorThird,
                );
            }
            for (closing.closingIndicatorContent.items, 0..) |codePoint, index| {
                try appendPositionedEntry(
                    allocator,
                    &entries,
                    closing.closingIndicatorContentPosition.items[index],
                    codePoint,
                );
            }
        }
    }
    return entries;
}

fn sourceIndexAtPosition(position: zkcfg.parserTypes.Position) ?usize {
    var lineNumber: usize = 0;
    var columnNumber: usize = 0;
    var sourceIndex: usize = 0;
    while (sourceIndex < testCondition.len) : (sourceIndex += 1) {
        const codePoint = testCondition[sourceIndex];
        if (codePoint == '\n') {
            lineNumber += 1;
            columnNumber = 0;
            continue;
        }
        if (lineNumber == position.lineNumber and columnNumber == position.columnNumber) {
            return sourceIndex;
        }
        columnNumber += 1;
    }
    return null;
}

test "parser: every source code point is accounted for once in source order" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const entries = try collectRecordedEntries(arena.allocator(), frontmatter);
    try std.testing.expectEqual(@as(usize, 50), entries.items.len);
    var visitCounts: [55]usize = @splat(0);
    for (entries.items) |entry| {
        const sourceIndex = sourceIndexAtPosition(entry.position) orelse return error.TestUnexpectedResult;
        try std.testing.expectEqual(testCondition[sourceIndex], entry.codePoint);
        try std.testing.expect(testCondition[sourceIndex] != '\n');
        visitCounts[sourceIndex] += 1;
    }
    for (testCondition, 0..) |codePoint, sourceIndex| {
        if (codePoint == '\n') {
            try std.testing.expectEqual(@as(usize, 0), visitCounts[sourceIndex]);
        } else {
            try std.testing.expectEqual(@as(usize, 1), visitCounts[sourceIndex]);
        }
    }
    var previousSourceIndex: usize = 0;
    for (frontmatter.leadingWhitespace.items, 0..) |record, index| {
        const sourceIndex = sourceIndexAtPosition(record.leadingWhitespacePosition) orelse
            return error.TestUnexpectedResult;
        if (index > 0) {
            try std.testing.expect(sourceIndex > previousSourceIndex);
        } else {
            try std.testing.expectEqual(@as(usize, 0), sourceIndex);
        }
        previousSourceIndex = sourceIndex;
    }
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    previousSourceIndex = 0;
    for (opening.openingIndicatorContentPosition.items, 0..) |position, index| {
        const sourceIndex = sourceIndexAtPosition(position) orelse return error.TestUnexpectedResult;
        if (index > 0) {
            try std.testing.expect(sourceIndex > previousSourceIndex);
        }
        previousSourceIndex = sourceIndex;
    }
    try std.testing.expectEqual(@as(usize, 3), testHelpers.countKeyValuePairs(frontmatter));
    const pair0 = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    const pair1 = testHelpers.getKeyValuePair(frontmatter, 1) orelse return error.TestUnexpectedResult;
    const pair2 = testHelpers.getKeyValuePair(frontmatter, 2) orelse return error.TestUnexpectedResult;
    try std.testing.expect(pair0.keyValuePairLocation.beginning.lineNumber <
        pair1.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expect(pair1.keyValuePairLocation.beginning.lineNumber <
        pair2.keyValuePairLocation.beginning.lineNumber);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    previousSourceIndex = 0;
    for (closing.closingIndicatorContentPosition.items, 0..) |position, index| {
        const sourceIndex = sourceIndexAtPosition(position) orelse return error.TestUnexpectedResult;
        if (index > 0) {
            try std.testing.expect(sourceIndex > previousSourceIndex);
        }
        previousSourceIndex = sourceIndex;
    }
    arena.deinit();
}

test "parser: no recorded source position appears in more than one record field" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const entries = try collectRecordedEntries(arena.allocator(), frontmatter);
    try std.testing.expectEqual(@as(usize, 50), entries.items.len);
    var visitCounts: [55]usize = @splat(0);
    for (entries.items) |entry| {
        const sourceIndex = sourceIndexAtPosition(entry.position) orelse return error.TestUnexpectedResult;
        try std.testing.expectEqual(testCondition[sourceIndex], entry.codePoint);
        visitCounts[sourceIndex] += 1;
    }
    for (visitCounts, 0..) |visitCount, sourceIndex| {
        if (testCondition[sourceIndex] == '\n') {
            try std.testing.expectEqual(@as(usize, 0), visitCount);
        } else {
            try std.testing.expectEqual(@as(usize, 1), visitCount);
        }
    }
    const openingIndicator = testHelpers.findOpeningIndicator(frontmatter) orelse
        return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), openingIndicator.openingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), openingIndicator.openingIndicatorSecondPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 3), openingIndicator.openingIndicatorThirdPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 4), openingIndicator.openingIndicatorContentPosition.items[0].columnNumber);
    const closingIndicator = testHelpers.findClosingIndicator(frontmatter) orelse
        return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 0), closingIndicator.closingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 1), closingIndicator.closingIndicatorSecondPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), closingIndicator.closingIndicatorThirdPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 3), closingIndicator.closingIndicatorContentPosition.items[0].columnNumber);
    for (frontmatter.slots.items) |slot| {
        if (slot.keyValuePair) |pair| {
            if (pair.separator != 0) {
                try std.testing.expectEqual(
                    pair.keyLocation.end.columnNumber + 1,
                    pair.separatorPosition.columnNumber,
                );
                try std.testing.expectEqual(
                    pair.separatorPosition.columnNumber + 1,
                    pair.spacePosition.columnNumber,
                );
                try std.testing.expectEqual(
                    pair.spacePosition.columnNumber + 1,
                    pair.valueLocation.beginning.columnNumber,
                );
                try std.testing.expectEqual(pair.valueLocation.end, pair.keyValuePairLocation.end);
                try std.testing.expectEqual(
                    pair.valueLocation.end.columnNumber - pair.valueLocation.beginning.columnNumber + 1,
                    pair.value.items.len,
                );
            }
            try std.testing.expectEqual(pair.keyLocation.beginning, pair.keyValuePairLocation.beginning);
            try std.testing.expectEqual(
                pair.keyLocation.end.columnNumber - pair.keyLocation.beginning.columnNumber + 1,
                pair.key.items.len,
            );
        }
    }
    arena.deinit();
}
