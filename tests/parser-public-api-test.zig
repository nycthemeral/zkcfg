const std = @import("std");
const zkcfg = @import("zkcfg");

const representativeDocument = [32]zkcfg.parserTypes.CodePoint{
    '\t', '=', '=',  '=',    ' ',  'o',
    'p',  'e', 'n',  '\n',   'k',  'e',
    'y',  ':', ' ',  'v',    'a',  'l',
    'u',  'e', '\t', 0x03BB, '\n', '=',
    '=',  '=', ' ',  'c',    'l',  'o',
    's',  'e',
};

fn expectPositionEqual(
    expected: zkcfg.parserTypes.Position,
    actual: zkcfg.parserTypes.Position,
) !void {
    try std.testing.expectEqual(expected.lineNumber, actual.lineNumber);
    try std.testing.expectEqual(expected.columnNumber, actual.columnNumber);
}

fn expectOptionalPositionEqual(
    expected: ?zkcfg.parserTypes.Position,
    actual: ?zkcfg.parserTypes.Position,
) !void {
    if (expected) |expectedPosition| {
        if (actual) |actualPosition| {
            try expectPositionEqual(expectedPosition, actualPosition);
        } else {
            return error.TestUnexpectedResult;
        }
    } else {
        try std.testing.expect(actual == null);
    }
}

fn expectLocationEqual(
    expected: zkcfg.parserTypes.ContentLocation,
    actual: zkcfg.parserTypes.ContentLocation,
) !void {
    try expectPositionEqual(expected.beginning, actual.beginning);
    try expectPositionEqual(expected.end, actual.end);
}

fn expectCodePointListsEqual(
    expected: []const zkcfg.parserTypes.CodePoint,
    actual: []const zkcfg.parserTypes.CodePoint,
) !void {
    try std.testing.expectEqual(expected.len, actual.len);
    for (expected, 0..) |codePoint, index| {
        try std.testing.expectEqual(codePoint, actual[index]);
    }
}

fn expectPositionListsEqual(
    expected: []const zkcfg.parserTypes.Position,
    actual: []const zkcfg.parserTypes.Position,
) !void {
    try std.testing.expectEqual(expected.len, actual.len);
    for (expected, 0..) |position, index| {
        try expectPositionEqual(position, actual[index]);
    }
}

fn expectOpeningIndicatorEqual(
    expected: zkcfg.openingIndicatorRecord.Record,
    actual: zkcfg.openingIndicatorRecord.Record,
) !void {
    try expectPositionEqual(expected.openingIndicatorFirstPosition, actual.openingIndicatorFirstPosition);
    try std.testing.expectEqual(expected.openingIndicatorFirst, actual.openingIndicatorFirst);
    try expectPositionEqual(expected.openingIndicatorSecondPosition, actual.openingIndicatorSecondPosition);
    try std.testing.expectEqual(expected.openingIndicatorSecond, actual.openingIndicatorSecond);
    try expectPositionEqual(expected.openingIndicatorThirdPosition, actual.openingIndicatorThirdPosition);
    try std.testing.expectEqual(expected.openingIndicatorThird, actual.openingIndicatorThird);
    try expectCodePointListsEqual(
        expected.openingIndicatorContent.items,
        actual.openingIndicatorContent.items,
    );
    try expectPositionListsEqual(
        expected.openingIndicatorContentPosition.items,
        actual.openingIndicatorContentPosition.items,
    );
    try std.testing.expectEqual(expected.alarms0021.items.len, actual.alarms0021.items.len);
    for (expected.alarms0021.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0021.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0022.items.len, actual.alarms0022.items.len);
    for (expected.alarms0022.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0022.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0023.items.len, actual.alarms0023.items.len);
    for (expected.alarms0023.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0023.items[index].alarmPosition);
    }
}

fn expectClosingIndicatorEqual(
    expected: zkcfg.closingIndicatorRecord.Record,
    actual: zkcfg.closingIndicatorRecord.Record,
) !void {
    try expectPositionEqual(expected.closingIndicatorFirstPosition, actual.closingIndicatorFirstPosition);
    try std.testing.expectEqual(expected.closingIndicatorFirst, actual.closingIndicatorFirst);
    try expectPositionEqual(expected.closingIndicatorSecondPosition, actual.closingIndicatorSecondPosition);
    try std.testing.expectEqual(expected.closingIndicatorSecond, actual.closingIndicatorSecond);
    try expectPositionEqual(expected.closingIndicatorThirdPosition, actual.closingIndicatorThirdPosition);
    try std.testing.expectEqual(expected.closingIndicatorThird, actual.closingIndicatorThird);
    try expectCodePointListsEqual(
        expected.closingIndicatorContent.items,
        actual.closingIndicatorContent.items,
    );
    try expectPositionListsEqual(
        expected.closingIndicatorContentPosition.items,
        actual.closingIndicatorContentPosition.items,
    );
    try std.testing.expectEqual(expected.alarms0013.items.len, actual.alarms0013.items.len);
    for (expected.alarms0013.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0013.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0018.items.len, actual.alarms0018.items.len);
    for (expected.alarms0018.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0018.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0019.items.len, actual.alarms0019.items.len);
    for (expected.alarms0019.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0019.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0020.items.len, actual.alarms0020.items.len);
    for (expected.alarms0020.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0020.items[index].alarmPosition);
    }
}

