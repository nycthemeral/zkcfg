const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "opening indicator: two equals signs followed by a space record all three as content with alarms" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorThird,
        );
        try testHelpers.expectCodePointsEqual(&testCondition, result.openingIndicator.openingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(0, 2, result.openingIndicator.openingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0021.items.len);
        try testHelpers.expectPositionEqual(0, 2, result.openingIndicator.alarms0021.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.alarms0023.items[1].alarmPosition);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: two equals signs followed by a tab record all three as content with alarms" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorThird,
        );
        try testHelpers.expectCodePointsEqual(&testCondition, result.openingIndicator.openingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(0, 2, result.openingIndicator.openingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0022.items.len);
        try testHelpers.expectPositionEqual(0, 2, result.openingIndicator.alarms0022.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.alarms0023.items[1].alarmPosition);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: spaces and tabs after the third indicator each get an alarm at their own position" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ '=', '=', '=', ' ', '\t', ' ', '\t' };
    const expectedCodePoints = [4]zkcfg.parserTypes.CodePoint{ ' ', '\t', ' ', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 4), result.openingIndicator.openingIndicatorContent.items.len);
        var expectedIndex: usize = 0;
        for (result.openingIndicator.openingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(expectedCodePoints[expectedIndex], codePoint);
            expectedIndex += 1;
        }
        try std.testing.expectEqual(@as(usize, 4), result.openingIndicator.openingIndicatorContentPosition.items.len);
        var expectedColumn: usize = 3;
        for (result.openingIndicator.openingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(expectedColumn, position.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.alarms0021.items.len);
        expectedColumn = 3;
        for (result.openingIndicator.alarms0021.items) |alarm0021| {
            try std.testing.expectEqual(@as(usize, 0), alarm0021.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, alarm0021.alarmPosition.columnNumber);
            expectedColumn += 2;
        }
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.alarms0022.items.len);
        expectedColumn = 4;
        for (result.openingIndicator.alarms0022.items) |alarm0022| {
            try std.testing.expectEqual(@as(usize, 0), alarm0022.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, alarm0022.alarmPosition.columnNumber);
            expectedColumn += 2;
        }
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0023.items.len);
        try std.testing.expectEqual(@as(usize, 7), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 7), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: content before two equals signs records all three as content" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorThird,
        );
        try testHelpers.expectCodePointsEqual(&testCondition, result.openingIndicator.openingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(0, 2, result.openingIndicator.openingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.alarms0023.items[1].alarmPosition);
        try testHelpers.expectPositionEqual(0, 2, result.openingIndicator.alarms0023.items[2].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: a mismatched second character records the entire sequence as content" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', 'b', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorThird,
        );
        try testHelpers.expectCodePointsEqual(&testCondition, result.openingIndicator.openingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(0, 2, result.openingIndicator.openingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.alarms0023.items[1].alarmPosition);
        try testHelpers.expectPositionEqual(0, 2, result.openingIndicator.alarms0023.items[2].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: a mismatched third character records the entire sequence as content" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorThird,
        );
        try testHelpers.expectCodePointsEqual(&testCondition, result.openingIndicator.openingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(0, 2, result.openingIndicator.openingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.alarms0023.items[1].alarmPosition);
        try testHelpers.expectPositionEqual(0, 2, result.openingIndicator.alarms0023.items[2].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: the recognizer uses the cursor position for indicator positions" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ ' ', ' ', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 1, 2, 2),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorFirstPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorSecondPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorThirdPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 4), result.openingIndicator.openingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0023.items.len);
        try std.testing.expectEqual(@as(usize, 5), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 5), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: content and alarms use the cursor position on a non-zero line and column" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{ ' ', ' ', '=', '=', '=', ' ', '\t', 'a' };
    const expectedCodePoints = [3]zkcfg.parserTypes.CodePoint{ ' ', '\t', 'a' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 1, 2, 2),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorFirstPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorSecondPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorThirdPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 4), result.openingIndicator.openingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContent.items.len);
        var expectedIndex: usize = 0;
        for (result.openingIndicator.openingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(expectedCodePoints[expectedIndex], codePoint);
            expectedIndex += 1;
        }
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContentPosition.items.len);
        var expectedColumn: usize = 5;
        for (result.openingIndicator.openingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 1), position.lineNumber);
            try std.testing.expectEqual(expectedColumn, position.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0021.items.len);
        for (result.openingIndicator.alarms0021.items) |alarm0021| {
            try std.testing.expectEqual(@as(usize, 1), alarm0021.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 5), alarm0021.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0022.items.len);
        for (result.openingIndicator.alarms0022.items) |alarm0022| {
            try std.testing.expectEqual(@as(usize, 1), alarm0022.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 6), alarm0022.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0023.items.len);
        for (result.openingIndicator.alarms0023.items) |alarm0023| {
            try std.testing.expectEqual(@as(usize, 1), alarm0023.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 7), alarm0023.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 8), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 8), result.cursor.position.columnNumber);
        try std.testing.expect(zkcfg.cursorOps.currentCodePoint(result.cursor) == null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: equals signs inside preface lines before three equals signs are recorded losslessly" {
    const testCondition = [11]zkcfg.parserTypes.CodePoint{
        'a', '=', 'b', '\n', '=', '=', 'c', '=', '=', '=', '\n',
    };
    const expectedContent = [6]zkcfg.parserTypes.CodePoint{ 'a', '=', 'b', '=', '=', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorFirst,
        );
        try testHelpers.expectPositionEqual(1, 3, result.openingIndicator.openingIndicatorFirstPosition);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorSecond,
        );
        try testHelpers.expectPositionEqual(1, 4, result.openingIndicator.openingIndicatorSecondPosition);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorThird,
        );
        try testHelpers.expectPositionEqual(1, 5, result.openingIndicator.openingIndicatorThirdPosition);
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.openingIndicator.openingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 6), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(0, 2, result.openingIndicator.openingIndicatorContentPosition.items[2]);
        try testHelpers.expectPositionEqual(1, 0, result.openingIndicator.openingIndicatorContentPosition.items[3]);
        try testHelpers.expectPositionEqual(1, 1, result.openingIndicator.openingIndicatorContentPosition.items[4]);
        try testHelpers.expectPositionEqual(1, 2, result.openingIndicator.openingIndicatorContentPosition.items[5]);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 6), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectTestCursor(result.cursor, 10, 1, 6, '\n');
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}
