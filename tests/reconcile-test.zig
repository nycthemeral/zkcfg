//! Tests for reconciling parsed frontmatter results into document-ordered records.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");
const rh = @import("reconcile-helpers.zig");

test "reconcile: valid frontmatter verifies every slot, position, slotChain, and metadata" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const run = try rh.decodeParseAndReconcile(
        arena.allocator(),
        "\xEF\xBB\xBF===\ntitle: zkcfg\ncount: 42\n===",
    );
    try rh.expectReconciledInvariants(arena.allocator(), run);
    try h.expectPosition(0, 0, run.reconciled.bufferStart);
    try h.expectPosition(3, 3, run.reconciled.bufferEnd);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        run.reconciled.byteOrderMark.?,
    );
    _ = try zkcfg.recordValidation.validateEncoding(run.reconciled);
    const faults = try zkcfg.recordValidation.collectEncodingFaults(
        arena.allocator(),
        run.reconciled,
    );
    try std.testing.expectEqual(@as(usize, 0), faults.items.len);
    try std.testing.expectEqual(@as(usize, 0), run.reconciled.alarms.items.len);

    try rh.expectSlotSequence(&[_]rh.ExpectedSlot{
        .{ .kind = .openingIndicator, .lineNumber = 0, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 0, .columnNumber = 3 },
        .{ .kind = .keyValuePair, .lineNumber = 1, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 1, .columnNumber = 12 },
        .{ .kind = .keyValuePair, .lineNumber = 2, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 2, .columnNumber = 9 },
        .{ .kind = .closingIndicator, .lineNumber = 3, .columnNumber = 0 },
    }, run.reconciled.slots.items);

    const opening = run.reconciled.slots.items[0].openingIndicator.?;
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 1 }, &opening.slotChain.slots);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 0), opening.unexpectedContentAfterFirst.items.len);
    try std.testing.expectEqual(@as(usize, 0), opening.unexpectedContentAfterSecond.items.len);
    try std.testing.expectEqual(@as(usize, 0), opening.unexpectedContentAfterThird.items.len);

    const firstPair = run.reconciled.slots.items[2].keyValuePair.?;
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 2 }, &firstPair.slotChain.slots);
    try h.expectCodePoints("title", firstPair.key.items);
    try h.expectCodePoints("zkcfg", firstPair.value.items);
    const secondPair = run.reconciled.slots.items[4].keyValuePair.?;
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 3 }, &secondPair.slotChain.slots);
    try h.expectCodePoints("count", secondPair.key.items);
    try h.expectCodePoints("42", secondPair.value.items);

    const closing = run.reconciled.slots.items[6].closingIndicator.?;
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 4 }, &closing.slotChain.slots);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 0), closing.unexpectedContentAfterFirst.items.len);
    try std.testing.expectEqual(@as(usize, 0), closing.unexpectedContentAfterSecond.items.len);
    try std.testing.expectEqual(@as(usize, 0), closing.unexpectedContentAfterThird.items.len);
}

test "reconcile: empty document yields zero slots and empty metadata" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const run = try rh.decodeParseAndReconcile(arena.allocator(), "");
    try std.testing.expectEqual(@as(usize, 0), run.reconciled.slots.items.len);
    try h.expectPosition(0, 0, run.reconciled.bufferStart);
    try h.expectPosition(0, 0, run.reconciled.bufferEnd);
    try std.testing.expect(run.reconciled.byteOrderMark == null);
    _ = try zkcfg.recordValidation.validateEncoding(run.reconciled);
    const faults = try zkcfg.recordValidation.collectEncodingFaults(
        arena.allocator(),
        run.reconciled,
    );
    try std.testing.expectEqual(@as(usize, 0), faults.items.len);
    try std.testing.expectEqual(@as(usize, 0), run.reconciled.alarms.items.len);
}

