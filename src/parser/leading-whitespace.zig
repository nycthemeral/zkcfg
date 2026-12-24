//! Leading whitespace recognition for the zkcfg frontmatter format.
const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const leadingWhitespace = @import("../records/leading-whitespace.zig");

// Imports:
// - allocator interface
// - parser types
// - cursor operations
// - frontmatter rules
// - leading whitespace record

// Result shape:
// - No-recognition result: null, with record and cursor unchanged.
// - Recognition result: updated leading whitespace record and cursor.

// recognizeLeadingWhitespace(allocator, record, cursor):

// Recognition:
// 1. Starts scanning at column 0.
// 2. Continues scanning one code point at a time across successive columns.
// 3. While the current code point is space or tab:
//    - Capture the whitespace position in the record.
//    - Append the whitespace code point to the record.
//    - Append alarm 0001 at that position.
//    - Advance the cursor one code point.
// 4. Stops when the current code point is non-whitespace, when the line ends or when the buffer ends.
// 5. Returns the updated record and cursor, or no recognition when the line has
//    no leading whitespace.

// Boundary:
// - This recognizer owns leading whitespace fields.
// - This recognizer records alarm 0001 for each leading whitespace occurrence found.
// - This recognizer runs at the start of every line.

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
