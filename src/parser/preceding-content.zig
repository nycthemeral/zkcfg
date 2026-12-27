const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const precedingContent = @import("../records/preceding-content.zig");

pub fn recognizePrecedingContent(
    allocator: std.mem.Allocator,
    cursor: parserTypes.Cursor,
) !?precedingContent.Result {
    if (frontmatterTypes.Frontmatter.Rules.beginsDocument and
        cursorOps.currentCodePoint(cursor) != parserTypes.LineEnding.lineFeed and
        cursorOps.currentCodePoint(cursor) != parserTypes.LineEnding.carriageReturn)
    {
        if (cursorOps.currentCodePoint(cursor)) |precedingCodePoint| {
            var recognizedPrecedingContent: precedingContent.Record =
                precedingContent.Record{
                    .precedingContentPosition = cursor.position,
                    .precedingContent = precedingCodePoint,
                };
            try recognizedPrecedingContent.alarms0011.append(
                allocator,
                precedingContent.Record.Alarm0011{
                    .alarmPosition = cursor.position,
                },
            );
            return precedingContent.Result{
                .precedingContent = recognizedPrecedingContent,
                .cursor = cursorOps.advanceCodePoint(cursor),
            };
        }
    }

    return null;
}
