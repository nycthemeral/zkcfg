//! Tests for indicator reconciliation bucketing and synthetic unit cases.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");
const rh = @import("reconcile-helpers.zig");

test "reconcile indicator: opening indicator buckets unexpected content across all forms" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const singleRun = try rh.decodeParseAndReconcile(arena.allocator(), "=abc\nk: v\n===\n");
    try rh.expectReconciledInvariants(arena.allocator(), singleRun);
    const single = singleRun.reconciled.slots.items[0].openingIndicator.?;
    try h.expectPosition(0, 0, singleRun.reconciled.slots.items[0].position);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 1 }, &single.slotChain.slots);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), single.openingIndicatorFirst);
    try std.testing.expect(single.openingIndicatorSecond == null);
    try std.testing.expect(single.openingIndicatorThird == null);
    try rh.expectOpeningUnexpected(arena.allocator(), "abc", single.unexpectedContentAfterFirst.items);
    try std.testing.expectEqual(@as(usize, 0), single.unexpectedContentAfterSecond.items.len);
    try std.testing.expectEqual(@as(usize, 0), single.unexpectedContentAfterThird.items.len);

    const pairRun = try rh.decodeParseAndReconcile(arena.allocator(), "==\nk: v\n===\n");
    try rh.expectReconciledInvariants(arena.allocator(), pairRun);
    const cleanPair = pairRun.reconciled.slots.items[0].openingIndicator.?;
    try h.expectPosition(0, 0, pairRun.reconciled.slots.items[0].position);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 1 }, &cleanPair.slotChain.slots);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), cleanPair.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), cleanPair.openingIndicatorSecond);
    try std.testing.expect(cleanPair.openingIndicatorThird == null);
    try std.testing.expectEqual(@as(usize, 0), cleanPair.unexpectedContentAfterFirst.items.len);
    try std.testing.expectEqual(@as(usize, 0), cleanPair.unexpectedContentAfterSecond.items.len);
    try std.testing.expectEqual(@as(usize, 0), cleanPair.unexpectedContentAfterThird.items.len);

    const interruptedPairRun = try rh.decodeParseAndReconcile(arena.allocator(), "=ab=cd\nk: v\n===\n");
    try rh.expectReconciledInvariants(arena.allocator(), interruptedPairRun);
    const interruptedPair = interruptedPairRun.reconciled.slots.items[0].openingIndicator.?;
    try h.expectPosition(0, 0, interruptedPairRun.reconciled.slots.items[0].position);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 1 }, &interruptedPair.slotChain.slots);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), interruptedPair.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), interruptedPair.openingIndicatorSecond);
    try std.testing.expect(interruptedPair.openingIndicatorThird == null);
    try rh.expectOpeningUnexpected(arena.allocator(), "ab", interruptedPair.unexpectedContentAfterFirst.items);
    try rh.expectOpeningUnexpected(arena.allocator(), "cd", interruptedPair.unexpectedContentAfterSecond.items);
    try std.testing.expectEqual(@as(usize, 0), interruptedPair.unexpectedContentAfterThird.items.len);

    const tripleRun = try rh.decodeParseAndReconcile(arena.allocator(), "= \ta=b\tc=d e\nk: v\n===\n");
    try rh.expectReconciledInvariants(arena.allocator(), tripleRun);
    const interruptedTriple = tripleRun.reconciled.slots.items[0].openingIndicator.?;
    try h.expectPosition(0, 0, tripleRun.reconciled.slots.items[0].position);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 1 }, &interruptedTriple.slotChain.slots);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), interruptedTriple.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), interruptedTriple.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), interruptedTriple.openingIndicatorThird);
    try rh.expectOpeningUnexpected(arena.allocator(), " \ta", interruptedTriple.unexpectedContentAfterFirst.items);
    try rh.expectOpeningUnexpected(arena.allocator(), "b\tc", interruptedTriple.unexpectedContentAfterSecond.items);
    try rh.expectOpeningUnexpected(arena.allocator(), "d e", interruptedTriple.unexpectedContentAfterThird.items);

    const trailingOnly = try rh.decodeParseAndReconcile(arena.allocator(), "=== \tx\nk: v\n===\n");
    try rh.expectReconciledInvariants(arena.allocator(), trailingOnly);
    const openTrailing = trailingOnly.reconciled.slots.items[0].openingIndicator.?;
    try std.testing.expectEqual(@as(usize, 0), openTrailing.unexpectedContentAfterFirst.items.len);
    try std.testing.expectEqual(@as(usize, 0), openTrailing.unexpectedContentAfterSecond.items.len);
    try rh.expectOpeningUnexpected(arena.allocator(), " \tx", openTrailing.unexpectedContentAfterThird.items);
}

