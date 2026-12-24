//! Leading whitespace recognition for the zkcfg frontmatter format.
const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const leadingWhitespace = @import("../records/leading-whitespace.zig");

pub fn recognizeLeadingWhitespace(
    allocator: std.mem.Allocator,
    record: std.ArrayList(leadingWhitespace.Record),
    cursor: parserTypes.Cursor,
) !?leadingWhitespace.Result {
    if (cursor.position.columnNumber != 0) return null;

    var scanCursor: parserTypes.Cursor = cursor;
    var recognizedLeadingWhitespace: std.ArrayList(leadingWhitespace.Record) = record;

    while (frontmatterTypes.Frontmatter.Rules.prohibitsLeadingWhitespace and
        (cursorOps.currentCodePoint(scanCursor) == parserTypes.Whitespace.space or
            cursorOps.currentCodePoint(scanCursor) == parserTypes.Whitespace.tab))
    {
        if (cursorOps.currentCodePoint(scanCursor)) |whitespace| {
            try recognizedLeadingWhitespace.append(
                allocator,
                leadingWhitespace.Record{
                    .leadingWhitespacePosition = scanCursor.position,
                    .leadingWhitespace = whitespace,
                    .alarm0001 = leadingWhitespace.Record.Alarm0001{
                        .alarmPosition = scanCursor.position,
                    },
                },
            );
        }

        scanCursor = cursorOps.advanceCodePoint(scanCursor);
    }

    if (scanCursor.offset == cursor.offset) return null;

    return leadingWhitespace.Result{
        .leadingWhitespace = recognizedLeadingWhitespace,
        .cursor = scanCursor,
    };
}
