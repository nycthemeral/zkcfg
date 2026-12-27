const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const lineEnding = @import("../records/line-ending.zig");

pub fn recognizeLineEnding(
    allocator: std.mem.Allocator,
    lineEndings: std.ArrayList(lineEnding.Record),
    cursor: parserTypes.Cursor,
) !?lineEnding.Result {
    if (cursorOps.currentCodePoint(cursor) != parserTypes.LineEnding.carriageReturn and
        cursorOps.currentCodePoint(cursor) != parserTypes.LineEnding.lineFeed)
    {
        return null;
    }

    var scanCursor: parserTypes.Cursor = cursor;
    var recognizedLineEndings: std.ArrayList(lineEnding.Record) = lineEndings;
    var recognizedLineEnding: lineEnding.Record = lineEnding.Record.init(cursor.position);

    if (cursorOps.currentCodePoint(scanCursor) == parserTypes.LineEnding.carriageReturn) {
        if (cursorOps.currentCodePoint(scanCursor)) |carriageReturn| {
            recognizedLineEnding.carriageReturnPosition = scanCursor.position;
            recognizedLineEnding.carriageReturn = carriageReturn;
            scanCursor = cursorOps.advanceCarriageReturn(scanCursor);
        }

        if (cursorOps.currentCodePoint(scanCursor) == parserTypes.LineEnding.lineFeed) {
            if (cursorOps.currentCodePoint(scanCursor)) |lineFeed| {
                recognizedLineEnding.lineFeedPosition = scanCursor.position;
                recognizedLineEnding.lineFeed = lineFeed;
                scanCursor = cursorOps.advanceLineFeed(scanCursor);
            }
        } else {
            scanCursor = cursorOps.beginNextLine(scanCursor);
        }
    } else {
        if (cursorOps.currentCodePoint(scanCursor) == parserTypes.LineEnding.lineFeed) {
            if (cursorOps.currentCodePoint(scanCursor)) |lineFeed| {
                recognizedLineEnding.lineFeedPosition = scanCursor.position;
                recognizedLineEnding.lineFeed = lineFeed;
                scanCursor = cursorOps.advanceLineFeed(scanCursor);
            }
        }
    }

    try recognizedLineEndings.append(allocator, recognizedLineEnding);

    return lineEnding.Result{
        .lineEndings = recognizedLineEndings,
        .cursor = scanCursor,
    };
}