test "reconcile indicator: closing indicator buckets unexpected content across all forms" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const singleRun = try rh.decodeParseAndReconcile(arena.allocator(), "===\nk: v\n=abc\n");
    try rh.expectReconciledInvariants(arena.allocator(), singleRun);
    const single = singleRun.reconciled.slots.items[4].closingIndicator.?;
    try h.expectPosition(2, 0, singleRun.reconciled.slots.items[4].position);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 3 }, &single.slotChain.slots);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), single.closingIndicatorFirst);
    try std.testing.expect(single.closingIndicatorSecond == null);
    try std.testing.expect(single.closingIndicatorThird == null);
    try rh.expectClosingUnexpected(arena.allocator(), "abc", single.unexpectedContentAfterFirst.items);
    try std.testing.expectEqual(@as(usize, 0), single.unexpectedContentAfterSecond.items.len);
    try std.testing.expectEqual(@as(usize, 0), single.unexpectedContentAfterThird.items.len);

    const pairRun = try rh.decodeParseAndReconcile(arena.allocator(), "===\nk: v\n==\n");
    try rh.expectReconciledInvariants(arena.allocator(), pairRun);
    const cleanPair = pairRun.reconciled.slots.items[4].closingIndicator.?;
    try h.expectPosition(2, 0, pairRun.reconciled.slots.items[4].position);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 3 }, &cleanPair.slotChain.slots);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), cleanPair.closingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), cleanPair.closingIndicatorSecond);
    try std.testing.expect(cleanPair.closingIndicatorThird == null);
    try std.testing.expectEqual(@as(usize, 0), cleanPair.unexpectedContentAfterFirst.items.len);
    try std.testing.expectEqual(@as(usize, 0), cleanPair.unexpectedContentAfterSecond.items.len);
    try std.testing.expectEqual(@as(usize, 0), cleanPair.unexpectedContentAfterThird.items.len);

    const interruptedPairRun = try rh.decodeParseAndReconcile(arena.allocator(), "===\nk: v\n=ab=cd\n");
    try rh.expectReconciledInvariants(arena.allocator(), interruptedPairRun);
    const interruptedPair = interruptedPairRun.reconciled.slots.items[4].closingIndicator.?;
    try h.expectPosition(2, 0, interruptedPairRun.reconciled.slots.items[4].position);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 3 }, &interruptedPair.slotChain.slots);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), interruptedPair.closingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), interruptedPair.closingIndicatorSecond);
    try std.testing.expect(interruptedPair.closingIndicatorThird == null);
    try rh.expectClosingUnexpected(arena.allocator(), "ab", interruptedPair.unexpectedContentAfterFirst.items);
    try rh.expectClosingUnexpected(arena.allocator(), "cd", interruptedPair.unexpectedContentAfterSecond.items);
    try std.testing.expectEqual(@as(usize, 0), interruptedPair.unexpectedContentAfterThird.items.len);

    const kvLikeRun = try rh.decodeParseAndReconcile(arena.allocator(), "===\nk: v\n=key: value\n");
    try rh.expectReconciledInvariants(arena.allocator(), kvLikeRun);
    const kvLike = kvLikeRun.reconciled.slots.items[4].closingIndicator.?;
    try h.expectPosition(2, 0, kvLikeRun.reconciled.slots.items[4].position);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 3 }, &kvLike.slotChain.slots);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), kvLike.closingIndicatorFirst);
    try std.testing.expect(kvLike.closingIndicatorSecond == null);
    try std.testing.expect(kvLike.closingIndicatorThird == null);
    try rh.expectClosingUnexpected(arena.allocator(), "key: value", kvLike.unexpectedContentAfterFirst.items);

    const tripleRun = try rh.decodeParseAndReconcile(arena.allocator(), "===\nk: v\n= \ta=b\tc=d e\n");
    try rh.expectReconciledInvariants(arena.allocator(), tripleRun);
    const interruptedTriple = tripleRun.reconciled.slots.items[4].closingIndicator.?;
    try h.expectPosition(2, 0, tripleRun.reconciled.slots.items[4].position);
    try std.testing.expectEqualSlices(usize, &[_]usize{ 0, 3 }, &interruptedTriple.slotChain.slots);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), interruptedTriple.closingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), interruptedTriple.closingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), interruptedTriple.closingIndicatorThird);
    try rh.expectClosingUnexpected(arena.allocator(), " \ta", interruptedTriple.unexpectedContentAfterFirst.items);
    try rh.expectClosingUnexpected(arena.allocator(), "b\tc", interruptedTriple.unexpectedContentAfterSecond.items);
    try rh.expectClosingUnexpected(arena.allocator(), "d e", interruptedTriple.unexpectedContentAfterThird.items);

    const trailingOnly = try rh.decodeParseAndReconcile(arena.allocator(), "===\nk: v\n=== \ty\n");
    try rh.expectReconciledInvariants(arena.allocator(), trailingOnly);
    const closeTrailing = trailingOnly.reconciled.slots.items[4].closingIndicator.?;
    try std.testing.expectEqual(@as(usize, 0), closeTrailing.unexpectedContentAfterFirst.items.len);
    try std.testing.expectEqual(@as(usize, 0), closeTrailing.unexpectedContentAfterSecond.items.len);
    try rh.expectClosingUnexpected(arena.allocator(), " \ty", closeTrailing.unexpectedContentAfterThird.items);
}

