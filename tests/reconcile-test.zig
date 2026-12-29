//! Tests for reconciling parsed frontmatter results into document-ordered records.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");

fn decodeParseAndReconcile(
    allocator: std.mem.Allocator,
    raw: []const u8,
) !struct {
    expected: zkcfg.parserTypes.DocumentBuffer,
    reconciled: zkcfg.reconciled.ZkcfgRecord,
} {
    const owned = try allocator.dupe(u8, raw);
    const decoded = try zkcfg.decode.decodeSource(allocator, owned);
    const frontmatterRecord = try zkcfg.parser.zkSourceScan(allocator, decoded.documentBuffer);
    const parseResult = zkcfg.frontmatter.Result{
        .frontmatter = frontmatterRecord,
        .byteOrderMark = decoded.byteOrderMark,
        .utf8Faults = decoded.utf8Faults,
        .utf16Faults = decoded.utf16Faults,
        .utf32Faults = decoded.utf32Faults,
        .trailingBytes = decoded.trailingBytes,
    };
    const reconciledRecord = try zkcfg.reconcile.reconcileZkcfgRecord(allocator, parseResult);
    return .{
        .expected = decoded.documentBuffer,
        .reconciled = reconciledRecord,
    };
}

fn flattenReconciled(
    allocator: std.mem.Allocator,
    reconciledRecord: zkcfg.reconciled.ZkcfgRecord,
) ![]zkcfg.parserTypes.CodePoint {
    var output: std.ArrayList(zkcfg.parserTypes.CodePoint) = .empty;

    for (reconciledRecord.slots.items) |slot| {
        if (slot.leadingWhitespace) |ws| {
            if (ws.space) |cp| try output.append(allocator, cp);
            if (ws.tab) |cp| try output.append(allocator, cp);
        }
        if (slot.precedingContent) |pc| {
            if (pc.precedingContent) |cp| try output.append(allocator, cp);
        }
        if (slot.precedingLineEnding) |ple| {
            if (ple.carriageReturn) |cp| try output.append(allocator, cp);
            if (ple.lineFeed) |cp| try output.append(allocator, cp);
        }
        if (slot.openingIndicator) |opening| {
            if (opening.openingIndicatorFirst) |cp| try output.append(allocator, cp);
            for (opening.unexpectedContentAfterFirst.items) |item| {
                try output.append(allocator, item.unexpectedContent);
            }
            if (opening.openingIndicatorSecond) |cp| try output.append(allocator, cp);
            for (opening.unexpectedContentAfterSecond.items) |item| {
                try output.append(allocator, item.unexpectedContent);
            }
            if (opening.openingIndicatorThird) |cp| try output.append(allocator, cp);
            for (opening.unexpectedContentAfterThird.items) |item| {
                try output.append(allocator, item.unexpectedContent);
            }
        }
        if (slot.lineEnding) |le| {
            if (le.carriageReturn) |cp| try output.append(allocator, cp);
            if (le.lineFeed) |cp| try output.append(allocator, cp);
        }
        if (slot.keyValuePair) |pair| {
            for (pair.key.items) |cp| try output.append(allocator, cp);
            if (pair.colon) |cp| try output.append(allocator, cp);
            if (pair.space) |cp| try output.append(allocator, cp);
            for (pair.value.items) |cp| try output.append(allocator, cp);
        }
        if (slot.closingIndicator) |closing| {
            if (closing.closingIndicatorFirst) |cp| try output.append(allocator, cp);
            for (closing.unexpectedContentAfterFirst.items) |item| {
                try output.append(allocator, item.unexpectedContent);
            }
            if (closing.closingIndicatorSecond) |cp| try output.append(allocator, cp);
            for (closing.unexpectedContentAfterSecond.items) |item| {
                try output.append(allocator, item.unexpectedContent);
            }
            if (closing.closingIndicatorThird) |cp| try output.append(allocator, cp);
            for (closing.unexpectedContentAfterThird.items) |item| {
                try output.append(allocator, item.unexpectedContent);
            }
        }
        if (slot.postContent) |pc| {
            if (pc.postContent) |cp| try output.append(allocator, cp);
        }
        if (slot.postLineEnding) |ple| {
            if (ple.carriageReturn) |cp| try output.append(allocator, cp);
            if (ple.lineFeed) |cp| try output.append(allocator, cp);
        }
    }

    return output.items;
}

