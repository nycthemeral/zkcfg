//! Shared helpers for reconciliation test suites.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");

pub const ReconcileRun = struct {
    expected: zkcfg.parserTypes.DocumentBuffer,
    reconciled: zkcfg.reconciled.ZkcfgRecord,
};

pub const SlotKind = enum {
    leadingWhitespace,
    precedingContent,
    precedingLineEnding,
    openingIndicator,
    lineEnding,
    keyValuePair,
    closingIndicator,
    postContent,
    postLineEnding,
};

pub const ExpectedSlot = struct {
    kind: SlotKind,
    lineNumber: usize,
    columnNumber: usize,
};

pub fn decodeParseAndReconcile(
    allocator: std.mem.Allocator,
    raw: []const u8,
) !ReconcileRun {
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
        .faultReplacementOrigins = decoded.faultReplacementOrigins,
    };
    const reconciledRecord = try zkcfg.reconcile.reconcileZkcfgRecord(allocator, parseResult);
    return ReconcileRun{
        .expected = decoded.documentBuffer,
        .reconciled = reconciledRecord,
    };
}

pub fn flattenReconciled(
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

pub fn slotKind(slot: zkcfg.reconciled.Slot) !SlotKind {
    var populated: usize = 0;
    var found: ?SlotKind = null;

    if (slot.leadingWhitespace != null) {
        populated += 1;
        found = .leadingWhitespace;
    }
    if (slot.precedingContent != null) {
        populated += 1;
        found = .precedingContent;
    }
    if (slot.precedingLineEnding != null) {
        populated += 1;
        found = .precedingLineEnding;
    }
    if (slot.openingIndicator != null) {
        populated += 1;
        found = .openingIndicator;
    }
    if (slot.lineEnding != null) {
        populated += 1;
        found = .lineEnding;
    }
    if (slot.keyValuePair != null) {
        populated += 1;
        found = .keyValuePair;
    }
    if (slot.closingIndicator != null) {
        populated += 1;
        found = .closingIndicator;
    }
    if (slot.postContent != null) {
        populated += 1;
        found = .postContent;
    }
    if (slot.postLineEnding != null) {
        populated += 1;
        found = .postLineEnding;
    }

    try std.testing.expectEqual(@as(usize, 1), populated);
    return found.?;
}

pub fn expectMonotonicPositions(
    slots: []const zkcfg.reconciled.Slot,
    allowEqual: bool,
) !void {
    if (slots.len == 0) return;
    var previous = slots[0].position;
    for (slots[1..]) |slot| {
        const current = slot.position;
        if (current.lineNumber < previous.lineNumber) {
            return error.TestUnexpectedResult;
        }
        if (current.lineNumber == previous.lineNumber) {
            if (allowEqual) {
                try std.testing.expect(current.columnNumber >= previous.columnNumber);
            } else {
                try std.testing.expect(current.columnNumber > previous.columnNumber);
            }
        }
        previous = current;
    }
}

pub fn expectReconciledInvariants(
    allocator: std.mem.Allocator,
    run: ReconcileRun,
) !void {
    for (run.reconciled.slots.items) |slot| {
        _ = try slotKind(slot);
    }
    try expectMonotonicPositions(run.reconciled.slots.items, false);
    const flat = try flattenReconciled(allocator, run.reconciled);
    try std.testing.expectEqualSlices(zkcfg.parserTypes.CodePoint, run.expected, flat);
}

pub fn expectSlotSequence(
    expected: []const ExpectedSlot,
    actual: []const zkcfg.reconciled.Slot,
) !void {
    try std.testing.expectEqual(expected.len, actual.len);
    for (expected, actual) |exp, act| {
        try std.testing.expectEqual(exp.kind, try slotKind(act));
        try h.expectPosition(exp.lineNumber, exp.columnNumber, act.position);
    }
}

pub fn expectOpeningUnexpected(
    allocator: std.mem.Allocator,
    expectedUtf8: []const u8,
    items: []const zkcfg.openingIndicatorRecord.Record.UnexpectedContent,
) !void {
    var actual: std.ArrayList(zkcfg.parserTypes.CodePoint) = .empty;
    for (items) |item| {
        try actual.append(allocator, item.unexpectedContent);
    }
    try h.expectCodePoints(expectedUtf8, actual.items);
}

pub fn expectClosingUnexpected(
    allocator: std.mem.Allocator,
    expectedUtf8: []const u8,
    items: []const zkcfg.closingIndicatorRecord.Record.UnexpectedContent,
) !void {
    var actual: std.ArrayList(zkcfg.parserTypes.CodePoint) = .empty;
    for (items) |item| {
        try actual.append(allocator, item.unexpectedContent);
    }
    try h.expectCodePoints(expectedUtf8, actual.items);
}

pub fn emptyParseResult(frontmatterRecord: zkcfg.frontmatter.Record) zkcfg.frontmatter.Result {
    return zkcfg.frontmatter.Result{
        .frontmatter = frontmatterRecord,
        .byteOrderMark = null,
        .utf8Faults = zkcfg.decodeTypes.ByteDeque.empty,
        .utf16Faults = zkcfg.decodeTypes.WordDeque.empty,
        .utf32Faults = zkcfg.decodeTypes.PackedDwordDeque.empty,
        .trailingBytes = null,
        .faultReplacementOrigins = zkcfg.decodeTypes.FaultReplacementOriginDeque.empty,
    };
}
