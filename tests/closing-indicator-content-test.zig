const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "closing indicator: two equals signs followed by a space record all three as content with alarms" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorThird,
        );
        try testHelpers.expectCodePointsEqual(&testCondition, result.closingIndicator.closingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(0, 2, result.closingIndicator.closingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0018.items.len);
        try testHelpers.expectPositionEqual(0, 2, result.closingIndicator.alarms0018.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: two equals signs followed by a tab record all three as content with alarms" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorThird,
        );
        try testHelpers.expectCodePointsEqual(&testCondition, result.closingIndicator.closingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(0, 2, result.closingIndicator.closingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0019.items.len);
        try testHelpers.expectPositionEqual(0, 2, result.closingIndicator.alarms0019.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: spaces and tabs after the third indicator each get an alarm at their own position" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ '=', '=', '=', ' ', '\t', ' ', '\t' };
    const expectedCodePoints = [4]zkcfg.parserTypes.CodePoint{ ' ', '\t', ' ', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 4), result.closingIndicator.closingIndicatorContent.items.len);
        var expectedIndex: usize = 0;
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(expectedCodePoints[expectedIndex], codePoint);
            expectedIndex += 1;
        }
        try std.testing.expectEqual(@as(usize, 4), result.closingIndicator.closingIndicatorContentPosition.items.len);
        var expectedColumn: usize = 3;
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(expectedColumn, position.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0018.items.len);
        expectedColumn = 3;
        for (result.closingIndicator.alarms0018.items) |alarm0018| {
            try std.testing.expectEqual(@as(usize, 0), alarm0018.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, alarm0018.alarmPosition.columnNumber);
            expectedColumn += 2;
        }
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0019.items.len);
        expectedColumn = 4;
        for (result.closingIndicator.alarms0019.items) |alarm0019| {
            try std.testing.expectEqual(@as(usize, 0), alarm0019.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, alarm0019.alarmPosition.columnNumber);
            expectedColumn += 2;
        }
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0020.items.len);
        try std.testing.expectEqual(@as(usize, 7), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 7), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: content before two equals signs records all three as content" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorThird,
        );
        try testHelpers.expectCodePointsEqual(&testCondition, result.closingIndicator.closingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(0, 2, result.closingIndicator.closingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try testHelpers.expectPositionEqual(0, 2, result.closingIndicator.alarms0020.items[2].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a mismatched second character records the entire sequence as content" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', 'b', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorThird,
        );
        try testHelpers.expectCodePointsEqual(&testCondition, result.closingIndicator.closingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(0, 2, result.closingIndicator.closingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try testHelpers.expectPositionEqual(0, 2, result.closingIndicator.alarms0020.items[2].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a mismatched third character records the entire sequence as content" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorThird,
        );
        try testHelpers.expectCodePointsEqual(&testCondition, result.closingIndicator.closingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(0, 2, result.closingIndicator.closingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try testHelpers.expectPositionEqual(0, 2, result.closingIndicator.alarms0020.items[2].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: the recognizer uses the cursor position for indicator positions" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ ' ', ' ', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 1, .columnNumber = 2 }),
        testHelpers.makeTestCursor(&testCondition, 1, 2, 2),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorFirstPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorSecondPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorThirdPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 4), result.closingIndicator.closingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0020.items.len);
        try std.testing.expectEqual(@as(usize, 5), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 5), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: content and alarms use the cursor position on a non-zero line and column" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{ ' ', ' ', '=', '=', '=', ' ', '\t', 'a' };
    const expectedCodePoints = [3]zkcfg.parserTypes.CodePoint{ ' ', '\t', 'a' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 1, .columnNumber = 2 }),
        testHelpers.makeTestCursor(&testCondition, 1, 2, 2),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorFirstPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorSecondPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorThirdPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 4), result.closingIndicator.closingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContent.items.len);
        var expectedIndex: usize = 0;
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(expectedCodePoints[expectedIndex], codePoint);
            expectedIndex += 1;
        }
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContentPosition.items.len);
        var expectedColumn: usize = 5;
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 1), position.lineNumber);
            try std.testing.expectEqual(expectedColumn, position.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0018.items.len);
        for (result.closingIndicator.alarms0018.items) |alarm0018| {
            try std.testing.expectEqual(@as(usize, 1), alarm0018.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 5), alarm0018.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0019.items.len);
        for (result.closingIndicator.alarms0019.items) |alarm0019| {
            try std.testing.expectEqual(@as(usize, 1), alarm0019.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 6), alarm0019.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0020.items.len);
        for (result.closingIndicator.alarms0020.items) |alarm0020| {
            try std.testing.expectEqual(@as(usize, 1), alarm0020.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 7), alarm0020.alarmPosition.columnNumber);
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
