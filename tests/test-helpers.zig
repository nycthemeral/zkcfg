const std = @import("std");
const zkcfg = @import("zkcfg");

pub const PositionedCodePoint = struct {
    lineNumber: usize,
    columnNumber: usize,
    codePoint: zkcfg.parserTypes.CodePoint,
};

pub fn toCodePoints(
    allocator: std.mem.Allocator,
    utf8: []const u8,
) !zkcfg.parserTypes.DocumentBuffer {
    var list: std.ArrayList(zkcfg.parserTypes.CodePoint) = .empty;
    var view = try std.unicode.Utf8View.init(utf8);
    var iter = view.iterator();
    while (iter.nextCodepoint()) |cp| {
        try list.append(allocator, cp);
    }
    return list.items;
}

pub fn makeCursor(
    buffer: zkcfg.parserTypes.DocumentBuffer,
    lineNumber: usize,
    columnNumber: usize,
    offset: usize,
) zkcfg.parserTypes.Cursor {
    return zkcfg.parserTypes.Cursor{
        .buffer = buffer,
        .position = zkcfg.parserTypes.Position{
            .lineNumber = lineNumber,
            .columnNumber = columnNumber,
        },
        .offset = offset,
    };
}

pub fn expectPosition(
    expectedLine: usize,
    expectedColumn: usize,
    actual: zkcfg.parserTypes.Position,
) !void {
    try std.testing.expectEqual(expectedLine, actual.lineNumber);
    try std.testing.expectEqual(expectedColumn, actual.columnNumber);
}

pub fn expectOptionalPosition(
    expectedLine: usize,
    expectedColumn: usize,
    actual: ?zkcfg.parserTypes.Position,
) !void {
    if (actual) |position| {
        try expectPosition(expectedLine, expectedColumn, position);
    } else {
        return error.TestUnexpectedResult;
    }
}

pub fn expectLocation(
    expectedStartLine: usize,
    expectedStartColumn: usize,
    expectedEndLine: usize,
    expectedEndColumn: usize,
    actual: zkcfg.parserTypes.ContentLocation,
) !void {
    try expectPosition(expectedStartLine, expectedStartColumn, actual.beginning);
    try expectPosition(expectedEndLine, expectedEndColumn, actual.end);
}

pub fn expectCodePoints(
    expectedUtf8: []const u8,
    actual: []const zkcfg.parserTypes.CodePoint,
) !void {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const expected = try toCodePoints(arena.allocator(), expectedUtf8);
    try std.testing.expectEqualSlices(zkcfg.parserTypes.CodePoint, expected, actual);
}

pub fn expectCursor(
    cursor: zkcfg.parserTypes.Cursor,
    expectedOffset: usize,
    expectedLine: usize,
    expectedColumn: usize,
    expectedCodePoint: ?zkcfg.parserTypes.CodePoint,
) !void {
    try std.testing.expectEqual(expectedOffset, cursor.offset);
    try expectPosition(expectedLine, expectedColumn, cursor.position);
    try std.testing.expectEqual(expectedCodePoint, zkcfg.cursorOps.currentCodePoint(cursor));
}

pub fn expectByteDeque(
    expected: []const u8,
    actual: zkcfg.decodeTypes.ByteDeque,
) !void {
    var copy = actual;
    try std.testing.expectEqual(expected.len, copy.len);
    for (expected) |byte| {
        try std.testing.expectEqual(@as(?u8, byte), copy.popFront());
    }
    try std.testing.expect(copy.popFront() == null);
}

pub fn expectWordDeque(
    expected: []const u16,
    actual: zkcfg.decodeTypes.WordDeque,
) !void {
    var copy = actual;
    try std.testing.expectEqual(expected.len, copy.len);
    for (expected) |word| {
        try std.testing.expectEqual(@as(?u16, word), copy.popFront());
    }
    try std.testing.expect(copy.popFront() == null);
}

