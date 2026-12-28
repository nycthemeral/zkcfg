const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const precedingLineEnding = @import("../records/preceding-line-ending.zig");

pub fn recognizePrecedingLineEnding(
    allocator: std.mem.Allocator,
    cursor: parserTypes.Cursor,
) !?precedingLineEnding.Result {
    if (frontmatterTypes.Frontmatter.Rules.beginsDocument and
        frontmatterTypes.Frontmatter.Rules.prohibitsFrontmatterAfterFirstLine)
    {
        if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.carriageReturn) {
            if (cursorOps.currentCodePoint(cursor)) |carriageReturn| {
                var recognizedPrecedingLineEnding: precedingLineEnding.Record =
                    precedingLineEnding.Record.initCarriageReturn(
                        cursor.position,
                        carriageReturn,
                    );
                try recognizedPrecedingLineEnding.alarms0012.append(
                    allocator,
                    precedingLineEnding.Record.Alarm0012{
                        .alarmPosition = cursor.position,
                    },
                );
                return precedingLineEnding.Result{
                    .precedingLineEnding = recognizedPrecedingLineEnding,
                    .cursor = cursorOps.advanceCodePoint(cursor),
                };
            }
        }

        if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.lineFeed) {
            if (cursorOps.currentCodePoint(cursor)) |lineFeed| {
                var recognizedPrecedingLineEnding: precedingLineEnding.Record =
                    precedingLineEnding.Record.initLineFeed(
                        cursor.position,
                        lineFeed,
                    );
                try recognizedPrecedingLineEnding.alarms0012.append(
                    allocator,
                    precedingLineEnding.Record.Alarm0012{
                        .alarmPosition = cursor.position,
                    },
                );
                return precedingLineEnding.Result{
                    .precedingLineEnding = recognizedPrecedingLineEnding,
                    .cursor = cursorOps.advanceCodePoint(cursor),
                };
            }
        }
    }

    return null;
}
