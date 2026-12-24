const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "key value pair: each additional space after the colon is part of the value" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ 'a', ':', ' ', ' ', 'b' };
    const expectedValue = [2]zkcfg.parserTypes.CodePoint{ ' ', 'b' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 5, 0, 5, null);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.key.items.len);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.separatorPosition);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), result.keyValuePair.space);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.spacePosition);
        try testHelpers.expectCodePointsEqual(&expectedValue, result.keyValuePair.value.items);
        try testHelpers.expectLocationEqual(0, 3, 0, 4, result.keyValuePair.valueLocation);
        try testHelpers.expectLocationEqual(0, 0, 0, 4, result.keyValuePair.keyValuePairLocation);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: key scanning stops at the first colon" {
    const testCondition = [6]zkcfg.parserTypes.CodePoint{ 'a', ':', ' ', 'b', ':', 'c' };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'a'};
    const expectedValue = [3]zkcfg.parserTypes.CodePoint{ 'b', ':', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 6, 0, 6, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.separatorPosition);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.spacePosition);
        try testHelpers.expectCodePointsEqual(&expectedValue, result.keyValuePair.value.items);
        try testHelpers.expectLocationEqual(0, 3, 0, 5, result.keyValuePair.valueLocation);
        try testHelpers.expectLocationEqual(0, 0, 0, 5, result.keyValuePair.keyValuePairLocation);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: key content can begin with leading spaces" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ ' ', 'a', ':', ' ', 'b' };
    const expectedKey = [2]zkcfg.parserTypes.CodePoint{ ' ', 'a' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 5, 0, 5, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try testHelpers.expectLocationEqual(0, 0, 0, 1, result.keyValuePair.keyLocation);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.separatorPosition);
        try testHelpers.expectPositionEqual(0, 3, result.keyValuePair.spacePosition);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.value.items.len);
        try testHelpers.expectPositionEqual(0, 4, result.keyValuePair.valueLocation.beginning);
        try testHelpers.expectPositionEqual(0, 4, result.keyValuePair.valueLocation.end);
        try testHelpers.expectLocationEqual(0, 0, 0, 4, result.keyValuePair.keyValuePairLocation);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a colon followed by tab records ALARM-0028, kvpContent, and value" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ 'a', ':', '\t', 'b' };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'a'};
    const expectedKvpContent = [1]zkcfg.parserTypes.CodePoint{'\t'};
    const expectedValue = [1]zkcfg.parserTypes.CodePoint{'b'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 4, 0, 4, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try testHelpers.expectCodePointsEqual(&expectedKvpContent, result.keyValuePair.kvpContent.items);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.kvpContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.kvpContentPosition.items[0]);
        try testHelpers.expectCodePointsEqual(&expectedValue, result.keyValuePair.value.items);
        try testHelpers.expectLocationEqual(0, 3, 0, 3, result.keyValuePair.valueLocation);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.alarms0028.items.len);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.alarms0028.items[0].alarmPosition);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a line without a colon records key with unset separator" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 3, 0, 3, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try testHelpers.expectLocationEqual(0, 0, 0, 2, result.keyValuePair.keyLocation);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a line without a colon and trailing spaces records key with unset separator" {
    const testCondition = [5]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c', ' ', ' ' };
    const expectedKey = [5]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c', ' ', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 5, 0, 5, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a whitespace-only line records key with unset separator" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ ' ', '\t' };
    const expectedKey = [2]zkcfg.parserTypes.CodePoint{ ' ', '\t' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 2, 0, 2, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a line without a colon stops at a line feed" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c', '\n', 'x', 'y', 'z' };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 3, 0, 3, '\n');
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a line without a colon stops at a carriage return" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c', '\r', 'x', 'y', 'z' };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 3, 0, 3, '\r');
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a line without a colon stops at a carriage return line feed" {
    const testCondition = [6]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c', '\r', '\n', 'x' };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'a', 'b', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 3, 0, 3, '\r');
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: value scanning stops at a line feed" {
    const testCondition = [9]zkcfg.parserTypes.CodePoint{ 'a', ':', ' ', 'b', '\n', 'c', ':', ' ', 'd' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 4, 0, 4, '\n');
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.key.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.value.items.len);
        for (result.keyValuePair.value.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'b'), codePoint);
        }
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.separatorPosition);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.spacePosition);
        try testHelpers.expectLocationEqual(0, 3, 0, 3, result.keyValuePair.valueLocation);
        try testHelpers.expectLocationEqual(0, 0, 0, 3, result.keyValuePair.keyValuePairLocation);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: value scanning stops at a carriage return" {
    const testCondition = [9]zkcfg.parserTypes.CodePoint{ 'a', ':', ' ', 'b', '\r', 'c', ':', ' ', 'd' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 4, 0, 4, '\r');
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.value.items.len);
        for (result.keyValuePair.value.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'b'), codePoint);
        }
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.separatorPosition);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.spacePosition);
        try testHelpers.expectLocationEqual(0, 3, 0, 3, result.keyValuePair.valueLocation);
        try testHelpers.expectLocationEqual(0, 0, 0, 3, result.keyValuePair.keyValuePairLocation);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: value scanning stops at a carriage return line feed" {
    const testCondition = [10]zkcfg.parserTypes.CodePoint{ 'a', ':', ' ', 'b', '\r', '\n', 'c', ':', ' ', 'd' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 4, 0, 4, '\r');
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.value.items.len);
        for (result.keyValuePair.value.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 'b'), codePoint);
        }
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.separatorPosition);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.spacePosition);
        try testHelpers.expectLocationEqual(0, 3, 0, 3, result.keyValuePair.valueLocation);
        try testHelpers.expectLocationEqual(0, 0, 0, 3, result.keyValuePair.keyValuePairLocation);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}
