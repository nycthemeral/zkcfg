const parserTypes = @import("../types/parser-types.zig");

pub fn currentCodePoint(cursor: parserTypes.Cursor) ?parserTypes.CodePoint {
    if (cursor.offset >= cursor.buffer.len) return null;
    return cursor.buffer[cursor.offset];
}

pub fn advanceCodePoint(cursor: parserTypes.Cursor) parserTypes.Cursor {
    if (cursor.offset >= cursor.buffer.len) return cursor;

    return parserTypes.Cursor{
        .buffer = cursor.buffer,
        .position = parserTypes.Position{
            .lineNumber = cursor.position.lineNumber,
            .columnNumber = cursor.position.columnNumber + 1,
        },
        .offset = cursor.offset + 1,
    };
}

pub fn advanceCursorLine(cursor: parserTypes.Cursor) parserTypes.Cursor {
    return parserTypes.Cursor{
        .buffer = cursor.buffer,
        .position = parserTypes.Position{
            .lineNumber = cursor.position.lineNumber + 1,
            .columnNumber = 0,
        },
        .offset = cursor.offset,
    };
}

pub fn advanceNewLine(cursor: parserTypes.Cursor) parserTypes.Cursor {
    if (cursor.offset >= cursor.buffer.len) return cursor;

    return parserTypes.Cursor{
        .buffer = cursor.buffer,
        .position = parserTypes.Position{
            .lineNumber = cursor.position.lineNumber + 1,
            .columnNumber = 0,
        },
        .offset = cursor.offset + 1,
    };
}
