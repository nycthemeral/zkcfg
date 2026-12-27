//! Leading whitespace recognition for the zkcfg frontmatter format.
const parserTypes = @import("../types/parser-types.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const leadingWhitespace = @import("../records/leading-whitespace.zig");

pub fn recognizeLeadingWhitespace(
    cursor: parserTypes.Cursor,
) ?leadingWhitespace.Result {
    if (frontmatterTypes.Frontmatter.Rules.prohibitsLeadingWhitespace and
        (cursorOps.currentCodePoint(cursor) == parserTypes.Whitespace.space or
            cursorOps.currentCodePoint(cursor) == parserTypes.Whitespace.tab))
    {
        if (cursorOps.currentCodePoint(cursor)) |whitespace| {
            return leadingWhitespace.Result{
                .leadingWhitespace = leadingWhitespace.Record{
                    .leadingWhitespacePosition = cursor.position,
                    .leadingWhitespace = whitespace,
                    .alarm0001 = leadingWhitespace.Record.Alarm0001{
                        .alarmPosition = cursor.position,
                    },
                },
                .cursor = cursorOps.advanceCodePoint(cursor),
            };
        }
    }

    return null;
}
