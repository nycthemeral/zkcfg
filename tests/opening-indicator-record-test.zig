const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "opening indicator: content without equals signs is recorded as content with ALARM-0023 at each position" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
    const expectedCodePoints = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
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
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContent.items.len);
        var expectedIndex: usize = 0;
        for (result.openingIndicator.openingIndicatorContent.items) |codePoint| {
            try std.testing.expectEqual(expectedCodePoints[expectedIndex], codePoint);
            expectedIndex += 1;
        }
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.openingIndicatorContentPosition.items.len);
        var expectedColumn: usize = 0;
        for (result.openingIndicator.openingIndicatorContentPosition.items) |position| {
            try std.testing.expectEqual(@as(usize, 0), position.lineNumber);
            try std.testing.expectEqual(expectedColumn, position.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 3), result.openingIndicator.alarms0023.items.len);
        expectedColumn = 0;
        for (result.openingIndicator.alarms0023.items) |alarm0023| {
            try std.testing.expectEqual(@as(usize, 0), alarm0023.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, alarm0023.alarmPosition.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0021.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.openingIndicator.alarms0022.items.len);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 3), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "opening indicator: alarm init helpers store the given position" {
    const position = zkcfg.parserTypes.Position{ .lineNumber = 2, .columnNumber = 5 };
    const alarm0021 = zkcfg.openingIndicatorRecord.Record.Alarm0021.init(position);
    const alarm0022 = zkcfg.openingIndicatorRecord.Record.Alarm0022.init(position);
    const alarm0023 = zkcfg.openingIndicatorRecord.Record.Alarm0023.init(position);
    try std.testing.expectEqual(@as(usize, 2), alarm0021.alarmPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), alarm0021.alarmPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), alarm0022.alarmPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), alarm0022.alarmPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 2), alarm0023.alarmPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), alarm0023.alarmPosition.columnNumber);
}

test "opening indicator: Record.init starts with empty content and alarms at the given position" {
    const record = zkcfg.openingIndicatorRecord.Record.init(zkcfg.parserTypes.Position{
        .lineNumber = 2,
        .columnNumber = 5,
    });
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), record.openingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 2), record.openingIndicatorFirstPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), record.openingIndicatorFirstPosition.columnNumber);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), record.openingIndicatorSecond);
    try std.testing.expectEqual(@as(usize, 2), record.openingIndicatorSecondPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), record.openingIndicatorSecondPosition.columnNumber);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), record.openingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 2), record.openingIndicatorThirdPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 5), record.openingIndicatorThirdPosition.columnNumber);
    try std.testing.expectEqual(@as(usize, 0), record.openingIndicatorContentPosition.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.openingIndicatorContent.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.alarms0021.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.alarms0022.items.len);
    try std.testing.expectEqual(@as(usize, 0), record.alarms0023.items.len);
}