test "reconcile: all nine slot kinds interleave in exact document order with positions" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const run = try rh.decodeParseAndReconcile(
        arena.allocator(),
        " hi\n\n ===\n\tk: v\r===\r\n\n\tpost\r",
    );
    try rh.expectReconciledInvariants(arena.allocator(), run);
    try h.expectPosition(0, 0, run.reconciled.bufferStart);
    try h.expectPosition(7, 0, run.reconciled.bufferEnd);

    try rh.expectSlotSequence(&[_]rh.ExpectedSlot{
        .{ .kind = .leadingWhitespace, .lineNumber = 0, .columnNumber = 0 },
        .{ .kind = .precedingContent, .lineNumber = 0, .columnNumber = 1 },
        .{ .kind = .precedingContent, .lineNumber = 0, .columnNumber = 2 },
        .{ .kind = .lineEnding, .lineNumber = 0, .columnNumber = 3 },
        .{ .kind = .precedingLineEnding, .lineNumber = 1, .columnNumber = 0 },
        .{ .kind = .leadingWhitespace, .lineNumber = 2, .columnNumber = 0 },
        .{ .kind = .openingIndicator, .lineNumber = 2, .columnNumber = 1 },
        .{ .kind = .lineEnding, .lineNumber = 2, .columnNumber = 4 },
        .{ .kind = .leadingWhitespace, .lineNumber = 3, .columnNumber = 0 },
        .{ .kind = .keyValuePair, .lineNumber = 3, .columnNumber = 1 },
        .{ .kind = .lineEnding, .lineNumber = 3, .columnNumber = 5 },
        .{ .kind = .closingIndicator, .lineNumber = 4, .columnNumber = 0 },
        .{ .kind = .postLineEnding, .lineNumber = 4, .columnNumber = 3 },
        .{ .kind = .postLineEnding, .lineNumber = 5, .columnNumber = 0 },
        .{ .kind = .leadingWhitespace, .lineNumber = 6, .columnNumber = 0 },
        .{ .kind = .postContent, .lineNumber = 6, .columnNumber = 1 },
        .{ .kind = .postContent, .lineNumber = 6, .columnNumber = 2 },
        .{ .kind = .postContent, .lineNumber = 6, .columnNumber = 3 },
        .{ .kind = .postContent, .lineNumber = 6, .columnNumber = 4 },
        .{ .kind = .postLineEnding, .lineNumber = 6, .columnNumber = 5 },
    }, run.reconciled.slots.items);

    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, ' '),
        run.reconciled.slots.items[0].leadingWhitespace.?.space,
    );
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\t'),
        run.reconciled.slots.items[8].leadingWhitespace.?.tab,
    );
    try std.testing.expectEqual(@as(usize, 4), h.countAlarm(run.reconciled.alarms, 1));
    try std.testing.expectEqual(@as(usize, 2), h.countAlarm(run.reconciled.alarms, 11));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(run.reconciled.alarms, 12));
    try std.testing.expectEqual(@as(usize, 7), h.countAlarm(run.reconciled.alarms, 20));
}

