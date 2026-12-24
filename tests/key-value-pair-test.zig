const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "key value pair: key and value record their content and locations" {
    const testCondition = [10]zkcfg.parserTypes.CodePoint{ 'k', 'e', 'y', ':', ' ', 'v', 'a', 'l', 'u', 'e' };
    const expectedKey = [3]zkcfg.parserTypes.CodePoint{ 'k', 'e', 'y' };
    const expectedValue = [5]zkcfg.parserTypes.CodePoint{ 'v', 'a', 'l', 'u', 'e' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 10, 0, 10, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try testHelpers.expectLocationEqual(0, 0, 0, 2, result.keyValuePair.keyLocation);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try testHelpers.expectPositionEqual(0, 3, result.keyValuePair.separatorPosition);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), result.keyValuePair.space);
        try testHelpers.expectPositionEqual(0, 4, result.keyValuePair.spacePosition);
        try testHelpers.expectCodePointsEqual(&expectedValue, result.keyValuePair.value.items);
        try testHelpers.expectLocationEqual(0, 5, 0, 9, result.keyValuePair.valueLocation);
        try testHelpers.expectLocationEqual(0, 0, 0, 9, result.keyValuePair.keyValuePairLocation);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a one-character key and value record inclusive end positions" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ 'a', ':', ' ', 'b' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 4, 0, 4, null);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.key.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.keyValuePair.keyLocation.beginning);
        try testHelpers.expectPositionEqual(0, 0, result.keyValuePair.keyLocation.end);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.separatorPosition);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), result.keyValuePair.space);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.spacePosition);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.value.items.len);
        try testHelpers.expectPositionEqual(0, 3, result.keyValuePair.valueLocation.beginning);
        try testHelpers.expectPositionEqual(0, 3, result.keyValuePair.valueLocation.end);
        try testHelpers.expectLocationEqual(0, 0, 0, 3, result.keyValuePair.keyValuePairLocation);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: key content can include spaces and tabs" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{ 'a', ' ', 'b', '\t', 'c', ':', ' ', 'd' };
    const expectedKey = [5]zkcfg.parserTypes.CodePoint{ 'a', ' ', 'b', '\t', 'c' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 8, 0, 8, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try testHelpers.expectPositionEqual(0, 4, result.keyValuePair.keyLocation.end);
        try testHelpers.expectPositionEqual(0, 5, result.keyValuePair.separatorPosition);
        try testHelpers.expectPositionEqual(0, 6, result.keyValuePair.spacePosition);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.value.items.len);
        try testHelpers.expectPositionEqual(0, 7, result.keyValuePair.valueLocation.beginning);
        try testHelpers.expectPositionEqual(0, 7, result.keyValuePair.valueLocation.end);
        try testHelpers.expectLocationEqual(0, 0, 0, 7, result.keyValuePair.keyValuePairLocation);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: value content can include spaces, tabs, and colons" {
    const testCondition = [12]zkcfg.parserTypes.CodePoint{
        'k', ':', ' ', 'v', ' ', 'a', ':', 'l', '\t', 'u', ' ', 'e',
    };
    const expectedValue = [9]zkcfg.parserTypes.CodePoint{ 'v', ' ', 'a', ':', 'l', '\t', 'u', ' ', 'e' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 12, 0, 12, null);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.key.items.len);
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.separatorPosition);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.spacePosition);
        try testHelpers.expectCodePointsEqual(&expectedValue, result.keyValuePair.value.items);
        try testHelpers.expectLocationEqual(0, 3, 0, 11, result.keyValuePair.valueLocation);
        try testHelpers.expectLocationEqual(0, 0, 0, 11, result.keyValuePair.keyValuePairLocation);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: an extra space after the colon space is recorded as the value" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ 'a', ':', ' ', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 4, 0, 4, null);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.key.items.len);
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.separatorPosition);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.spacePosition);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.value.items.len);
        for (result.keyValuePair.value.items) |codePoint| {
            try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), codePoint);
        }
        try testHelpers.expectLocationEqual(0, 3, 0, 3, result.keyValuePair.valueLocation);
        try testHelpers.expectLocationEqual(0, 0, 0, 3, result.keyValuePair.keyValuePairLocation);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: an empty key records separator, value, and ALARM-0026" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ ':', ' ', 'v', 'a', 'l', 'u', 'e' };
    const expectedValue = [5]zkcfg.parserTypes.CodePoint{ 'v', 'a', 'l', 'u', 'e' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 7, 0, 7, null);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.key.items.len);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try testHelpers.expectPositionEqual(0, 0, result.keyValuePair.separatorPosition);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), result.keyValuePair.space);
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.spacePosition);
        try testHelpers.expectCodePointsEqual(&expectedValue, result.keyValuePair.value.items);
        try testHelpers.expectLocationEqual(0, 2, 0, 6, result.keyValuePair.valueLocation);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.kvpContent.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.alarms0026.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.keyValuePair.alarms0026.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a colon followed by a space at the end of the line records an empty value" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', ':', ' ' };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'a'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 3, 0, 3, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.separatorPosition);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), result.keyValuePair.space);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.spacePosition);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.kvpContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a colon at the end of the line records key and separator without space" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ 'a', ':' };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'a'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 2, 0, 2, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.separatorPosition);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.kvpContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a colon immediately before a line feed stops at the line feed" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ 'a', ':', '\n', 'b' };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'a'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 2, 0, 2, '\n');
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.kvpContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a colon immediately before a carriage return stops at the carriage return" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ 'a', ':', '\r', 'b' };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'a'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 2, 0, 2, '\r');
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.kvpContent.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a colon and space immediately before a carriage return stops at the carriage return" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ 'a', ':', ' ', '\r' };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'a'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 3, 0, 3, '\r');
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), result.keyValuePair.space);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.kvpContent.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a colon-only line records separator and ALARM-0026" {
    const testCondition = [1]zkcfg.parserTypes.CodePoint{':'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 1, 0, 1, null);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.key.items.len);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try testHelpers.expectPositionEqual(0, 0, result.keyValuePair.separatorPosition);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.alarms0026.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.keyValuePair.alarms0026.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: an empty key with a space at the end of the line records ALARM-0026" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ ':', ' ' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 2, 0, 2, null);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.key.items.len);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ' '), result.keyValuePair.space);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.alarms0026.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.keyValuePair.alarms0026.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0027.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: an empty key followed immediately by non-space records ALARM-0026, ALARM-0027, and kvpContent" {
    const testCondition = [2]zkcfg.parserTypes.CodePoint{ ':', 'b' };
    const expectedKvpContent = [1]zkcfg.parserTypes.CodePoint{'b'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 2, 0, 2, null);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.key.items.len);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try testHelpers.expectCodePointsEqual(&expectedKvpContent, result.keyValuePair.kvpContent.items);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.kvpContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.kvpContentPosition.items[0]);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.alarms0026.items.len);
        try testHelpers.expectPositionEqual(0, 0, result.keyValuePair.alarms0026.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.alarms0027.items.len);
        try testHelpers.expectPositionEqual(0, 1, result.keyValuePair.alarms0027.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}

