const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "opening indicator: an empty buffer gives no result" {
    const testCondition = [0]zkcfg.parserTypes.CodePoint{};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "opening indicator: the end of the buffer gives no result" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ 'k', ':', ' ', 'v', '\n' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 1, 0, 5),
    )) == null);
    arena.deinit();
}

test "opening indicator: a line feed at the cursor gives no result" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'\n'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "opening indicator: a carriage return at the cursor gives no result" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'\r'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.openingIndicator.recognizeOpeningIndicator(
        arena.allocator(),
        std.ArrayList(zkcfg.lineEnding.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "opening indicator: a single equals sign before a line feed is recorded as content across lines" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '\n', '=' };
    const expectedContent = [2]zkcfg.parserTypes.CodePoint{ '=', '=' };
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
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.openingIndicator.openingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(1, 0, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(1, 0, result.openingIndicator.alarms0023.items[1].alarmPosition);
        try testHelpers.expectTestCursor(result.cursor, 3, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: a single equals sign before a carriage return is recorded as content across lines" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '\r', '=' };
    const expectedContent = [2]zkcfg.parserTypes.CodePoint{ '=', '=' };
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
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.openingIndicator.openingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(1, 0, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(1, 0, result.openingIndicator.alarms0023.items[1].alarmPosition);
        try testHelpers.expectTestCursor(result.cursor, 3, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: two equals signs before a carriage return are recorded as content across lines" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '\r', '=' };
    const expectedContent = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '=' };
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
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.openingIndicator.openingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(1, 0, result.openingIndicator.openingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.alarms0023.items[1].alarmPosition);
        try testHelpers.expectPositionEqual(1, 0, result.openingIndicator.alarms0023.items[2].alarmPosition);
        try testHelpers.expectTestCursor(result.cursor, 4, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: two equals signs before a line feed are recorded as content across lines" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '\n', '=' };
    const expectedContent = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '=' };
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
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.openingIndicator.openingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(1, 0, result.openingIndicator.openingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.alarms0023.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.alarms0023.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.openingIndicator.alarms0023.items[1].alarmPosition);
        try testHelpers.expectPositionEqual(1, 0, result.openingIndicator.alarms0023.items[2].alarmPosition);
        try testHelpers.expectTestCursor(result.cursor, 4, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: a line feed immediately after the third indicator stops scanning" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n' };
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
        if (zkcfg.cursorOps.currentCodePoint(result.cursor)) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '\n'), codePoint);
        } else {
            return error.TestUnexpectedResult;
        }
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: a carriage return immediately after the third indicator stops scanning" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\r' };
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
        if (zkcfg.cursorOps.currentCodePoint(result.cursor)) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '\r'), codePoint);
        } else {
            return error.TestUnexpectedResult;
        }
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: content after the third indicator stops at a line feed" {
    const testCondition = [6]zkcfg.parserTypes.CodePoint{ '=', '=', '=', 'a', '\n', '=' };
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
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContent.items.len);
        for (result.openingIndicator.openingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'a'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContentPosition.items.len);
        for (result.openingIndicator.openingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0023.items.len);
        for (result.openingIndicator.alarms0023.items) |alarm0023| {
            try std.testing.expectEqual(@as(usize, 0), alarm0023.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), alarm0023.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.position.columnNumber);
        if (zkcfg.cursorOps.currentCodePoint(result.cursor)) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '\n'), codePoint);
        } else {
            return error.TestUnexpectedResult;
        }
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: content after the third indicator stops at a carriage return" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ '=', '=', '=', 'a', '\r', '\n', '=' };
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
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContent.items.len);
        for (result.openingIndicator.openingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'a'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.openingIndicatorContentPosition.items.len);
        for (result.openingIndicator.openingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), position.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.openingIndicator.alarms0023.items.len);
        for (result.openingIndicator.alarms0023.items) |alarm0023| {
            try std.testing.expectEqual(@as(usize, 0), alarm0023.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 3), alarm0023.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 4), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.position.columnNumber);
        if (zkcfg.cursorOps.currentCodePoint(result.cursor)) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '\r'), codePoint);
        } else {
            return error.TestUnexpectedResult;
        }
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: leading content across a line feed without equals signs scans to buffer end" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', '\n', 'b' };
    const expectedContent = [2]zkcfg.parserTypes.CodePoint{ 'a', 'b' };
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
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.openingIndicator.openingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.openingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.openingIndicator.openingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(1, 0, result.openingIndicator.openingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 2), result.openingIndicator.alarms0023.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try testHelpers.expectTestCursor(result.cursor, 3, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}