test "reconcile: standalone CR, LF, and CRLF line endings across preceding, body, and post" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const run = try rh.decodeParseAndReconcile(
        arena.allocator(),
        "\n\r\r\n===\rk: v\n===\r\n\n\r\r\n",
    );
    try rh.expectReconciledInvariants(arena.allocator(), run);
    try h.expectPosition(9, 0, run.reconciled.bufferEnd);

    try rh.expectSlotSequence(&[_]rh.ExpectedSlot{
        .{ .kind = .precedingLineEnding, .lineNumber = 0, .columnNumber = 0 },
        .{ .kind = .precedingLineEnding, .lineNumber = 1, .columnNumber = 0 },
        .{ .kind = .precedingLineEnding, .lineNumber = 2, .columnNumber = 0 },
        .{ .kind = .openingIndicator, .lineNumber = 3, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 3, .columnNumber = 3 },
        .{ .kind = .keyValuePair, .lineNumber = 4, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 4, .columnNumber = 4 },
        .{ .kind = .closingIndicator, .lineNumber = 5, .columnNumber = 0 },
        .{ .kind = .postLineEnding, .lineNumber = 5, .columnNumber = 3 },
        .{ .kind = .postLineEnding, .lineNumber = 6, .columnNumber = 0 },
        .{ .kind = .postLineEnding, .lineNumber = 7, .columnNumber = 0 },
        .{ .kind = .postLineEnding, .lineNumber = 8, .columnNumber = 0 },
    }, run.reconciled.slots.items);

    const preLf = run.reconciled.slots.items[0].precedingLineEnding.?;
    try std.testing.expect(preLf.carriageReturn == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), preLf.lineFeed);
    const preCr = run.reconciled.slots.items[1].precedingLineEnding.?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\r'), preCr.carriageReturn);
    try std.testing.expect(preCr.lineFeed == null);
    const preCrLf = run.reconciled.slots.items[2].precedingLineEnding.?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\r'), preCrLf.carriageReturn);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), preCrLf.lineFeed);

    const bodyCr = run.reconciled.slots.items[4].lineEnding.?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\r'), bodyCr.carriageReturn);
    try std.testing.expect(bodyCr.lineFeed == null);
    const bodyLf = run.reconciled.slots.items[6].lineEnding.?;
    try std.testing.expect(bodyLf.carriageReturn == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), bodyLf.lineFeed);
    const postCloseCrLf = run.reconciled.slots.items[8].postLineEnding.?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\r'), postCloseCrLf.carriageReturn);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), postCloseCrLf.lineFeed);

    const postLf = run.reconciled.slots.items[9].postLineEnding.?;
    try std.testing.expect(postLf.carriageReturn == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), postLf.lineFeed);
    const postCr = run.reconciled.slots.items[10].postLineEnding.?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\r'), postCr.carriageReturn);
    try std.testing.expect(postCr.lineFeed == null);
    const postCrLf = run.reconciled.slots.items[11].postLineEnding.?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\r'), postCrLf.carriageReturn);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), postCrLf.lineFeed);
}

test "reconcile: leading space and tab whitespace preserve positions across all sections" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const run = try rh.decodeParseAndReconcile(
        arena.allocator(),
        " \t\n \tpre\n\t ===\n \t\n \tk: v\n\t ===\n \t\n \tpost",
    );
    try rh.expectReconciledInvariants(arena.allocator(), run);
    try std.testing.expectEqual(@as(usize, 16), h.countAlarm(run.reconciled.alarms, 1));

    var spaceCount: usize = 0;
    var tabCount: usize = 0;
    for (run.reconciled.slots.items) |slot| {
        if (slot.leadingWhitespace) |ws| {
            if (ws.space != null) {
                spaceCount += 1;
                try h.expectOptionalPosition(
                    slot.position.lineNumber,
                    slot.position.columnNumber,
                    ws.spacePosition,
                );
            }
            if (ws.tab != null) {
                tabCount += 1;
                try h.expectOptionalPosition(
                    slot.position.lineNumber,
                    slot.position.columnNumber,
                    ws.tabPosition,
                );
            }
        }
    }
    try std.testing.expectEqual(@as(usize, 8), spaceCount);
    try std.testing.expectEqual(@as(usize, 8), tabCount);
}