test "reconcile unit: synthetic slotPosition fallbacks when opening or closing firstPosition is null" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var fm = zkcfg.frontmatter.Record.init(.{ .lineNumber = 0, .columnNumber = 0 });

    // Opening with only secondPosition (line 0, col 2) and unexpected at cols 1 & 3.
    var openSecondOnly = zkcfg.openingIndicatorRecord.Record{
        .openingIndicatorSecondPosition = .{ .lineNumber = 0, .columnNumber = 2 },
        .openingIndicatorSecond = '=',
        .unexpectedContentPosition = .empty,
        .unexpectedContent = .empty,
        .alarms0021 = .empty,
        .alarms0022 = .empty,
        .alarms0023 = .empty,
        .alarms0027 = .empty,
    };
    try openSecondOnly.unexpectedContentPosition.append(
        allocator,
        .{ .unexpectedContentPosition = .{ .lineNumber = 0, .columnNumber = 1 } },
    );
    try openSecondOnly.unexpectedContent.append(allocator, .{ .unexpectedContent = 'a' });
    try openSecondOnly.unexpectedContentPosition.append(
        allocator,
        .{ .unexpectedContentPosition = .{ .lineNumber = 0, .columnNumber = 3 } },
    );
    try openSecondOnly.unexpectedContent.append(allocator, .{ .unexpectedContent = 'b' });

    // Opening with only thirdPosition (line 1, col 4) and unexpected at cols 2 & 5.
    var openThirdOnly = zkcfg.openingIndicatorRecord.Record{
        .openingIndicatorThirdPosition = .{ .lineNumber = 1, .columnNumber = 4 },
        .openingIndicatorThird = '=',
        .unexpectedContentPosition = .empty,
        .unexpectedContent = .empty,
        .alarms0021 = .empty,
        .alarms0022 = .empty,
        .alarms0023 = .empty,
        .alarms0027 = .empty,
    };
    try openThirdOnly.unexpectedContentPosition.append(
        allocator,
        .{ .unexpectedContentPosition = .{ .lineNumber = 1, .columnNumber = 2 } },
    );
    try openThirdOnly.unexpectedContent.append(allocator, .{ .unexpectedContent = 'x' });
    try openThirdOnly.unexpectedContentPosition.append(
        allocator,
        .{ .unexpectedContentPosition = .{ .lineNumber = 1, .columnNumber = 5 } },
    );
    try openThirdOnly.unexpectedContent.append(allocator, .{ .unexpectedContent = 'y' });

    // Opening with only unexpectedContentPosition (line 2, col 1).
    var openUnexpectedOnly = zkcfg.openingIndicatorRecord.Record{
        .unexpectedContentPosition = .empty,
        .unexpectedContent = .empty,
        .alarms0021 = .empty,
        .alarms0022 = .empty,
        .alarms0023 = .empty,
        .alarms0027 = .empty,
    };
    try openUnexpectedOnly.unexpectedContentPosition.append(
        allocator,
        .{ .unexpectedContentPosition = .{ .lineNumber = 2, .columnNumber = 1 } },
    );
    try openUnexpectedOnly.unexpectedContent.append(allocator, .{ .unexpectedContent = 'u' });

    // Closing with only secondPosition (line 3, col 2) and unexpected at cols 1 & 3.
    var closeSecondOnly = zkcfg.closingIndicatorRecord.Record{
        .closingIndicatorSecondPosition = .{ .lineNumber = 3, .columnNumber = 2 },
        .closingIndicatorSecond = '=',
        .unexpectedContentPosition = .empty,
        .unexpectedContent = .empty,
        .alarms0018 = .empty,
        .alarms0019 = .empty,
        .alarms0020 = .empty,
        .alarms0028 = .empty,
    };
    try closeSecondOnly.unexpectedContentPosition.append(
        allocator,
        .{ .unexpectedContentPosition = .{ .lineNumber = 3, .columnNumber = 1 } },
    );
    try closeSecondOnly.unexpectedContent.append(allocator, .{ .unexpectedContent = 'c' });
    try closeSecondOnly.unexpectedContentPosition.append(
        allocator,
        .{ .unexpectedContentPosition = .{ .lineNumber = 3, .columnNumber = 3 } },
    );
    try closeSecondOnly.unexpectedContent.append(allocator, .{ .unexpectedContent = 'd' });

    // Closing with only thirdPosition (line 4, col 4) and unexpected at cols 2 & 5.
    var closeThirdOnly = zkcfg.closingIndicatorRecord.Record{
        .closingIndicatorThirdPosition = .{ .lineNumber = 4, .columnNumber = 4 },
        .closingIndicatorThird = '=',
        .unexpectedContentPosition = .empty,
        .unexpectedContent = .empty,
        .alarms0018 = .empty,
        .alarms0019 = .empty,
        .alarms0020 = .empty,
        .alarms0028 = .empty,
    };
    try closeThirdOnly.unexpectedContentPosition.append(
        allocator,
        .{ .unexpectedContentPosition = .{ .lineNumber = 4, .columnNumber = 2 } },
    );
    try closeThirdOnly.unexpectedContent.append(allocator, .{ .unexpectedContent = 'p' });
    try closeThirdOnly.unexpectedContentPosition.append(
        allocator,
        .{ .unexpectedContentPosition = .{ .lineNumber = 4, .columnNumber = 5 } },
    );
    try closeThirdOnly.unexpectedContent.append(allocator, .{ .unexpectedContent = 'q' });

    // Closing with only unexpectedContentPosition (line 5, col 3).
    var closeUnexpectedOnly = zkcfg.closingIndicatorRecord.Record{
        .unexpectedContentPosition = .empty,
        .unexpectedContent = .empty,
        .alarms0018 = .empty,
        .alarms0019 = .empty,
        .alarms0020 = .empty,
        .alarms0028 = .empty,
    };
    try closeUnexpectedOnly.unexpectedContentPosition.append(
        allocator,
        .{ .unexpectedContentPosition = .{ .lineNumber = 5, .columnNumber = 3 } },
    );
    try closeUnexpectedOnly.unexpectedContent.append(allocator, .{ .unexpectedContent = 'w' });

    try fm.slots.append(allocator, .{
        .slotChain = zkcfg.parserTypes.SlotChain.column0Slots.column0Chain(0),
        .openingIndicator = openSecondOnly,
    });
    try fm.slots.append(allocator, .{
        .slotChain = zkcfg.parserTypes.SlotChain.column0Slots.column0Chain(1),
        .openingIndicator = openThirdOnly,
    });
    try fm.slots.append(allocator, .{
        .slotChain = zkcfg.parserTypes.SlotChain.column0Slots.column0Chain(2),
        .openingIndicator = openUnexpectedOnly,
    });
    try fm.slots.append(allocator, .{
        .slotChain = zkcfg.parserTypes.SlotChain.column0Slots.column0Chain(3),
        .closingIndicator = closeSecondOnly,
    });
    try fm.slots.append(allocator, .{
        .slotChain = zkcfg.parserTypes.SlotChain.column0Slots.column0Chain(4),
        .closingIndicator = closeThirdOnly,
    });
    try fm.slots.append(allocator, .{
        .slotChain = zkcfg.parserTypes.SlotChain.column0Slots.column0Chain(5),
        .closingIndicator = closeUnexpectedOnly,
    });

    const reconciledRecord = try zkcfg.reconcile.reconcileZkcfgRecord(
        allocator,
        rh.emptyParseResult(fm),
    );
    try rh.expectSlotSequence(&[_]rh.ExpectedSlot{
        .{ .kind = .openingIndicator, .lineNumber = 0, .columnNumber = 2 },
        .{ .kind = .openingIndicator, .lineNumber = 1, .columnNumber = 4 },
        .{ .kind = .openingIndicator, .lineNumber = 2, .columnNumber = 1 },
        .{ .kind = .closingIndicator, .lineNumber = 3, .columnNumber = 2 },
        .{ .kind = .closingIndicator, .lineNumber = 4, .columnNumber = 4 },
        .{ .kind = .closingIndicator, .lineNumber = 5, .columnNumber = 3 },
    }, reconciledRecord.slots.items);

    const r0 = reconciledRecord.slots.items[0].openingIndicator.?;
    try std.testing.expect(r0.openingIndicatorFirst == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), r0.openingIndicatorSecond);
    try rh.expectOpeningUnexpected(allocator, "a", r0.unexpectedContentAfterFirst.items);
    try rh.expectOpeningUnexpected(allocator, "b", r0.unexpectedContentAfterSecond.items);

    const r1 = reconciledRecord.slots.items[1].openingIndicator.?;
    try std.testing.expect(r1.openingIndicatorFirst == null);
    try std.testing.expect(r1.openingIndicatorSecond == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), r1.openingIndicatorThird);
    try rh.expectOpeningUnexpected(allocator, "x", r1.unexpectedContentAfterSecond.items);
    try rh.expectOpeningUnexpected(allocator, "y", r1.unexpectedContentAfterThird.items);

    const r2 = reconciledRecord.slots.items[2].openingIndicator.?;
    try rh.expectOpeningUnexpected(allocator, "u", r2.unexpectedContentAfterFirst.items);

    const r3 = reconciledRecord.slots.items[3].closingIndicator.?;
    try std.testing.expect(r3.closingIndicatorFirst == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), r3.closingIndicatorSecond);
    try rh.expectClosingUnexpected(allocator, "c", r3.unexpectedContentAfterFirst.items);
    try rh.expectClosingUnexpected(allocator, "d", r3.unexpectedContentAfterSecond.items);

    const r4 = reconciledRecord.slots.items[4].closingIndicator.?;
    try std.testing.expect(r4.closingIndicatorFirst == null);
    try std.testing.expect(r4.closingIndicatorSecond == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '='), r4.closingIndicatorThird);
    try rh.expectClosingUnexpected(allocator, "p", r4.unexpectedContentAfterSecond.items);
    try rh.expectClosingUnexpected(allocator, "q", r4.unexpectedContentAfterThird.items);

    const r5 = reconciledRecord.slots.items[5].closingIndicator.?;
    try rh.expectClosingUnexpected(allocator, "w", r5.unexpectedContentAfterFirst.items);
}

