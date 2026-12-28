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
                .cursor = cursorOps.advanceCodePoint(cursor),
            };
        }
    }

    return null;
}

fn recognizeCarriageReturn(
    carriageReturnPosition: parserTypes.Position,
    carriageReturn: parserTypes.CodePoint,
    scanCursor: parserTypes.Cursor,
) lineEnding.Result {
    if (cursorOps.currentCodePoint(scanCursor) == parserTypes.LineEnding.lineFeed) {
        if (cursorOps.currentCodePoint(scanCursor)) |lineFeed| {
            return lineEnding.Result{
                .lineEnding = lineEnding.Record{
                    .carriageReturnPosition = carriageReturnPosition,
                    .carriageReturn = carriageReturn,
                    .lineFeedPosition = scanCursor.position,
                    .lineFeed = lineFeed,
                },
                .cursor = cursorOps.advanceCodePoint(scanCursor),
            };
        }
    }

    return lineEnding.Result{
        .lineEnding = lineEnding.Record{
            .carriageReturnPosition = carriageReturnPosition,
            .carriageReturn = carriageReturn,
        },
        .cursor = scanCursor,
    };
}