pub fn expectDwordDeque(
    expected: []const u32,
    actual: zkcfg.decodeTypes.PackedDwordDeque,
) !void {
    var copy = actual;
    try std.testing.expectEqual(expected.len, copy.len);
    for (expected) |expectedValue| {
        const packedDword = copy.popFront() orelse return error.TestUnexpectedResult;
        const actualValue: u32 = @bitCast(packedDword);
        try std.testing.expectEqual(expectedValue, actualValue);
    }
    try std.testing.expect(copy.popFront() == null);
}

pub const ExpectedFaultOrigin = struct {
    codePoint: ?zkcfg.parserTypes.CodePoint = null,
    utf8: ?u8 = null,
    utf16: ?u16 = null,
    utf32: ?u32 = null,
    utf16TrailingBytes: ?[]const u8 = null,
    utf32TrailingBytes: ?[]const u8 = null,
};

pub fn expectFaultReplacementOrigins(
    expected: []const ExpectedFaultOrigin,
    actual: zkcfg.decodeTypes.FaultReplacementOriginDeque,
) !void {
    var copy = actual;
    try std.testing.expectEqual(expected.len, copy.len);
    for (expected) |exp| {
        const origin = copy.popFront() orelse return error.TestUnexpectedResult;
        try std.testing.expectEqual(exp.codePoint, origin.codePoint);
        try std.testing.expectEqual(exp.utf8, origin.utf8);
        try std.testing.expectEqual(exp.utf16, origin.utf16);
        if (exp.utf32) |expectedDword| {
            const packedDword = origin.utf32 orelse return error.TestUnexpectedResult;
            const actualDword: u32 = @bitCast(packedDword);
            try std.testing.expectEqual(expectedDword, actualDword);
        } else {
            try std.testing.expect(origin.utf32 == null);
        }
        if (exp.utf16TrailingBytes) |expectedTrailing| {
            const actualTrailing = origin.utf16TrailingBytes orelse return error.TestUnexpectedResult;
            try expectByteDeque(expectedTrailing, actualTrailing);
        } else {
            try std.testing.expect(origin.utf16TrailingBytes == null);
        }
        if (exp.utf32TrailingBytes) |expectedTrailing| {
            const actualTrailing = origin.utf32TrailingBytes orelse return error.TestUnexpectedResult;
            try expectByteDeque(expectedTrailing, actualTrailing);
        } else {
            try std.testing.expect(origin.utf32TrailingBytes == null);
        }
    }
    try std.testing.expect(copy.popFront() == null);
}

pub fn countAlarm(
    alarms: zkcfg.alarmRecord.List,
    id: usize,
) usize {
    var count: usize = 0;
    for (alarms.items) |alarm| {
        if (alarm.id == id) count += 1;
    }
    return count;
}

pub fn expectAlarmIds(
    alarms: zkcfg.alarmRecord.List,
    expectedIds: []const usize,
) !void {
    try std.testing.expectEqual(expectedIds.len, alarms.items.len);
    for (expectedIds) |expectedId| {
        var expectedCount: usize = 0;
        for (expectedIds) |id| {
            if (id == expectedId) expectedCount += 1;
        }
        try std.testing.expectEqual(expectedCount, countAlarm(alarms, expectedId));
    }
}

pub fn findOpeningIndicator(
    record: zkcfg.frontmatter.Record,
) ?zkcfg.openingIndicatorRecord.Record {
    for (record.slots.items) |slot| {
        if (slot.openingIndicator) |opening| {
            if (opening.openingIndicatorSecond != null and opening.openingIndicatorThird != null) {
                return opening;
            }
        }
    }
    return null;
}

pub fn findClosingIndicator(
    record: zkcfg.frontmatter.Record,
) ?zkcfg.closingIndicatorRecord.Record {
    for (record.slots.items) |slot| {
        if (slot.closingIndicator) |closing| {
            if (closing.closingIndicatorSecond != null and closing.closingIndicatorThird != null) {
                return closing;
            }
        }
    }
    return null;
}