test "key value pair: a colon followed by non-space records ALARM-0027 and kvpContent" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ 'a', ':', 'b' };
    const expectedKey = [1]zkcfg.parserTypes.CodePoint{'a'};
    const expectedKvpContent = [1]zkcfg.parserTypes.CodePoint{'b'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    if (try zkcfg.keyValuePair.recognizeKeyValuePair(
        arena.allocator(),
        testHelpers.makeTestCursor(&testCondition, 0, 0, 0),
    )) |result| {
        try testHelpers.expectTestCursor(result.cursor, 3, 0, 3, null);
        try testHelpers.expectCodePointsEqual(&expectedKey, result.keyValuePair.key.items);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, ':'), result.keyValuePair.separator);
        try std.testing.expectEqual(@as(zkcfg.parserTypes.CodePoint, 0), result.keyValuePair.space);
        try testHelpers.expectCodePointsEqual(&expectedKvpContent, result.keyValuePair.kvpContent.items);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.kvpContentPosition.items.len);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.kvpContentPosition.items[0]);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.value.items.len);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0026.items.len);
        try std.testing.expectEqual(@as(usize, 1), result.keyValuePair.alarms0027.items.len);
        try testHelpers.expectPositionEqual(0, 2, result.keyValuePair.alarms0027.items[0].alarmPosition);
        try std.testing.expectEqual(@as(usize, 0), result.keyValuePair.alarms0028.items.len);
    } else {
        return error.TestUnexpectedResult;
    }
    arena.deinit();
}
