const parserTypes = @import("../types/parser-types.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const lineEnding = @import("../records/line-ending.zig");

pub fn recognizeLineEnding(
    cursor: parserTypes.Cursor,
) ?lineEnding.Result {
    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.carriageReturn) {
        if (cursorOps.currentCodePoint(cursor)) |carriageReturn| {
            return recognizeCarriageReturn(
                cursor.position,
                carriageReturn,
                cursorOps.advanceCodePoint(cursor),
            );
        }
    }

    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.lineFeed) {
        if (cursorOps.currentCodePoint(cursor)) |lineFeed| {
            return lineEnding.Result{
                .lineEnding = lineEnding.Record{
                    .lineFeedPosition = cursor.position,
                    .lineFeed = lineFeed,
                },
                .cursor = cursorOps.advanceNewLine(cursor),
            };
        }
    }

    return null;
}

fn recognizeCarriageReturn(
    carriageReturnPosition: parserTypes.Position,
    carriageReturn: parserTypes.CodePoint,
    cursor: parserTypes.Cursor,
) lineEnding.Result {
    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.lineFeed) {
        if (cursorOps.currentCodePoint(cursor)) |lineFeed| {
            return lineEnding.Result{
                .lineEnding = lineEnding.Record{
                    .carriageReturnPosition = carriageReturnPosition,
                    .carriageReturn = carriageReturn,
                    .lineFeedPosition = cursor.position,
                    .lineFeed = lineFeed,
                },
                .cursor = cursorOps.advanceNewLine(cursor),
            };
        }
    }

    return lineEnding.Result{
        .lineEnding = lineEnding.Record{
            .carriageReturnPosition = carriageReturnPosition,
            .carriageReturn = carriageReturn,
        },
        .cursor = cursorOps.advanceCursorLine(cursor),
    };
}