pub fn countKeyValuePairs(record: zkcfg.frontmatter.Record) usize {
    var count: usize = 0;
    for (record.slots.items) |slot| {
        if (slot.keyValuePair != null) count += 1;
    }
    return count;
}

pub fn getKeyValuePair(
    record: zkcfg.frontmatter.Record,
    targetIndex: usize,
) ?zkcfg.keyValuePairRecord.Record {
    var index: usize = 0;
    for (record.slots.items) |slot| {
        if (slot.keyValuePair) |pair| {
            if (index == targetIndex) return pair;
            index += 1;
        }
    }
    return null;
}

fn appendIfPresent(
    allocator: std.mem.Allocator,
    entries: *std.ArrayList(PositionedCodePoint),
    position: ?zkcfg.parserTypes.Position,
    codePoint: ?zkcfg.parserTypes.CodePoint,
) !void {
    if (position) |pos| {
        if (codePoint) |cp| {
            try entries.append(allocator, PositionedCodePoint{
                .lineNumber = pos.lineNumber,
                .columnNumber = pos.columnNumber,
                .codePoint = cp,
            });
        }
    }
}

fn lessThanPosition(_: void, lhs: PositionedCodePoint, rhs: PositionedCodePoint) bool {
    if (lhs.lineNumber != rhs.lineNumber) return lhs.lineNumber < rhs.lineNumber;
    return lhs.columnNumber < rhs.columnNumber;
}

fn buildExpectedPositions(
    allocator: std.mem.Allocator,
    buffer: zkcfg.parserTypes.DocumentBuffer,
) ![]PositionedCodePoint {
    var expected: std.ArrayList(PositionedCodePoint) = .empty;
    var line: usize = 0;
    var col: usize = 0;
    var index: usize = 0;
    while (index < buffer.len) {
        const cp = buffer[index];
        try expected.append(allocator, PositionedCodePoint{
            .lineNumber = line,
            .columnNumber = col,
            .codePoint = cp,
        });
        if (cp == '\r') {
            if (index + 1 < buffer.len and buffer[index + 1] == '\n') {
                index += 1;
                col += 1;
                try expected.append(allocator, PositionedCodePoint{
                    .lineNumber = line,
                    .columnNumber = col,
                    .codePoint = '\n',
                });
            }
            line += 1;
            col = 0;
        } else if (cp == '\n') {
            line += 1;
            col = 0;
        } else {
            col += 1;
        }
        index += 1;
    }
    return expected.items;
}

