const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "closing indicator: an empty buffer gives no result" {
    const testCondition = [0]zkcfg.parserTypes.CodePoint{};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "closing indicator: the end of the buffer gives no result" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ 'k', ':', ' ', 'v', '\n' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 1, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 1, 0, 5),
    )) == null);
    arena.deinit();
}

test "closing indicator: a line feed at the cursor gives no result" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'\n'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "closing indicator: a carriage return at the cursor gives no result" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'\r'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "closing indicator: a single equals sign before a line feed is recorded as content across lines" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '\n', '=' };
    const expectedContent = [2]zkcfg.parserTypes.CodePoint{ '=', '=' };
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
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.closingIndicator.closingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0013.items.len);
        try testHelpers.expectTestCursor(result.cursor, 3, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a single equals sign before a carriage return is recorded as content across lines" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '\r', '=' };
    const expectedContent = [2]zkcfg.parserTypes.CodePoint{ '=', '=' };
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
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.closingIndicator.closingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0013.items.len);
        try testHelpers.expectTestCursor(result.cursor, 3, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: two equals signs before a carriage return are recorded as content across lines" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '\r', '=' };
    const expectedContent = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '=' };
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
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.closingIndicator.closingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.closingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.alarms0020.items[2].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0013.items.len);
        try testHelpers.expectTestCursor(result.cursor, 4, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: two equals signs before a line feed are recorded as content across lines" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '\n', '=' };
    const expectedContent = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '=' };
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
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.closingIndicator.closingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.closingIndicatorContentPosition.items[2]);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(0, 1, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.alarms0020.items[2].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0013.items.len);
        try testHelpers.expectTestCursor(result.cursor, 4, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a line feed immediately after the third indicator advances to buffer end" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n' };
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
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0013.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectTestCursor(result.cursor, 4, 1, 0, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: a carriage return immediately after the third indicator advances to buffer end" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\r' };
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
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorSecond,
        );
        try std.testing.expectEqual(
            @as(?zkcfg.parserTypes.CodePoint, '='),
            result.closingIndicator.closingIndicatorThird,
        );
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0013.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectTestCursor(result.cursor, 4, 1, 0, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: content after the third indicator continues across a line feed to buffer end" {
    const testCondition = [6]zkcfg.parserTypes.CodePoint{ '=', '=', '=', 'a', '\n', '=' };
    const expectedContent = [2]zkcfg.parserTypes.CodePoint{ 'a', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.closingIndicator.closingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 3, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 3, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0013.items.len);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.alarms0013.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try testHelpers.expectTestCursor(result.cursor, 6, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: content after the third indicator continues across a carriage return to buffer end" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ '=', '=', '=', 'a', '\r', '\n', '=' };
    const expectedContent = [2]zkcfg.parserTypes.CodePoint{ 'a', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.closingIndicator.recognizeClosingIndicator(
        arena.allocator(),
        zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 }),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.closingIndicator.closingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 3, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0020.items.len);
        try testHelpers.expectPositionEqual(0, 3, result.closingIndicator.alarms0020.items[0].alarmPosition);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.alarms0020.items[1].alarmPosition);
        try std.testing.expectEqual(@as(usize, 1), result.closingIndicator.alarms0013.items.len);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.alarms0013.items[0].alarmPosition);
        try testHelpers.expectTestCursor(result.cursor, 7, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "closing indicator: leading content across a line feed is recorded without indicators to buffer end" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', '\n', 'b' };
    const expectedContent = [2]zkcfg.parserTypes.CodePoint{ 'a', 'b' };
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
        try testHelpers.expectCodePointsEqual(
            &expectedContent,
            result.closingIndicator.closingIndicatorContent.items,
        );
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.closingIndicatorContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.closingIndicator.closingIndicatorContentPosition.items[0]);
        try testHelpers.expectPositionEqual(1, 0, result.closingIndicator.closingIndicatorContentPosition.items[1]);
        try std.testing.expectEqual(@as(usize, 2), result.closingIndicator.alarms0020.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0013.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0018.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.closingIndicator.alarms0019.items.len);
        try testHelpers.expectTestCursor(result.cursor, 3, 1, 1, null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}
