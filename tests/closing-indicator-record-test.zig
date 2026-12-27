const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "closing indicator: content without equals signs is recorded as content with ALARM-0020 at each position" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
    const expectedCodePoints = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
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
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContent.items.len);
        var expectedIndex: usize = 0;
        for (result.closingIndicator.closingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(expectedCodePoints[expectedIndex], codePoint);
            expectedIndex += 1;
        }
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.closingIndicatorContentPosition.items.len);
        var expectedColumn: usize = 0;
        for (result.closingIndicator.closingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(expectedColumn, position.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 3), result.closingIndicator.alarms0020.items.len);
        expectedColumn = 0;
        for (result.closingIndicator.alarms0020.items) |alarm0020| {
            try std.testing.expectEqual(@as(usize, 0), alarm0020.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, alarm0020.alarmPosition.columnNumber);
            expectedColumn += 1;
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

test "closing indicator: alarm init helpers store the given position" {
    const position = zkcfg.parserTypes.Position{ .lineNumber = 2, .columnNumber = 5 };
    const alarm0013 = zkcfg.closingIndicatorRecord.Record.Alarm0013.init(position);
    const alarm0018 = zkcfg.closingIndicatorRecord.Record.Alarm0018.init(position);
    const alarm0019 = zkcfg.closingIndicatorRecord.Record.Alarm0019.init(position);
    const alarm0020 = zkcfg.closingIndicatorRecord.Record.Alarm0020.init(position);
    try std.testing.expectEqual(@as(usize, 2), alarm0013.alarmPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), alarm0013.alarmPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), alarm0018.alarmPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), alarm0018.alarmPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), alarm0019.alarmPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), alarm0019.alarmPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), alarm0020.alarmPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), alarm0020.alarmPosition.columnNumber);
}

test "closing indicator: Record.init starts with empty content and alarms at the given position" {
    const record = zkcfg.closingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{
        .lineNumber = 2,
        .columnNumber = 5,
    });
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), record.closingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 2), record.closingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), record.closingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), record.closingIndicatorSecond);
    try std.testing.expectEqual(@as(usize, 2), record.closingIndicatorSecondPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), record.closingIndicatorSecondPosition.columnNumber);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), record.closingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 2), record.closingIndicatorThirdPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), record.closingIndicatorThirdPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 0), record.closingIndicatorContentPosition.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.closingIndicatorContent.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.alarms0013.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.alarms0018.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.alarms0019.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.alarms0020.items.len);
}
