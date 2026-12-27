const parserTypes = @import("../types/parser-types.zig");

pub fn currentCodePoint(cursor: parserTypes.Cursor) ?parserTypes.CodePoint {
    if (cursor.offset >= cursor.buffer.len) return null;
    return cursor.buffer[cursor.offset];
}

pub fn advanceCodePoint(cursor: parserTypes.Cursor) parserTypes.Cursor {
    if (cursor.offset >= cursor.buffer.len) return cursor;

    if (cursor.buffer[cursor.offset] == parserTypes.LineEnding.lineFeed or
        cursor.buffer[cursor.offset] == parserTypes.LineEnding.carriageReturn)
    {
        return cursor;
    }

    return parserTypes.Cursor{
        .buffer = cursor.buffer,
        .position = parserTypes.Position{
            .lineNumber = cursor.position.lineNumber,
            .columnNumber = cursor.position.columnNumber + 1,
        },
        .offset = cursor.offset + 1,
    };
}

pub fn advanceCarriageReturn(cursor: parserTypes.Cursor) parserTypes.Cursor {
    if (cursor.offset >= cursor.buffer.len) return cursor;

    if (cursor.buffer[cursor.offset] == parserTypes.LineEnding.carriageReturn) {
        return parserTypes.Cursor{
            .buffer = cursor.buffer,
            .position = parserTypes.Position{
                .lineNumber = cursor.position.lineNumber,
                .columnNumber = cursor.position.columnNumber + 1,
            },
            .offset = cursor.offset + 1,
        };
    }

    return cursor;
}

pub fn advanceLineFeed(cursor: parserTypes.Cursor) parserTypes.Cursor {
    if (cursor.offset >= cursor.buffer.len) return cursor;

    if (cursor.buffer[cursor.offset] == parserTypes.LineEnding.lineFeed) {
        return parserTypes.Cursor{
            .buffer = cursor.buffer,
            .position = parserTypes.Position{
                .lineNumber = cursor.position.lineNumber + 1,
                .columnNumber = 0,
            },
            .offset = cursor.offset + 1,
        };
    }

    return cursor;
}

pub fn beginNextLine(cursor: parserTypes.Cursor) parserTypes.Cursor {
    return parserTypes.Cursor{
        .buffer = cursor.buffer,
        .position = parserTypes.Position{
            .lineNumber = cursor.position.lineNumber + 1,
            .columnNumber = 0,
        },
        .offset = cursor.offset,
    };
}

pub fn advanceLine(cursor: parserTypes.Cursor) parserTypes.Cursor {
    if (cursor.offset >= cursor.buffer.len) return cursor;

    if (cursor.buffer[cursor.offset] == parserTypes.LineEnding.carriageReturn) {
        var scanCursor: parserTypes.Cursor = advanceCarriageReturn(cursor);
        if (currentCodePoint(scanCursor) == parserTypes.LineEnding.lineFeed) {
            scanCursor = advanceLineFeed(scanCursor);
        } else {
            scanCursor = beginNextLine(scanCursor);
        }

        return scanCursor;
    }

    if (cursor.buffer[cursor.offset] == parserTypes.LineEnding.lineFeed) {
        return advanceLineFeed(cursor);
    }

    return cursor;
}