fn expectKeyValuePairEqual(
    expected: zkcfg.keyValuePairRecord.Record,
    actual: zkcfg.keyValuePairRecord.Record,
) !void {
    try expectLocationEqual(expected.keyValuePairLocation, actual.keyValuePairLocation);
    try expectLocationEqual(expected.keyLocation, actual.keyLocation);
    try expectCodePointListsEqual(expected.key.items, actual.key.items);
    try expectPositionEqual(expected.colonPosition, actual.colonPosition);
    try std.testing.expectEqual(expected.colon, actual.colon);
    try expectPositionEqual(expected.spacePosition, actual.spacePosition);
    try std.testing.expectEqual(expected.space, actual.space);
    try expectLocationEqual(expected.valueLocation, actual.valueLocation);
    try expectCodePointListsEqual(expected.value.items, actual.value.items);
    try expectCodePointListsEqual(expected.kvpContent.items, actual.kvpContent.items);
    try expectPositionListsEqual(expected.kvpContentPosition.items, actual.kvpContentPosition.items);
    try std.testing.expectEqual(expected.alarms0026.items.len, actual.alarms0026.items.len);
    for (expected.alarms0026.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0026.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0027.items.len, actual.alarms0027.items.len);
    for (expected.alarms0027.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0027.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0028.items.len, actual.alarms0028.items.len);
    for (expected.alarms0028.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0028.items[index].alarmPosition);
    }
}

fn expectSlotEqual(
    expected: zkcfg.parserTypes.ZkcfgRecord,
    actual: zkcfg.parserTypes.ZkcfgRecord,
) !void {
    try std.testing.expectEqual(expected.slotChain.slots, actual.slotChain.slots);
    if (expected.openingIndicator) |expectedOpening| {
        if (actual.openingIndicator) |actualOpening| {
            try expectOpeningIndicatorEqual(expectedOpening, actualOpening);
        } else {
            return error.TestUnexpectedResult;
        }
    } else {
        try std.testing.expect(actual.openingIndicator == null);
    }
    if (expected.keyValuePair) |expectedPair| {
        if (actual.keyValuePair) |actualPair| {
            try expectKeyValuePairEqual(expectedPair, actualPair);
        } else {
            return error.TestUnexpectedResult;
        }
    } else {
        try std.testing.expect(actual.keyValuePair == null);
    }
    if (expected.closingIndicator) |expectedClosing| {
        if (actual.closingIndicator) |actualClosing| {
            try expectClosingIndicatorEqual(expectedClosing, actualClosing);
        } else {
            return error.TestUnexpectedResult;
        }
    } else {
        try std.testing.expect(actual.closingIndicator == null);
    }
}

