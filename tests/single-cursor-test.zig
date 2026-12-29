//! Tests for the sequential scanning and single forward cursor principles
//! described in design.md.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");

test "cursor: empty buffer yields null and advancing stays at EOF" {
    const buffer = [_]zkcfg.parserTypes.CodePoint{};
    const cursor = h.makeCursor(&buffer, 0, 0, 0);
    try h.expectCursor(cursor, 0, 0, 0, null);

    const advanced = zkcfg.cursorOps.advanceCodePoint(cursor);
    try h.expectCursor(advanced, 0, 0, 0, null);
}

test "cursor: reads Unicode code points strictly forward one at a time" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "a\xC3\xA9\xF0\x9F\x98\x80");
    var cursor = h.makeCursor(buffer, 0, 0, 0);

    try h.expectCursor(cursor, 0, 0, 0, 'a');
    cursor = zkcfg.cursorOps.advanceCodePoint(cursor);
    try h.expectCursor(cursor, 1, 0, 1, 0x00E9);
    cursor = zkcfg.cursorOps.advanceCodePoint(cursor);
    try h.expectCursor(cursor, 2, 0, 2, 0x1F600);
    cursor = zkcfg.cursorOps.advanceCodePoint(cursor);
    try h.expectCursor(cursor, 3, 0, 3, null);
}

test "cursor: advancing to the next line resets column without moving offset" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const buffer = try h.toCodePoints(arena.allocator(), "a\nb");
    var cursor = h.makeCursor(buffer, 0, 0, 0);

    cursor = zkcfg.cursorOps.advanceCodePoint(cursor);
    cursor = zkcfg.cursorOps.advanceCodePoint(cursor);
    try h.expectCursor(cursor, 2, 0, 2, 'b');

    cursor = zkcfg.cursorOps.advanceCursorLine(cursor);
    try h.expectCursor(cursor, 2, 1, 0, 'b');
}

test "cursor: document scan starts at (0,0) and ends at exact EOF position" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const withoutNewline = try h.toCodePoints(arena.allocator(), "===\nk: v\n===");
    const recordNoNewline = try zkcfg.parser.zkSourceScan(arena.allocator(), withoutNewline);
    try h.expectPosition(0, 0, recordNoNewline.bufferStart);
    try h.expectPosition(2, 3, recordNoNewline.bufferEnd);

    const withNewline = try h.toCodePoints(arena.allocator(), "===\nk: v\n===\n");
    const recordWithNewline = try zkcfg.parser.zkSourceScan(arena.allocator(), withNewline);
    try h.expectPosition(0, 0, recordWithNewline.bufferStart);
    try h.expectPosition(3, 0, recordWithNewline.bufferEnd);
}

test "cursor: out-of-bounds offset returns null and advancing at or past EOF is idempotent" {
    const buffer = [_]zkcfg.parserTypes.CodePoint{ 'x', 'y' };

    var cursor = h.makeCursor(&buffer, 0, 0, 0);
    cursor = zkcfg.cursorOps.advanceCodePoint(cursor);
    try h.expectCursor(cursor, 1, 0, 1, 'y');

    cursor = zkcfg.cursorOps.advanceCodePoint(cursor);
    try h.expectCursor(cursor, 2, 0, 2, null);

    // Advancing again at EOF must leave cursor unchanged.
    cursor = zkcfg.cursorOps.advanceCodePoint(cursor);
    try h.expectCursor(cursor, 2, 0, 2, null);

    // Out-of-bounds offset also yields null and stays unchanged on advance.
    const pastEof = h.makeCursor(&buffer, 2, 5, 99);
    try h.expectCursor(pastEof, 99, 2, 5, null);
    const advancedPast = zkcfg.cursorOps.advanceCodePoint(pastEof);
    try h.expectCursor(advancedPast, 99, 2, 5, null);

    // Advancing line from non-zero position preserves offset and resets column.
    const nextLine = zkcfg.cursorOps.advanceCursorLine(h.makeCursor(&buffer, 4, 7, 1));
    try h.expectCursor(nextLine, 1, 5, 0, 'y');
}
