const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "key value pair: an empty buffer gives no result" {
    const testCondition = [0]zkcfg.parserTypes.CodePoint{};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "key value pair: the end of the buffer gives no result" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ 'k', ':', ' ', 'v', '\n' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 1, 0, 5),
    )) == null);
    arena.deinit();
}

test "key value pair: a line feed at the cursor gives no result" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'\n'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "key value pair: a carriage return at the cursor gives no result" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{'\r'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    try std.testing.expect((try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) == null);
    arena.deinit();
}

test "key value pair: the recognizer uses the cursor position for all record positions" {
    const testCondition = [6]zkcfg.parserTypes.CodePoint{ 'x', '\n', 'a', ':', ' ', 'b' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 1, 0, 2),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 6, 1, 4, null);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.key.items.len);
        for (result.keyValuePair.key.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'a'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.keyLocation.beginning.lineNumber);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.keyLocation.beginning.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.keyLocation.end.lineNumber);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.keyLocation.end.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.separatorPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.separatorPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.spacePosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), result.keyValuePair.spacePosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.value.items.len);
        for (result.keyValuePair.value.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'b'), codePoint);
        }
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.valueLocation.beginning.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.keyValuePair.valueLocation.beginning.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.valueLocation.end.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.keyValuePair.valueLocation.end.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.keyValuePairLocation.beginning.lineNumber);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.keyValuePairLocation.beginning.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.keyValuePairLocation.end.lineNumber);
        try std.testing.expectEqual(@as(usize, 3), result.keyValuePair.keyValuePairLocation.end.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a non-zero starting column shifts all recorded positions" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ 'a', ':', ' ', 'b' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 2, 5, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 4, 2, 9, null);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.key.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.keyValuePair.keyLocation.beginning.lineNumber);
        try std.testing.expectEqual(@as(usize, 5), result.keyValuePair.keyLocation.beginning.columnNumber);
        try std.testing.expectEqual(@as(usize, 2), result.keyValuePair.keyLocation.end.lineNumber);
        try std.testing.expectEqual(@as(usize, 5), result.keyValuePair.keyLocation.end.columnNumber);
        try std.testing.expectEqual(@as(usize, 2), result.keyValuePair.separatorPosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 6), result.keyValuePair.separatorPosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 2), result.keyValuePair.spacePosition.lineNumber);
        try std.testing.expectEqual(@as(usize, 7), result.keyValuePair.spacePosition.columnNumber);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.value.items.len);
        try std.testing.expectEqual(@as(usize, 2), result.keyValuePair.valueLocation.beginning.lineNumber);
        try std.testing.expectEqual(@as(usize, 8), result.keyValuePair.valueLocation.beginning.columnNumber);
        try std.testing.expectEqual(@as(usize, 2), result.keyValuePair.valueLocation.end.lineNumber);
        try std.testing.expectEqual(@as(usize, 8), result.keyValuePair.valueLocation.end.columnNumber);
        try std.testing.expectEqual(@as(usize, 2), result.keyValuePair.keyValuePairLocation.beginning.lineNumber);
        try std.testing.expectEqual(@as(usize, 5), result.keyValuePair.keyValuePairLocation.beginning.columnNumber);
        try std.testing.expectEqual(@as(usize, 2), result.keyValuePair.keyValuePairLocation.end.lineNumber);
        try std.testing.expectEqual(@as(usize, 8), result.keyValuePair.keyValuePairLocation.end.columnNumber);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: key-only input at a non-zero cursor position records shifted key location" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 2, 5, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 3, 2, 8, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try testHelpers.expectLocationEqual(2, 5, 2, 7, result.keyValuePair.keyLocation);
        try testHelpers.expectLocationEqual(2, 5, 2, 7, result.keyValuePair.keyValuePairLocation);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a colon at the end at a non-zero cursor position records shifted separator position" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ 'a', ':' };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'a'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 2, 5, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 2, 2, 7, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try testHelpers.expectLocationEqual(2, 5, 2, 5, result.keyValuePair.keyLocation);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try testHelpers.expectPositionEqual(2, 6, result.keyValuePair.separatorPosition);
        try testHelpers.expectLocationEqual(2, 5, 2, 6, result.keyValuePair.keyValuePairLocation);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: Record.init starts with empty key and value at the given position" {
    const record = zkcfg.keyValuePairRecord.Record.init(zkcfg.parserTypes.Position{
        .lineNumber = 3,
        .columnNumber = 4,
    });
    try std.testing.expectEqual(@as(usize, 3), record.keyValuePairLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 4), record.keyValuePairLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 3), record.keyValuePairLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 4), record.keyValuePairLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 3), record.keyLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 4), record.keyLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 3), record.keyLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 4), record.keyLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 0), record.key.items.len);
    try std.testing.expectEqual(@as(usize, 3), record.separatorPosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 4), record.separatorPosition.columnNumber);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), record.separator);
    try std.testing.expectEqual(@as(usize, 3), record.spacePosition.lineNumber);
    try std.testing.expectEqual(@as(usize, 4), record.spacePosition.columnNumber);
    try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), record.space);
    try std.testing.expectEqual(@as(usize, 3), record.valueLocation.beginning.lineNumber);
    try std.testing.expectEqual(@as(usize, 4), record.valueLocation.beginning.columnNumber);
    try std.testing.expectEqual(@as(usize, 3), record.valueLocation.end.lineNumber);
    try std.testing.expectEqual(@as(usize, 4), record.valueLocation.end.columnNumber);
    try std.testing.expectEqual(@as(usize, 0), record.value.items.len);
}

test "key value pair: non-newline inputs always advance cursor to a line boundary" {
    const letterInput = [2]zkcfg.parserTypes.CodePoint{ 'a', '\n' };
    const colonInput = [2]zkcfg.parserTypes.CodePoint{ ':', '\r' };
    const spaceInput = [2]zkcfg.parserTypes.CodePoint{ ' ', '\n' };
    const tabInput = [2]zkcfg.parserTypes.CodePoint{ '\t', '\r' };
    const singleEquals = [1]zkcfg.parserTypes.CodePoint{'='};
    const doubleEquals = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '\n' };
    const unicodeInput = [2]zkcfg.parserTypes.CodePoint{ 0x03BB, '\n' };
    const cases = [7]zkcfg.parserTypes.DocumentBuffer{
        &letterInput,
        &colonInput,
        &spaceInput,
        &tabInput,
        &singleEquals,
        &doubleEquals,
        &unicodeInput,
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    for (cases) |buffer| {
        const result = (try zkcfg.keyValuePair.recognizeKeyValuePair(
            arena.allocator(),
            testHelpers.makeTestCursor(buffer, 1, 2, 0),
        )) orelse return error.TestUnexpectedResult;
        try std.testing.expect(result.cursor.offset > 0);
        const stoppedAt = zkcfg.cursorOps.currentCodePoint(result.cursor);
        try std.testing.expect(stoppedAt == null or stoppedAt == '\n' or stoppedAt == '\r');
    }
    arena.deinit();
}