fn expectFrontmatterEqual(
    expected: zkcfg.frontmatter.Record,
    actual: zkcfg.frontmatter.Record,
) !void {
    try expectPositionEqual(expected.bufferStart, actual.bufferStart);
    try expectPositionEqual(expected.bufferEnd, actual.bufferEnd);
    try std.testing.expectEqual(expected.leadingWhitespace.items.len, actual.leadingWhitespace.items.len);
    for (expected.leadingWhitespace.items, 0..) |record, index| {
        const actualRecord = actual.leadingWhitespace.items[index];
        try expectPositionEqual(record.leadingWhitespacePosition, actualRecord.leadingWhitespacePosition);
        try std.testing.expectEqual(record.leadingWhitespace, actualRecord.leadingWhitespace);
        try expectPositionEqual(record.alarm0001.alarmPosition, actualRecord.alarm0001.alarmPosition);
    }
    try std.testing.expectEqual(expected.lineEndings.items.len, actual.lineEndings.items.len);
    for (expected.lineEndings.items, 0..) |record, index| {
        const actualRecord = actual.lineEndings.items[index];
        try expectOptionalPositionEqual(record.carriageReturnPosition, actualRecord.carriageReturnPosition);
        try std.testing.expectEqual(record.carriageReturn, actualRecord.carriageReturn);
        try expectOptionalPositionEqual(record.lineFeedPosition, actualRecord.lineFeedPosition);
        try std.testing.expectEqual(record.lineFeed, actualRecord.lineFeed);
    }
    try std.testing.expectEqual(expected.slots.items.len, actual.slots.items.len);
    for (expected.slots.items, 0..) |slot, index| {
        try expectSlotEqual(slot, actual.slots.items[index]);
    }
    try std.testing.expectEqual(expected.alarms0011.items.len, actual.alarms0011.items.len);
    for (expected.alarms0011.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0011.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0012.items.len, actual.alarms0012.items.len);
    for (expected.alarms0012.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0012.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0016.items.len, actual.alarms0016.items.len);
    for (expected.alarms0016.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0016.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0017.items.len, actual.alarms0017.items.len);
    for (expected.alarms0017.items, 0..) |alarm, index| {
        try expectLocationEqual(alarm.alarmLocation, actual.alarms0017.items[index].alarmLocation);
    }
    try std.testing.expectEqual(expected.alarms0024.items.len, actual.alarms0024.items.len);
    for (expected.alarms0024.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0024.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0025.items.len, actual.alarms0025.items.len);
    for (expected.alarms0025.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0025.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0029.items.len, actual.alarms0029.items.len);
    for (expected.alarms0029.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0029.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms0030.items.len, actual.alarms0030.items.len);
    for (expected.alarms0030.items, 0..) |alarm, index| {
        try expectPositionEqual(alarm.alarmPosition, actual.alarms0030.items[index].alarmPosition);
    }
    try std.testing.expectEqual(expected.alarms.items.len, actual.alarms.items.len);
    for (expected.alarms.items, 0..) |alarm, index| {
        const actualAlarm = actual.alarms.items[index];
        try std.testing.expectEqual(alarm.id, actualAlarm.id);
        try expectLocationEqual(alarm.location, actualAlarm.location);
        try std.testing.expectEqualStrings(alarm.condition, actualAlarm.condition);
        try std.testing.expectEqualStrings(alarm.cause, actualAlarm.cause);
    }
}

test "parser: repeated scans of the same buffer produce identical records" {
    var firstArena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const firstRecord = try zkcfg.parser.zkSourceScan(firstArena.allocator(), &representativeDocument);
    var secondArena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const secondRecord = try zkcfg.parser.zkSourceScan(secondArena.allocator(), &representativeDocument);
    try expectFrontmatterEqual(firstRecord, secondRecord);
    firstArena.deinit();
    secondArena.deinit();
}

test "parser: parseSource matches zkSourceScan on the same document" {
    var scanArena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer scanArena.deinit();
    const scannedRecord = try zkcfg.parser.zkSourceScan(scanArena.allocator(), &representativeDocument);

    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.writeFile(std.testing.io, .{
        .sub_path = "representative.zkcfg",
        .data = "\t=== open\nkey: value\t\xCE\xBB\n=== close",
    });

    var parseArena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer parseArena.deinit();
    const filePath = try std.fmt.allocPrint(
        parseArena.allocator(),
        ".zig-cache/tmp/{s}/representative.zkcfg",
        .{tmp.sub_path},
    );
    const parsedResult = try zkcfg.parseSource(
        parseArena.allocator(),
        std.testing.io,
        filePath,
    );
    try expectFrontmatterEqual(scannedRecord, parsedResult.frontmatter);
    try std.testing.expect(parsedResult.byteOrderMark == null);
    try std.testing.expectEqual(@as(usize, 0), parsedResult.utf8Faults.len);
    try std.testing.expectEqual(@as(usize, 0), parsedResult.utf16Faults.len);
    try std.testing.expectEqual(@as(usize, 0), parsedResult.utf32Faults.len);
    try std.testing.expect(parsedResult.trailingBytes == null);
}

test "parser: parseSource preserves byteOrderMark and decode faults" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.writeFile(std.testing.io, .{
        .sub_path = "faulty.zkcfg",
        .data = "\xEF\xBB\xBF===\nkey: \xFF\n===",
    });

    var parseArena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer parseArena.deinit();
    const filePath = try std.fmt.allocPrint(
        parseArena.allocator(),
        ".zig-cache/tmp/{s}/faulty.zkcfg",
        .{tmp.sub_path},
    );
    var parsedResult = try zkcfg.parseSource(
        parseArena.allocator(),
        std.testing.io,
        filePath,
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        parsedResult.byteOrderMark.?,
    );
    try std.testing.expectEqual(@as(usize, 1), parsedResult.utf8Faults.len);
    try std.testing.expectEqual(@as(u8, 0xFF), parsedResult.utf8Faults.popFront().?);
    try std.testing.expectEqual(@as(usize, 0), parsedResult.utf16Faults.len);
    try std.testing.expectEqual(@as(usize, 0), parsedResult.utf32Faults.len);
    try std.testing.expect(parsedResult.trailingBytes == null);
    try std.testing.expectEqual(@as(usize, 0), parsedResult.frontmatter.alarms.items.len);
}
