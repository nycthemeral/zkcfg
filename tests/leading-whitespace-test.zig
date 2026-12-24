const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "leading whitespace: a space at column zero records the space and its ALARM-0001" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ ' ', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 1), result.leadingWhitespace.items.len);
        for (result.leadingWhitespace.items) |leadingWhitespaceRecord| {
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.leadingWhitespacePosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.leadingWhitespacePosition.columnNumber);
            try std.testing.expectEqual(
                @as(zkcfg.parserTypes.CodePoint, ' '),
                leadingWhitespaceRecord.leadingWhitespace,
            );
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.alarm0001.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.alarm0001.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "leading whitespace: a tab at column zero records the tab and its ALARM-0001" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ '\t', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 1), result.leadingWhitespace.items.len);
        for (result.leadingWhitespace.items) |leadingWhitespaceRecord| {
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.leadingWhitespacePosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.leadingWhitespacePosition.columnNumber);
            try std.testing.expectEqual(
                @as(zkcfg.parserTypes.CodePoint, '\t'),
                leadingWhitespaceRecord.leadingWhitespace,
            );
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.alarm0001.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.alarm0001.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "leading whitespace: consecutive spaces and tabs each get a record and an alarm at their own column" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ ' ', '\t', ' ', '\t', '=' };
    const expectedCodePoints = [4]zkcfg.parserTypes.CodePoint{ ' ', '\t', ' ', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 4), result.leadingWhitespace.items.len);
        var expectedColumn: usize = 0;
        for (result.leadingWhitespace.items) |leadingWhitespaceRecord| {
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.leadingWhitespacePosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, leadingWhitespaceRecord.leadingWhitespacePosition.columnNumber);
            try std.testing.expectEqual(expectedCodePoints[expectedColumn], leadingWhitespaceRecord.leadingWhitespace);
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.alarm0001.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, leadingWhitespaceRecord.alarm0001.alarmPosition.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 4), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 4), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "leading whitespace: content at column zero gives no result" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "leading whitespace: a line feed at column zero gives no result" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'\n'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "leading whitespace: a carriage return at column zero gives no result" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'\r'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "leading whitespace: the end of the buffer at column zero gives no result" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ 'k', ':', ' ', 'v', '\n' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 1, 0, 5),
    )) == null);
    arena.deinit();
}

test "leading whitespace: an empty buffer gives no result" {
    const testCondition = [0]zkcfg.parserTypes.CodePoint{};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "leading whitespace: whitespace after column zero gives no result" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', ' ', 'b' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 1, 1),
    )) == null);
    arena.deinit();
}

test "leading whitespace: a run of whitespace stops on the content after the run" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ ' ', '\t', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 2), result.leadingWhitespace.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.position.columnNumber);
        if (zkcfg.cursorOps.currentCodePoint(result.cursor)) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), codePoint);
        } else {
            return error.TestUnexpectedResult;
        }
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "leading whitespace: whitespace to the end of the buffer stops at the end" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ ' ', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 2), result.leadingWhitespace.items.len);
        var expectedColumn: usize = 0;
        for (result.leadingWhitespace.items) |leadingWhitespaceRecord| {
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.leadingWhitespacePosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, leadingWhitespaceRecord.leadingWhitespacePosition.columnNumber);
            try std.testing.expectEqual(
                @as(zkcfg.parserTypes.CodePoint, ' '),
                leadingWhitespaceRecord.leadingWhitespace,
            );
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.alarm0001.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, leadingWhitespaceRecord.alarm0001.alarmPosition.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 2), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.position.columnNumber);
        try std.testing.expect(zkcfg.cursorOps.currentCodePoint(result.cursor) == null);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "leading whitespace: whitespace before a line feed stops on the line feed" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ ' ', '\n', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 1), result.leadingWhitespace.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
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

test "leading whitespace: whitespace before a carriage return stops on the carriage return" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ ' ', '\r', '\n' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 1), result.leadingWhitespace.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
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

test "leading whitespace: whitespace before a lone carriage return stops on the carriage return" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ ' ', '\r', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 1), result.leadingWhitespace.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 0), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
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