test "reconcile: preceding-only, unclosed, empty-fence, and multi-fence documents" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const preOnly = try rh.decodeParseAndReconcile(arena.allocator(), "ab\n\nc");
    try rh.expectReconciledInvariants(arena.allocator(), preOnly);
    try rh.expectSlotSequence(&[_]rh.ExpectedSlot{
        .{ .kind = .precedingContent, .lineNumber = 0, .columnNumber = 0 },
        .{ .kind = .precedingContent, .lineNumber = 0, .columnNumber = 1 },
        .{ .kind = .lineEnding, .lineNumber = 0, .columnNumber = 2 },
        .{ .kind = .precedingLineEnding, .lineNumber = 1, .columnNumber = 0 },
        .{ .kind = .precedingContent, .lineNumber = 2, .columnNumber = 0 },
    }, preOnly.reconciled.slots.items);
    try std.testing.expectEqual(@as(usize, 3), h.countAlarm(preOnly.reconciled.alarms, 11));
    try std.testing.expectEqual(@as(usize, 1), h.countAlarm(preOnly.reconciled.alarms, 12));

    const unclosed = try rh.decodeParseAndReconcile(arena.allocator(), "===\nk: v");
    try rh.expectReconciledInvariants(arena.allocator(), unclosed);
    try rh.expectSlotSequence(&[_]rh.ExpectedSlot{
        .{ .kind = .openingIndicator, .lineNumber = 0, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 0, .columnNumber = 3 },
        .{ .kind = .keyValuePair, .lineNumber = 1, .columnNumber = 0 },
    }, unclosed.reconciled.slots.items);
    try h.expectPosition(1, 4, unclosed.reconciled.bufferEnd);
    try h.expectAlarmIds(unclosed.reconciled.alarms, &[_]usize{24});

    const emptyImmediate = try rh.decodeParseAndReconcile(arena.allocator(), "===\n===");
    try rh.expectReconciledInvariants(arena.allocator(), emptyImmediate);
    try rh.expectSlotSequence(&[_]rh.ExpectedSlot{
        .{ .kind = .openingIndicator, .lineNumber = 0, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 0, .columnNumber = 3 },
        .{ .kind = .closingIndicator, .lineNumber = 1, .columnNumber = 0 },
    }, emptyImmediate.reconciled.slots.items);
    try h.expectAlarmIds(emptyImmediate.reconciled.alarms, &[_]usize{16});

    const emptyBlank = try rh.decodeParseAndReconcile(arena.allocator(), "===\n\n===");
    try rh.expectReconciledInvariants(arena.allocator(), emptyBlank);
    try rh.expectSlotSequence(&[_]rh.ExpectedSlot{
        .{ .kind = .openingIndicator, .lineNumber = 0, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 0, .columnNumber = 3 },
        .{ .kind = .lineEnding, .lineNumber = 1, .columnNumber = 0 },
        .{ .kind = .closingIndicator, .lineNumber = 2, .columnNumber = 0 },
    }, emptyBlank.reconciled.slots.items);
    try h.expectAlarmIds(emptyBlank.reconciled.alarms, &[_]usize{17});

    const multiFence = try rh.decodeParseAndReconcile(
        arena.allocator(),
        "===\na: 1\n===\n===\nb: 2\n===\n",
    );
    try rh.expectReconciledInvariants(arena.allocator(), multiFence);
    try std.testing.expectEqual(@as(usize, 2), h.countAlarm(multiFence.reconciled.alarms, 13));
    try std.testing.expectEqual(@as(usize, 8), h.countAlarm(multiFence.reconciled.alarms, 20));
    try std.testing.expect(multiFence.reconciled.slots.items[6].openingIndicator != null);
    try h.expectPosition(3, 0, multiFence.reconciled.slots.items[6].position);
    try std.testing.expect(multiFence.reconciled.slots.items[13].openingIndicator != null);
    try h.expectPosition(5, 0, multiFence.reconciled.slots.items[13].position);
}

test "reconcile: malformed and duplicate key-value pairs preserve slots, positions, and alarms" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const run = try rh.decodeParseAndReconcile(
        arena.allocator(),
        "===\nplain\n: val\nempty: \na: 1\na: 2\n===",
    );
    try rh.expectReconciledInvariants(arena.allocator(), run);
    try h.expectAlarmIds(run.reconciled.alarms, &[_]usize{ 25, 26, 29, 30 });

    try rh.expectSlotSequence(&[_]rh.ExpectedSlot{
        .{ .kind = .openingIndicator, .lineNumber = 0, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 0, .columnNumber = 3 },
        .{ .kind = .keyValuePair, .lineNumber = 1, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 1, .columnNumber = 5 },
        .{ .kind = .keyValuePair, .lineNumber = 2, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 2, .columnNumber = 5 },
        .{ .kind = .keyValuePair, .lineNumber = 3, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 3, .columnNumber = 7 },
        .{ .kind = .keyValuePair, .lineNumber = 4, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 4, .columnNumber = 4 },
        .{ .kind = .keyValuePair, .lineNumber = 5, .columnNumber = 0 },
        .{ .kind = .lineEnding, .lineNumber = 5, .columnNumber = 4 },
        .{ .kind = .closingIndicator, .lineNumber = 6, .columnNumber = 0 },
    }, run.reconciled.slots.items);

    try h.expectCodePoints("plain", run.reconciled.slots.items[2].keyValuePair.?.key.items);
    try h.expectCodePoints("", run.reconciled.slots.items[4].keyValuePair.?.key.items);
    try h.expectCodePoints("val", run.reconciled.slots.items[4].keyValuePair.?.value.items);
    try h.expectCodePoints("empty", run.reconciled.slots.items[6].keyValuePair.?.key.items);
    try h.expectCodePoints("", run.reconciled.slots.items[6].keyValuePair.?.value.items);
    try h.expectCodePoints("1", run.reconciled.slots.items[8].keyValuePair.?.value.items);
    try h.expectCodePoints("2", run.reconciled.slots.items[10].keyValuePair.?.value.items);
}

