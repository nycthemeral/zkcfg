//! Leading whitespace recognition for the zkcfg frontmatter format.
const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const leadingWhitespace = @import("../records/leading-whitespace.zig");

pub fn recognizeLeadingWhitespace(
    allocator: std.mem.Allocator,
    cursor: parserTypes.Cursor,
) !?leadingWhitespace.Result {
    if (frontmatterTypes.Frontmatter.Rules.prohibitsLeadingWhitespace) {
        if (cursorOps.currentCodePoint(cursor) == parserTypes.Whitespace.space) {
            if (cursorOps.currentCodePoint(cursor)) |space| {
                var recognizedLeadingWhitespace: leadingWhitespace.Record =
                    leadingWhitespace.Record.initSpace(cursor.position, space);
                try recognizedLeadingWhitespace.alarms0001.append(
                    allocator,
                    leadingWhitespace.Record.Alarm0001{
                        .alarmPosition = cursor.position,
                    },
                );
                return leadingWhitespace.Result{
                    .leadingWhitespace = recognizedLeadingWhitespace,
                    .cursor = cursorOps.advanceCodePoint(cursor),
                };
            }
        }

        if (cursorOps.currentCodePoint(cursor) == parserTypes.Whitespace.tab) {
            if (cursorOps.currentCodePoint(cursor)) |tab| {
                var recognizedLeadingWhitespace: leadingWhitespace.Record =
                    leadingWhitespace.Record.initTab(cursor.position, tab);
                try recognizedLeadingWhitespace.alarms0001.append(
                    allocator,
                    leadingWhitespace.Record.Alarm0001{
                        .alarmPosition = cursor.position,
                    },
                );
                return leadingWhitespace.Result{
                    .leadingWhitespace = recognizedLeadingWhitespace,
                    .cursor = cursorOps.advanceCodePoint(cursor),
                };
            }
        }
    }

    return null;
}
