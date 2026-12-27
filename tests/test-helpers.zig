const std = @import("std");
const zkcfg = @import("zkcfg");

pub fn makeTestCursor(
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

pub fn expectCodePointsEqual(
    expected: []const zkcfg.parserTypes.CodePoint,
    actual: []const zkcfg.parserTypes.CodePoint,
) !void {
    try std.testing.expectEqual(expected.len, actual.len);
    for (expected, 0..) |expectedCodePoint, index| {
        try std.testing.expectEqual(expectedCodePoint, actual[index]);
    }
}

pub fn expectPositionEqual(
    expectedLineNumber: usize,
    expectedColumnNumber: usize,
    actual: zkcfg.parserTypes.Position,
) !void {
    try std.testing.expectEqual(expectedLineNumber, actual.lineNumber);
    try std.testing.expectEqual(expectedColumnNumber, actual.columnNumber);
}

pub fn expectOptionalPositionEqual(
    expectedLineNumber: usize,
    expectedColumnNumber: usize,
    actual: ?zkcfg.parserTypes.Position,
) !void {
    if (actual) |position| {
        try expectPositionEqual(expectedLineNumber, expectedColumnNumber, position);
    } else {
        return error.TestUnexpectedResult;
    }
}

pub fn expectLocationEqual(
    expectedBeginningLineNumber: usize,
    expectedBeginningColumnNumber: usize,
    expectedEndLineNumber: usize,
    expectedEndColumnNumber: usize,
    actual: zkcfg.parserTypes.ContentLocation,
) !void {
    try expectPositionEqual(
        expectedBeginningLineNumber,
        expectedBeginningColumnNumber,
        actual.beginning,
    );
    try expectPositionEqual(
        expectedEndLineNumber,
        expectedEndColumnNumber,
        actual.end,
    );
}

pub fn expectTestCursor(
    cursor: zkcfg.parserTypes.Cursor,
    offset: usize,
    lineNumber: usize,
    columnNumber: usize,
    expectedCodePoint: ?zkcfg.parserTypes.CodePoint,
) !void {
    try std.testing.expectEqual(offset, cursor.offset);
    try std.testing.expectEqual(lineNumber, cursor.position.lineNumber);
    try std.testing.expectEqual(columnNumber, cursor.position.columnNumber);
    if (expectedCodePoint) |codePoint| {
        if (zkcfg.cursorOps.currentCodePoint(cursor)) |actualCodePoint| {
            try std.testing.expectEqual(codePoint, actualCodePoint);
        } else {
            return error.TestUnexpectedResult;
        }
    } else {
        try std.testing.expect(zkcfg.cursorOps.currentCodePoint(cursor) == null);
    }
}

pub fn findOpeningIndicator(
    frontmatter: zkcfg.frontmatter.Record,
) ?zkcfg.openingIndicatorRecord.Record {
    for (frontmatter.slots.items) |slot| {
        if (slot.openingIndicator) |opening| return opening;
    }
    return null;
}

pub fn findClosingIndicator(
    frontmatter: zkcfg.frontmatter.Record,
) ?zkcfg.closingIndicatorRecord.Record {
    for (frontmatter.slots.items) |slot| {
        if (slot.closingIndicator) |closing| return closing;
    }
    return null;
}

pub fn countKeyValuePairs(frontmatter: zkcfg.frontmatter.Record) usize {
    var count: usize = 0;
    for (frontmatter.slots.items) |slot| {
        if (slot.keyValuePair != null) count += 1;
    }
    return count;
}

pub fn getKeyValuePair(
    frontmatter: zkcfg.frontmatter.Record,
    targetIndex: usize,
) ?zkcfg.keyValuePairRecord.Record {
    var currentIndex: usize = 0;
    for (frontmatter.slots.items) |slot| {
        if (slot.keyValuePair) |pair| {
            if (currentIndex == targetIndex) return pair;
            currentIndex += 1;
        }
    }
    return null;
}