test "reconcile: propagates BOM, Unicode content, encoding faults, and trailing bytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const utf8Bad = try rh.decodeParseAndReconcile(
        arena.allocator(),
        "===\nk: \xC3\xA9\xFF\n===\n",
    );
    try rh.expectReconciledInvariants(arena.allocator(), utf8Bad);
    try std.testing.expect(utf8Bad.reconciled.byteOrderMark == null);
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf8Fault,
        zkcfg.recordValidation.validateEncoding(utf8Bad.reconciled),
    );
    const utf8Faults = try zkcfg.recordValidation.collectEncodingFaults(
        arena.allocator(),
        utf8Bad.reconciled,
    );
    try std.testing.expectEqual(@as(usize, 1), utf8Faults.items.len);
    try std.testing.expectEqual(@as(?u8, 0xFF), utf8Faults.items[0].utf8);
    try std.testing.expect(utf8Faults.items[0].utf16TrailingBytes == null);
    try std.testing.expect(utf8Faults.items[0].utf32TrailingBytes == null);
    try std.testing.expectEqualSlices(
        zkcfg.parserTypes.CodePoint,
        &[_]zkcfg.parserTypes.CodePoint{ 0x00E9, 0xFFFD },
        utf8Bad.reconciled.slots.items[2].keyValuePair.?.value.items,
    );

    const utf16LeBad =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00:\x00 \x00\x00\xD8\n\x00" ++
        "=\x00=\x00=\x00\n\x00\x99";
    const utf16LeRun = try rh.decodeParseAndReconcile(arena.allocator(), utf16LeBad);
    try rh.expectReconciledInvariants(arena.allocator(), utf16LeRun);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        utf16LeRun.reconciled.byteOrderMark.?,
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf16Fault,
        zkcfg.recordValidation.validateEncoding(utf16LeRun.reconciled),
    );
    const utf16Faults = try zkcfg.recordValidation.collectEncodingFaults(
        arena.allocator(),
        utf16LeRun.reconciled,
    );
    try std.testing.expectEqual(@as(usize, 2), utf16Faults.items.len);
    try std.testing.expectEqual(@as(?u16, 0xD800), utf16Faults.items[0].utf16);
    try h.expectByteDeque(&[_]u8{0x99}, utf16Faults.items[1].utf16TrailingBytes.?);
    try std.testing.expect(h.countAlarm(utf16LeRun.reconciled.alarms, 20) > 0);

    const utf16Be =
        "\xFE\xFF" ++
        "\x00=\x00=\x00=\x00\n" ++
        "\x00k\x00:\x00 \xD8\x3D\xDE\x00\x00\n" ++
        "\x00=\x00=\x00=\x00\n";
    const utf16BeRun = try rh.decodeParseAndReconcile(arena.allocator(), utf16Be);
    try rh.expectReconciledInvariants(arena.allocator(), utf16BeRun);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        utf16BeRun.reconciled.byteOrderMark.?,
    );
    try h.expectCodePoints(
        "\xF0\x9F\x98\x80",
        utf16BeRun.reconciled.slots.items[2].keyValuePair.?.value.items,
    );

    const utf32Le =
        "\xFF\xFE\x00\x00" ++
        "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
        "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00\x00\xF6\x01\x00\n\x00\x00\x00" ++
        "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00";
    const utf32LeRun = try rh.decodeParseAndReconcile(arena.allocator(), utf32Le);
    try rh.expectReconciledInvariants(arena.allocator(), utf32LeRun);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        utf32LeRun.reconciled.byteOrderMark.?,
    );
    _ = try zkcfg.recordValidation.validateEncoding(utf32LeRun.reconciled);
    const utf32LeFaults = try zkcfg.recordValidation.collectEncodingFaults(
        arena.allocator(),
        utf32LeRun.reconciled,
    );
    try std.testing.expectEqual(@as(usize, 0), utf32LeFaults.items.len);

    const utf32BeBad =
        "\x00\x00\xFE\xFF" ++
        "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n" ++
        "\x00\x00\x00k\x00\x00\x00:\x00\x00\x00 \x00\x11\x00\x00\x00\x00\x00\n" ++
        "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\xAA\xBB";
    const utf32BeRun = try rh.decodeParseAndReconcile(arena.allocator(), utf32BeBad);
    try rh.expectReconciledInvariants(arena.allocator(), utf32BeRun);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
        utf32BeRun.reconciled.byteOrderMark.?,
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf32Fault,
        zkcfg.recordValidation.validateEncoding(utf32BeRun.reconciled),
    );
    const utf32BeFaults = try zkcfg.recordValidation.collectEncodingFaults(
        arena.allocator(),
        utf32BeRun.reconciled,
    );
    try std.testing.expectEqual(@as(usize, 2), utf32BeFaults.items.len);
    try std.testing.expectEqual(
        @as(u32, 0x00110000),
        @as(u32, @bitCast(utf32BeFaults.items[0].utf32.?)),
    );
    try h.expectByteDeque(&[_]u8{ 0xAA, 0xBB }, utf32BeFaults.items[1].utf32TrailingBytes.?);
}