test "reconcile: valid frontmatter preserves exact order and metadata" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const run = try decodeParseAndReconcile(
        arena.allocator(),
        "\xEF\xBB\xBF===\ntitle: zkcfg\ncount: 42\n===\n",
    );
    const flat = try flattenReconciled(arena.allocator(), run.reconciled);

    try std.testing.expectEqualSlices(zkcfg.parserTypes.CodePoint, run.expected, flat);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        run.reconciled.byteOrderMark.?,
    );
    try std.testing.expectEqual(@as(usize, 0), run.reconciled.alarms.items.len);
    try std.testing.expect(run.reconciled.slots.items[0].openingIndicator != null);
    try std.testing.expect(run.reconciled.slots.items[1].lineEnding != null);
    try std.testing.expect(run.reconciled.slots.items[2].keyValuePair != null);
}

test "reconcile: empty document yields zero slots" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const run = try decodeParseAndReconcile(arena.allocator(), "");
    try std.testing.expectEqual(@as(usize, 0), run.reconciled.slots.items.len);
    try h.expectPosition(0, 0, run.reconciled.bufferStart);
    try h.expectPosition(0, 0, run.reconciled.bufferEnd);
}

test "reconcile: groups indicator unexpected content after first, second, and third" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const run = try decodeParseAndReconcile(arena.allocator(), "=x=y=z\n=abc\n");
    const opening = run.reconciled.slots.items[0].openingIndicator.?;

    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 1), opening.unexpectedContentAfterFirst.items.len);
    try std.testing.expectEqual(
        @as(zkcfg.parserTypes.CodePoint, 'x'),
        opening.unexpectedContentAfterFirst.items[0].unexpectedContent,
    );
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(usize, 1), opening.unexpectedContentAfterSecond.items.len);
    try std.testing.expectEqual(
        @as(zkcfg.parserTypes.CodePoint, 'y'),
        opening.unexpectedContentAfterSecond.items[0].unexpectedContent,
    );
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), opening.openingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 1), opening.unexpectedContentAfterThird.items.len);
    try std.testing.expectEqual(
        @as(zkcfg.parserTypes.CodePoint, 'z'),
        opening.unexpectedContentAfterThird.items[0].unexpectedContent,
    );

    const closing = run.reconciled.slots.items[2].closingIndicator.?;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), closing.closingIndicatorFirst);
    try std.testing.expectEqual(@as(usize, 3), closing.unexpectedContentAfterFirst.items.len);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), closing.closingIndicatorSecond);
    try std.testing.expectEqual(@as(usize, 0), closing.unexpectedContentAfterSecond.items.len);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), closing.closingIndicatorThird);
    try std.testing.expectEqual(@as(usize, 0), closing.unexpectedContentAfterThird.items.len);
}

test "reconcile: interleaves interrupted opening and closing indicators in exact order" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        "= =\tx\n===\nk: v\n= =\ty\n===\n",
        " === \tx\r\n\tplain\r\n: val\r\nempty: \r\n === \ty\r\n",
        "hi\r\n\r\n===\r\n\r\n===\r\n\r\npost",
        "===\n=key: value\n===\n",
        "===\nk: v",
        "===\na: 1\n===\n===\nb: 2\n===\n",
    };

    for (cases) |raw| {
        const run = try decodeParseAndReconcile(arena.allocator(), raw);
        const flat = try flattenReconciled(arena.allocator(), run.reconciled);
        try std.testing.expectEqualSlices(zkcfg.parserTypes.CodePoint, run.expected, flat);
    }
}