pub fn expectLosslessReconstruction(
    allocator: std.mem.Allocator,
    expected: zkcfg.parserTypes.DocumentBuffer,
    record: zkcfg.frontmatter.Record,
) !void {
    var entries: std.ArrayList(PositionedCodePoint) = .empty;

    for (record.leadingWhitespace.items) |ws| {
        try appendIfPresent(allocator, &entries, ws.spacePosition, ws.space);
        try appendIfPresent(allocator, &entries, ws.tabPosition, ws.tab);
    }
    for (record.lineEndings.items) |le| {
        try appendIfPresent(allocator, &entries, le.carriageReturnPosition, le.carriageReturn);
        try appendIfPresent(allocator, &entries, le.lineFeedPosition, le.lineFeed);
    }
    for (record.precedingLineEndings.items) |ple| {
        try appendIfPresent(allocator, &entries, ple.carriageReturnPosition, ple.carriageReturn);
        try appendIfPresent(allocator, &entries, ple.lineFeedPosition, ple.lineFeed);
    }
    for (record.precedingContent.items) |pc| {
        try appendIfPresent(allocator, &entries, pc.precedingContentPosition, pc.precedingContent);
    }
    for (record.postLineEndings.items) |ple| {
        try appendIfPresent(allocator, &entries, ple.carriageReturnPosition, ple.carriageReturn);
        try appendIfPresent(allocator, &entries, ple.lineFeedPosition, ple.lineFeed);
    }
    for (record.postContent.items) |pc| {
        try appendIfPresent(allocator, &entries, pc.postContentPosition, pc.postContent);
    }

    for (record.slots.items) |slot| {
        if (slot.openingIndicator) |opening| {
            try appendIfPresent(
                allocator,
                &entries,
                opening.openingIndicatorFirstPosition,
                opening.openingIndicatorFirst,
            );
            try appendIfPresent(
                allocator,
                &entries,
                opening.openingIndicatorSecondPosition,
                opening.openingIndicatorSecond,
            );
            try appendIfPresent(
                allocator,
                &entries,
                opening.openingIndicatorThirdPosition,
                opening.openingIndicatorThird,
            );
            for (opening.unexpectedContent.items, opening.unexpectedContentPosition.items) |uc, up| {
                try entries.append(allocator, PositionedCodePoint{
                    .lineNumber = up.unexpectedContentPosition.lineNumber,
                    .columnNumber = up.unexpectedContentPosition.columnNumber,
                    .codePoint = uc.unexpectedContent,
                });
            }
        }
        if (slot.closingIndicator) |closing| {
            try appendIfPresent(
                allocator,
                &entries,
                closing.closingIndicatorFirstPosition,
                closing.closingIndicatorFirst,
            );
            try appendIfPresent(
                allocator,
                &entries,
                closing.closingIndicatorSecondPosition,
                closing.closingIndicatorSecond,
            );
            try appendIfPresent(
                allocator,
                &entries,
                closing.closingIndicatorThirdPosition,
                closing.closingIndicatorThird,
            );
            for (closing.unexpectedContent.items, closing.unexpectedContentPosition.items) |uc, up| {
                try entries.append(allocator, PositionedCodePoint{
                    .lineNumber = up.unexpectedContentPosition.lineNumber,
                    .columnNumber = up.unexpectedContentPosition.columnNumber,
                    .codePoint = uc.unexpectedContent,
                });
            }
        }
        if (slot.keyValuePair) |pair| {
            var keyCol = pair.keyLocation.beginning.columnNumber;
            const keyLine = pair.keyLocation.beginning.lineNumber;
            for (pair.key.items) |cp| {
                try entries.append(allocator, PositionedCodePoint{
                    .lineNumber = keyLine,
                    .columnNumber = keyCol,
                    .codePoint = cp,
                });
                keyCol += 1;
            }
            if (pair.colon) |colon| {
                try entries.append(allocator, PositionedCodePoint{
                    .lineNumber = pair.colonPosition.lineNumber,
                    .columnNumber = pair.colonPosition.columnNumber,
                    .codePoint = colon,
                });
            }
            if (pair.space) |space| {
                try entries.append(allocator, PositionedCodePoint{
                    .lineNumber = pair.spacePosition.lineNumber,
                    .columnNumber = pair.spacePosition.columnNumber,
                    .codePoint = space,
                });
            }
            var valCol = pair.valueLocation.beginning.columnNumber;
            const valLine = pair.valueLocation.beginning.lineNumber;
            for (pair.value.items) |cp| {
                try entries.append(allocator, PositionedCodePoint{
                    .lineNumber = valLine,
                    .columnNumber = valCol,
                    .codePoint = cp,
                });
                valCol += 1;
            }
        }
    }

    const expectedEntries = try buildExpectedPositions(allocator, expected);
    std.mem.sort(PositionedCodePoint, entries.items, {}, lessThanPosition);
    try std.testing.expectEqual(expectedEntries.len, entries.items.len);
    for (expectedEntries, entries.items) |exp, act| {
        try std.testing.expectEqual(exp.lineNumber, act.lineNumber);
        try std.testing.expectEqual(exp.columnNumber, act.columnNumber);
        try std.testing.expectEqual(exp.codePoint, act.codePoint);
    }
}
