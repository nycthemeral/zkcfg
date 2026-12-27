const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "opening indicator: three equals signs record all three indicators and advance the cursor" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorFirstPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorSecondPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorThirdPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0023.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
        try std.testing.expect(zkcfg.cursorOps.currentCodePoint(result.cursor) == null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: a single equals sign is recorded as content with ALARM-0023" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'='};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContent.items.len);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorContent.items[0],
        );
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
        try std.testing.expect(zkcfg.cursorOps.currentCodePoint(result.cursor) == null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: unmatched indicator fields and positions keep cursor initial values" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'='};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 1, .columnNumber = 2 }),
        testHelpers.makeTestCursor(&testCondition, 1, 2, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorFirstPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorSecondPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorThirdPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContent.items.len);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.openingIndicator.openingIndicatorContent.items[0],
        );
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(1, 2, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(1, 2, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
        try std.testing.expect(zkcfg.cursorOps.currentCodePoint(result.cursor) == null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: two equals signs are recorded as content with ALARM-0023" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, null),
            result.openingIndicator.openingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.openingIndicatorThirdPosition.columnNumber);
        try testHelpers.expectCodePointsEqual(&testCondition, result.openingIndicator.openingIndicatorContent.items);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.alarms0023.items[1].alarmPosition);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.position.columnNumber);
        try std.testing.expect(zkcfg.cursorOps.currentCodePoint(result.cursor) == null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: content after the third equals sign is recorded with ALARM-0023" {
    const testCondition = [6]zkcfg.parserTypes.CodePoint{ '=', '=', '=', 'a', 'b', 'c' };
    const expectedCodePoints = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContent.items.len);
        var expectedIndex: usize = 0;
        for (result.openingIndicator.openingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(expectedCodePoints[expectedIndex], codePoint);
            expectedIndex += 1;
        }
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContentPosition.items.len);
        var expectedColumn: usize = 3;
        for (result.openingIndicator.openingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(expectedColumn, position.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.alarms0023.items.len);
        expectedColumn = 3;
        for (result.openingIndicator.alarms0023.items) |alarm0023| {
            try std.testing.expectEqual(@as(usize, 0), alarm0023.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, alarm0023.alarmPosition.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 6), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 6), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: equals signs after the third indicator are recorded as content with ALARM-0023" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorContent.items.len);
        for (result.openingIndicator.openingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorContentPosition.items.len);
        var expectedColumn: usize = 3;
        for (result.openingIndicator.openingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(expectedColumn, position.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.alarms0023.items.len);
        expectedColumn = 3;
        for (result.openingIndicator.alarms0023.items) |alarm0023| {
            try std.testing.expectEqual(@as(usize, 0), alarm0023.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, alarm0023.alarmPosition.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 5), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 5), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: a trailing space is recorded as content with ALARM-0021" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '=', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContent.items.len);
        for (result.openingIndicator.openingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContentPosition.items.len);
        for (result.openingIndicator.openingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0021.items.len);
        for (result.openingIndicator.alarms0021.items) |alarm0021| {
            try std.testing.expectEqual(@as(usize, 0), alarm0021.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), alarm0021.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0023.items.len);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: a trailing tab is recorded as content with ALARM-0022" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContent.items.len);
        for (result.openingIndicator.openingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '\t'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContentPosition.items.len);
        for (result.openingIndicator.openingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0022.items.len);
        for (result.openingIndicator.alarms0022.items) |alarm0022| {
            try std.testing.expectEqual(@as(usize, 0), alarm0022.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), alarm0022.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0023.items.len);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: a space at the first indicator position is recorded as content with ALARM-0021" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{' '};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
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
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContent.items.len);
        for (result.openingIndicator.openingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContentPosition.items.len);
        for (result.openingIndicator.openingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0021.items.len);
        for (result.openingIndicator.alarms0021.items) |alarm0021| {
            try std.testing.expectEqual(@as(usize, 0), alarm0021.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), alarm0021.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0023.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: a tab at the first indicator position is recorded as content with ALARM-0022" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'\t'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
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
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContent.items.len);
        for (result.openingIndicator.openingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '\t'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContentPosition.items.len);
        for (result.openingIndicator.openingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0022.items.len);
        for (result.openingIndicator.alarms0022.items) |alarm0022| {
            try std.testing.expectEqual(@as(usize, 0), alarm0022.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), alarm0022.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0023.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: an equals sign followed by a space records both as content with alarms" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ '=', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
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
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0021.items.len);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.alarms0021.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: an equals sign followed by a tab records both as content with alarms" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ '=', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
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
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0022.items.len);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.alarms0022.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}
