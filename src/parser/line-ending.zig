const parserTypes = @import("../types/parser-types.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const lineEnding = @import("../records/line-ending.zig");

pub fn recognizeLineEnding(
    cursor: parserTypes.Cursor,
) ?lineEnding.Result {
    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.carriageReturn) {
        if (cursorOps.currentCodePoint(cursor)) |carriageReturn| {
            return lineEnding.Result{
                .lineEnding = lineEnding.Record{
                    .carriageReturnPosition = cursor.position,
                    .carriageReturn = carriageReturn,
                },
                .cursor = cursorOps.advanceCodePoint(cursor),
            };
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