test "reconcile: complex mixed interrupted inputs satisfy all invariants" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        "= =\tx\n===\nk: v\n= =\ty\n===\n",
        " === \tx\r\n\tplain\r\n: val\r\nempty: \r\n === \ty\r\n",
        "hi\r\n\r\n===\r\n\r\n===\r\n\r\npost",
        "===\n=key: value\n===\n",
        "===\nk: v",
        "===\na: 1\n===\n===\nb: 2\n===\n",
        "===",
        "=\n==\n=a=b\n=a=b=c\n=d\n==\n=e=f\n=g=h=i\n=j\n",
        "\t \r\r\n\n =a=b=c \t\r \tk: v\r\n\t =x=y=z\n\r \tpost\r",
    };

    for (cases) |raw| {
        const run = try rh.decodeParseAndReconcile(arena.allocator(), raw);
        try rh.expectReconciledInvariants(arena.allocator(), run);
    }
}

test "reconcile: attaches faultReplacementOrigins per slot across all content slot kinds" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    // Faults in precedingContent (0xF1), openingIndicator (0xF2),
    // keyValuePair key (0xF3) + value (literal U+FFFD, 0xF4),
    // closingIndicator (0xF5), and postContent (0xF6).
    const raw =
        "\xF1\n" ++
        "===\xF2\n" ++
        "k\xF3: \xEF\xBF\xBD\xF4\n" ++
        "===\xF5\n" ++
        "\xF6";
    const run = try rh.decodeParseAndReconcile(arena.allocator(), raw);
    try rh.expectReconciledInvariants(arena.allocator(), run);

    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
        .{ .utf8 = 0xF1 },
    }, run.reconciled.slots.items[0].faultReplacementOrigins);
    try h.expectFaultReplacementOrigins(
        &[_]h.ExpectedFaultOrigin{},
        run.reconciled.slots.items[1].faultReplacementOrigins,
    );
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
        .{ .utf8 = 0xF2 },
    }, run.reconciled.slots.items[2].faultReplacementOrigins);
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
        .{ .utf8 = 0xF3 },
        .{ .codePoint = 0xFFFD },
        .{ .utf8 = 0xF4 },
    }, run.reconciled.slots.items[4].faultReplacementOrigins);
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
        .{ .utf8 = 0xF5 },
    }, run.reconciled.slots.items[6].faultReplacementOrigins);
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
        .{ .utf8 = 0xF6 },
    }, run.reconciled.slots.items[8].faultReplacementOrigins);
}