test "reconcile unit: synthetic same-position tie-breaking emits all records deterministically" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const sharedPos = zkcfg.parserTypes.Position{ .lineNumber = 1, .columnNumber = 2 };
    var fm = zkcfg.frontmatter.Record.init(.{ .lineNumber = 0, .columnNumber = 0 });
    try fm.leadingWhitespace.append(
        allocator,
        zkcfg.leadingWhitespaceRecord.Record.initSpace(sharedPos, ' '),
    );
    try fm.lineEndings.append(allocator, .{
        .lineFeedPosition = sharedPos,
        .lineFeed = '\n',
    });
    try fm.slots.append(allocator, .{
        .slotChain = zkcfg.parserTypes.SlotChain.column0Slots.column0Chain(0),
        .keyValuePair = zkcfg.keyValuePairRecord.Record.init(sharedPos),
    });

    const reconciledRecord = try zkcfg.reconcile.reconcileZkcfgRecord(
        allocator,
        rh.emptyParseResult(fm),
    );
    try rh.expectMonotonicPositions(reconciledRecord.slots.items, true);
    try rh.expectSlotSequence(&[_]rh.ExpectedSlot{
        .{ .kind = .leadingWhitespace, .lineNumber = 1, .columnNumber = 2 },
        .{ .kind = .lineEnding, .lineNumber = 1, .columnNumber = 2 },
        .{ .kind = .keyValuePair, .lineNumber = 1, .columnNumber = 2 },
    }, reconciledRecord.slots.items);
}