test "leading whitespace: a line after a line feed records the line number of its line" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ 'a', '\n', '\t', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 1, 0, 2),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 1), result.leadingWhitespace.items.len);
        for (result.leadingWhitespace.items) |leadingWhitespaceRecord| {
            try std.testing.expectEqual(@as(usize, 1), leadingWhitespaceRecord.leadingWhitespacePosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.leadingWhitespacePosition.columnNumber);
            try std.testing.expectEqual(
                @as(zkcfg.parserTypes.CodePoint, '\t'),
                leadingWhitespaceRecord.leadingWhitespace,
            );
            try std.testing.expectEqual(@as(usize, 1), leadingWhitespaceRecord.alarm0001.alarmPosition.lineNumber);
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.alarm0001.alarmPosition.columnNumber);
        }
        try std.testing.expectEqual(@as(usize, 3), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
        if (zkcfg.cursorOps.currentCodePoint(result.cursor)) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, '='), codePoint);
        } else {
            return error.TestUnexpectedResult;
        }
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "leading whitespace: multiple leading whitespace characters on a later line keep the line number for each record" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ 'a', '\n', ' ', '\t', '=' };
    const expectedCodePoints = [2]zkcfg.parserTypes.CodePoint{ ' ', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty,
        testHelpers.makeTestCursor(&testCondition, 1, 0, 2),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 2), result.leadingWhitespace.items.len);
        var expectedColumn: usize = 0;
        for (result.leadingWhitespace.items) |leadingWhitespaceRecord| {
            try std.testing.expectEqual(@as(usize, 1), leadingWhitespaceRecord.leadingWhitespacePosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, leadingWhitespaceRecord.leadingWhitespacePosition.columnNumber);
            try std.testing.expectEqual(expectedCodePoints[expectedColumn], leadingWhitespaceRecord.leadingWhitespace);
            try std.testing.expectEqual(@as(usize, 1), leadingWhitespaceRecord.alarm0001.alarmPosition.lineNumber);
            try std.testing.expectEqual(expectedColumn, leadingWhitespaceRecord.alarm0001.alarmPosition.columnNumber);
            expectedColumn += 1;
        }
        try std.testing.expectEqual(@as(usize, 4), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "leading whitespace: an existing record stays in the record before the recognized record" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ ' ', '=' };
    const expectedLineNumbers = [2]usize{ 5, 2 };
    const expectedCodePoints = [2]zkcfg.parserTypes.CodePoint{ '\t', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    var existingRecord = std.ArrayList(zkcfg.leadingWhitespaceRecord.Record).empty;
    try existingRecord.append(
        arena.allocator(),
        zkcfg.leadingWhitespaceRecord.Record.init(
            zkcfg.parserTypes.Position{
                .lineNumber = 5,
                .columnNumber = 0,
            },
            '\t',
        ),
    );
    if (try zkcfg.leadingWhitespace.recognizeLeadingWhitespace(
        arena.allocator(),
        existingRecord,
        testHelpers.makeTestCursor(&testCondition, 2, 0, 0),
    )) |result| {
        try std.testing.expectEqual(@as(usize, 2), result.leadingWhitespace.items.len);
        var expectedIndex: usize = 0;
        for (result.leadingWhitespace.items) |leadingWhitespaceRecord| {
            try std.testing.expectEqual(
                expectedLineNumbers[expectedIndex],
                leadingWhitespaceRecord.leadingWhitespacePosition.lineNumber,
            );
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.leadingWhitespacePosition.columnNumber);
            try std.testing.expectEqual(expectedCodePoints[expectedIndex], leadingWhitespaceRecord.leadingWhitespace);
            try std.testing.expectEqual(
                expectedLineNumbers[expectedIndex],
                leadingWhitespaceRecord.alarm0001.alarmPosition.lineNumber,
            );
            try std.testing.expectEqual(@as(usize, 0), leadingWhitespaceRecord.alarm0001.alarmPosition.columnNumber);
            expectedIndex += 1;
        }
        try std.testing.expectEqual(@as(usize, 1), result.cursor.offset);
        try std.testing.expectEqual(@as(usize, 2), result.cursor.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.cursor.position.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "leading whitespace: Alarm0001.init stores the given position" {
    const alarm = zkcfg.leadingWhitespaceRecord.Record.Alarm0001.init(zkcfg.parserTypes.Position{
        .lineNumber = 3,
        .columnNumber = 4,
    });
    try std.testing.expectEqual(@as(usize, 3), alarm.alarmPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 4), alarm.alarmPosition.columnNumber);
}
