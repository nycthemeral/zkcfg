const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "closing indicator: a space at the third indicator position is recorded as content with ALARM-0018" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.closingIndicator.closingIndicatorThird);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContent.items.len);
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContentPosition.items.len);
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 2), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0018.items.len);
        for (result.closingIndicator.alarms0018.items) |alarm0018| {
            try std.testing.expectEqual(@as(usize, 0), alarm0018.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 2), alarm0018.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0020.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a tab at the third indicator position is recorded as content with ALARM-0019" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.closingIndicator.closingIndicatorThird);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContent.items.len);
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '\t'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContentPosition.items.len);
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 2), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0019.items.len);
        for (result.closingIndicator.alarms0019.items) |alarm0019| {
            try std.testing.expectEqual(@as(usize, 0), alarm0019.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 2), alarm0019.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0020.items.len);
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

test "closing indicator: a mismatched first character is recorded as content and does not set the first indicator" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.closingIndicator.closingIndicatorFirst);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContent.items.len);
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'a'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContentPosition.items.len);
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0020.items.len);
        for (result.closingIndicator.alarms0020.items) |alarm0020| {
            try std.testing.expectEqual(@as(usize, 0), alarm0020.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), alarm0020.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a mismatched second character is recorded as content and does not set the second indicator" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', 'b', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, 0),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContent.items.len);
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'b'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContentPosition.items.len);
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 1), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0020.items.len);
        for (result.closingIndicator.alarms0020.items) |alarm0020| {
            try std.testing.expectEqual(@as(usize, 0), alarm0020.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 1), alarm0020.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a mismatched third character is recorded as content and does not set the third indicator" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.closingIndicator.closingIndicatorThird);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorThirdPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContent.items.len);
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'c'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorContentPosition.items.len);
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 2), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0020.items.len);
        for (result.closingIndicator.alarms0020.items) |alarm0020| {
            try std.testing.expectEqual(@as(usize, 0), alarm0020.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 2), alarm0020.alarmPosition.columnNumber);
        }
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
        testHelpers.makeTestCursor(&testCondition, 1, 2, 2),
    )) |result| {
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorFirstPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorSecondPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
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
        testHelpers.makeTestCursor(&testCondition, 1, 2, 2),
    )) |result| {
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorFirst,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorFirstPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorFirstPosition.columnNumber);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.closingIndicatorSecondPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorSecondPosition.columnNumber);
        try std.testing.expectEqual(
            @as(zkcfg.parserTypes.CodePoint, '='),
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
