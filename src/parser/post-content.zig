const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const postContentRecord = @import("../records/post-content.zig");

pub fn recognizePostContent(
    allocator: std.mem.Allocator,
    cursor: parserTypes.Cursor,
) !?postContentRecord.Result {
    if (frontmatterTypes.Frontmatter.Rules.endsDocument and
        cursorOps.currentCodePoint(cursor) != parserTypes.LineEnding.lineFeed and
        cursorOps.currentCodePoint(cursor) != parserTypes.LineEnding.carriageReturn)
    {
        if (cursorOps.currentCodePoint(cursor)) |postContent| {
            var recognizedPostContent: postContentRecord.Record =
                postContentRecord.Record.init(cursor.position, postContent);
            try recognizedPostContent.alarms0020.append(
                allocator,
                postContentRecord.Record.Alarm0020{
                    .alarmPosition = cursor.position,
                },
            );
            return postContentRecord.Result{
                .postContent = recognizedPostContent,
                .cursor = cursorOps.advanceCodePoint(cursor),
            };
        }
    }

    return null;
}
