const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const postLineEnding = @import("../records/post-line-ending.zig");

pub fn recognizePostLineEnding(
    allocator: std.mem.Allocator,
    cursor: parserTypes.Cursor,
) !?postLineEnding.Result {
    if (frontmatterTypes.Frontmatter.Rules.endsDocument) {
        if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.carriageReturn) {
            if (cursorOps.currentCodePoint(cursor)) |carriageReturn| {
                var scanCursor: parserTypes.Cursor = cursorOps.advanceCodePoint(cursor);
                var recognizedPostLineEnding: postLineEnding.Record =
                    postLineEnding.Record.initCarriageReturn(
                        cursor.position,
                        carriageReturn,
                    );
                try recognizedPostLineEnding.alarms0020.append(
                    allocator,
                    postLineEnding.Record.Alarm0020{
                        .alarmPosition = cursor.position,
                    },
                );
                if (cursorOps.currentCodePoint(scanCursor) == parserTypes.LineEnding.lineFeed) {
                    if (cursorOps.currentCodePoint(scanCursor)) |lineFeed| {
                        recognizedPostLineEnding.lineFeedPosition = scanCursor.position;
                        recognizedPostLineEnding.lineFeed = lineFeed;
                        scanCursor = cursorOps.advanceCodePoint(scanCursor);
                    }
                }
                return postLineEnding.Result{
                    .postLineEnding = recognizedPostLineEnding,
                    .cursor = scanCursor,
                };
            }
        }

        if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.lineFeed) {
            if (cursorOps.currentCodePoint(cursor)) |lineFeed| {
                var recognizedPostLineEnding: postLineEnding.Record =
                    postLineEnding.Record.initLineFeed(
                        cursor.position,
                        lineFeed,
                    );
                try recognizedPostLineEnding.alarms0020.append(
                    allocator,
                    postLineEnding.Record.Alarm0020{
                        .alarmPosition = cursor.position,
                    },
                );
                return postLineEnding.Result{
                    .postLineEnding = recognizedPostLineEnding,
                    .cursor = cursorOps.advanceCodePoint(cursor),
                };
            }
        }
    }

    return null;
}
