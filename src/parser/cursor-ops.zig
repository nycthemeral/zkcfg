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

pub fn advanceLine(cursor: parserTypes.Cursor) parserTypes.Cursor {
    if (cursor.offset >= cursor.buffer.len) return cursor;

    if (cursor.buffer[cursor.offset] == parserTypes.LineEnding.carriageReturn) {
        if (cursor.offset + 1 < cursor.buffer.len and
            cursor.buffer[cursor.offset + 1] == parserTypes.LineEnding.lineFeed)
        {
            return parserTypes.Cursor{
                .buffer = cursor.buffer,
                .offset = cursor.offset + 2,
                .position = parserTypes.Position{
                    .lineNumber = cursor.position.lineNumber + 1,
                    .columnNumber = 0,
                },
            };
        }

        return parserTypes.Cursor{
            .buffer = cursor.buffer,
            .offset = cursor.offset + 1,
            .position = parserTypes.Position{
                .lineNumber = cursor.position.lineNumber + 1,
                .columnNumber = 0,
            },
        };
    }

    if (cursor.buffer[cursor.offset] == parserTypes.LineEnding.lineFeed) {
        return parserTypes.Cursor{
            .buffer = cursor.buffer,
            .offset = cursor.offset + 1,
            .position = parserTypes.Position{
                .lineNumber = cursor.position.lineNumber + 1,
                .columnNumber = 0,
            },
        };
    }

    return cursor;
}
