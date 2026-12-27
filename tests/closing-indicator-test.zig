const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "closing indicator: three equals signs record all three indicators and advance the cursor" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorFirstPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorSecondPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorThirdPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0020.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
        try std.testing.expect(zkcfg.cursorOps.currentCodePoint(result.cursor) == null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a single equals sign is recorded as content with ALARM-0020" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'='};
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
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContent.items.len);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorContent.items[0],
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
        try std.testing.expect(zkcfg.cursorOps.currentCodePoint(result.cursor) == null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: unmatched indicator fields and positions keep cursor initial values" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'='};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 1, .columnNumber = 2 }),
        testHelpers.makeTestCursor(&testCondition, 1, 2, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorFirstPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorSecondPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorThirdPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContent.items.len);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorContent.items[0],
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(1, 2, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(1, 2, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
        try std.testing.expect(zkcfg.cursorOps.currentCodePoint(result.cursor) == null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: two equals signs are recorded as content with ALARM-0020" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ '=', '=' };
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
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.closingIndicator.closingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorThirdPosition.columnNumber);
        try testHelpers.expectCodePointsEqual(&testCondition, result.closingIndicator.closingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.position.columnNumber);
        try std.testing.expect(zkcfg.cursorOps.currentCodePoint(result.cursor) == null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: content after the third equals sign is recorded with ALARM-0020" {
    const testCondition = [6]zkcfg.parserTypes.CodePoint{ '=', '=', '=', 'a', 'b', 'c' };
    const expectedCodePoints = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContent.items.len);
        var expectedIndex: usize = 0;
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(expectedCodePoints[expectedIndex], codePoint);
            expectedIndex += 1;
        }
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContentPosition.items.len);
        var expectedColumn: usize = 3;
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(expectedColumn, position.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.alarms0020.items.len);
        expectedColumn = 3;
        for (result.closingIndicator.alarms0020.items) |alarm0020| {
            try std.testing.expectEqual(@as(usize, 0), alarm0020.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, alarm0020.alarmPosition.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 6), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 6), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: equals signs after the third indicator are recorded as content with ALARM-0020" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorContent.items.len);
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorContentPosition.items.len);
        var expectedColumn: usize = 3;
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(expectedColumn, position.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0020.items.len);
        expectedColumn = 3;
        for (result.closingIndicator.alarms0020.items) |alarm0020| {
            try std.testing.expectEqual(@as(usize, 0), alarm0020.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, alarm0020.alarmPosition.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 5), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 5), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a trailing space is recorded as content with ALARM-0018" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '=', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContent.items.len);
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContentPosition.items.len);
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0018.items.len);
        for (result.closingIndicator.alarms0018.items) |alarm0018| {
            try std.testing.expectEqual(@as(usize, 0), alarm0018.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), alarm0018.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0020.items.len);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a trailing tab is recorded as content with ALARM-0019" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContent.items.len);
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '\t'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContentPosition.items.len);
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0019.items.len);
        for (result.closingIndicator.alarms0019.items) |alarm0019| {
            try std.testing.expectEqual(@as(usize, 0), alarm0019.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), alarm0019.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0020.items.len);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a space at the first indicator position is recorded as content with ALARM-0018" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{' '};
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
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContent.items.len);
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContentPosition.items.len);
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0018.items.len);
        for (result.closingIndicator.alarms0018.items) |alarm0018| {
            try std.testing.expectEqual(@as(usize, 0), alarm0018.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), alarm0018.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0020.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a tab at the first indicator position is recorded as content with ALARM-0019" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'\t'};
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
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContent.items.len);
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '\t'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContentPosition.items.len);
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0019.items.len);
        for (result.closingIndicator.alarms0019.items) |alarm0019| {
            try std.testing.expectEqual(@as(usize, 0), alarm0019.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), alarm0019.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0020.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: an equals sign followed by a space records both as content with alarms" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ '=', ' ' };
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
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0018.items.len);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.alarms0018.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: an equals sign followed by a tab records both as content with alarms" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ '=', '\t' };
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
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0019.items.len);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.alarms0019.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}
