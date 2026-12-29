const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const openingIndicator = @import("../records/opening-indicator.zig");
const closingIndicator = @import("../records/closing-indicator.zig");
const reconciled = @import("../records/reconciled.zig");

pub fn reconcileOpeningIndicator(
    allocator: std.mem.Allocator,
    slotChain: parserTypes.SlotChain.column0Slots,
    openingIndicatorRecord: openingIndicator.Record,
) !reconciled.OpeningIndicator {
    var reconciledOpeningIndicator: reconciled.OpeningIndicator =
        reconciled.OpeningIndicator.init(slotChain);
    var unexpectedContentDeque: parserTypes.OpeningUnexpectedContentDeque =
        parserTypes.OpeningIndicatorUnexpectedContentDeque.fromOpeningIndicator(
            openingIndicatorRecord,
        );
    var unexpectedContentPositionDeque: parserTypes.OpeningUnexpectedContentPositionDeque =
        parserTypes.OpeningIndicatorUnexpectedContentPositionDeque.fromOpeningIndicator(
            openingIndicatorRecord,
        );

    if (openingIndicatorRecord.openingIndicatorFirst) |firstOpeningIndicator| {
        reconciledOpeningIndicator.openingIndicatorFirst = firstOpeningIndicator;
    }

    if (openingIndicatorRecord.openingIndicatorSecondPosition) |secondOpeningIndicatorPosition| {
        while (unexpectedContentBeforeOpeningIndicator(
            unexpectedContentDeque,
            unexpectedContentPositionDeque,
            secondOpeningIndicatorPosition,
        ) != null) {
            if (unexpectedContentDeque.popFront()) |unexpectedContent| {
                if (unexpectedContentPositionDeque.popFront() != null) {
                    try reconciledOpeningIndicator.unexpectedContentAfterFirst.append(
                        allocator,
                        unexpectedContent,
                    );
                }
            }
        }
        if (openingIndicatorRecord.openingIndicatorSecond) |secondOpeningIndicator| {
            reconciledOpeningIndicator.openingIndicatorSecond = secondOpeningIndicator;
        }
    }

    if (openingIndicatorRecord.openingIndicatorThirdPosition) |thirdOpeningIndicatorPosition| {
        while (unexpectedContentBeforeOpeningIndicator(
            unexpectedContentDeque,
            unexpectedContentPositionDeque,
            thirdOpeningIndicatorPosition,
        ) != null) {
            if (unexpectedContentDeque.popFront()) |unexpectedContent| {
                if (unexpectedContentPositionDeque.popFront() != null) {
                    try reconciledOpeningIndicator.unexpectedContentAfterSecond.append(
                        allocator,
                        unexpectedContent,
                    );
                }
            }
        }
        if (openingIndicatorRecord.openingIndicatorThird) |thirdOpeningIndicator| {
            reconciledOpeningIndicator.openingIndicatorThird = thirdOpeningIndicator;
        }
    }

    while (unexpectedContentDeque.popFront()) |unexpectedContent| {
        if (unexpectedContentPositionDeque.popFront() != null) {
            if (reconciledOpeningIndicator.openingIndicatorThird != null) {
                try reconciledOpeningIndicator.unexpectedContentAfterThird.append(
                    allocator,
                    unexpectedContent,
                );
            } else if (reconciledOpeningIndicator.openingIndicatorSecond != null) {
                try reconciledOpeningIndicator.unexpectedContentAfterSecond.append(
                    allocator,
                    unexpectedContent,
                );
            } else {
                try reconciledOpeningIndicator.unexpectedContentAfterFirst.append(
                    allocator,
                    unexpectedContent,
                );
            }
        }
    }

    return reconciledOpeningIndicator;
}

pub fn reconcileClosingIndicator(
    allocator: std.mem.Allocator,
    slotChain: parserTypes.SlotChain.column0Slots,
    closingIndicatorRecord: closingIndicator.Record,
) !reconciled.ClosingIndicator {
    var reconciledClosingIndicator: reconciled.ClosingIndicator =
        reconciled.ClosingIndicator.init(slotChain);
    var unexpectedContentDeque: parserTypes.ClosingUnexpectedContentDeque =
        parserTypes.ClosingIndicatorUnexpectedContentDeque.fromClosingIndicator(
            closingIndicatorRecord,
        );
    var unexpectedContentPositionDeque: parserTypes.ClosingUnexpectedContentPositionDeque =
        parserTypes.ClosingIndicatorUnexpectedContentPositionDeque.fromClosingIndicator(
            closingIndicatorRecord,
        );

    if (closingIndicatorRecord.closingIndicatorFirst) |firstClosingIndicator| {
        reconciledClosingIndicator.closingIndicatorFirst = firstClosingIndicator;
    }

    if (closingIndicatorRecord.closingIndicatorSecondPosition) |secondClosingIndicatorPosition| {
        while (unexpectedContentBeforeClosingIndicator(
            unexpectedContentDeque,
            unexpectedContentPositionDeque,
            secondClosingIndicatorPosition,
        ) != null) {
            if (unexpectedContentDeque.popFront()) |unexpectedContent| {
                if (unexpectedContentPositionDeque.popFront() != null) {
                    try reconciledClosingIndicator.unexpectedContentAfterFirst.append(
                        allocator,
                        unexpectedContent,
                    );
                }
            }
        }
        if (closingIndicatorRecord.closingIndicatorSecond) |secondClosingIndicator| {
            reconciledClosingIndicator.closingIndicatorSecond = secondClosingIndicator;
        }
    }

    if (closingIndicatorRecord.closingIndicatorThirdPosition) |thirdClosingIndicatorPosition| {
        while (unexpectedContentBeforeClosingIndicator(
            unexpectedContentDeque,
            unexpectedContentPositionDeque,
            thirdClosingIndicatorPosition,
        ) != null) {
            if (unexpectedContentDeque.popFront()) |unexpectedContent| {
                if (unexpectedContentPositionDeque.popFront() != null) {
                    try reconciledClosingIndicator.unexpectedContentAfterSecond.append(
                        allocator,
                        unexpectedContent,
                    );
                }
            }
        }
        if (closingIndicatorRecord.closingIndicatorThird) |thirdClosingIndicator| {
            reconciledClosingIndicator.closingIndicatorThird = thirdClosingIndicator;
        }
    }

    while (unexpectedContentDeque.popFront()) |unexpectedContent| {
        if (unexpectedContentPositionDeque.popFront() != null) {
            if (reconciledClosingIndicator.closingIndicatorThird != null) {
                try reconciledClosingIndicator.unexpectedContentAfterThird.append(
                    allocator,
                    unexpectedContent,
                );
            } else if (reconciledClosingIndicator.closingIndicatorSecond != null) {
                try reconciledClosingIndicator.unexpectedContentAfterSecond.append(
                    allocator,
                    unexpectedContent,
                );
            } else {
                try reconciledClosingIndicator.unexpectedContentAfterFirst.append(
                    allocator,
                    unexpectedContent,
                );
            }
        }
    }

    return reconciledClosingIndicator;
}

fn unexpectedContentBeforeOpeningIndicator(
    unexpectedContentDeque: parserTypes.OpeningUnexpectedContentDeque,
    unexpectedContentPositionDeque: parserTypes.OpeningUnexpectedContentPositionDeque,
    openingIndicatorPosition: parserTypes.Position,
) ?openingIndicator.Record.UnexpectedContent {
    if (unexpectedContentDeque.front()) |unexpectedContent| {
        if (unexpectedContentPositionDeque.front()) |unexpectedContentPosition| {
            if (unexpectedContentPosition.unexpectedContentPosition.columnNumber <
                openingIndicatorPosition.columnNumber)
            {
                return unexpectedContent;
            }
        }
    }
    return null;
}

fn unexpectedContentBeforeClosingIndicator(
    unexpectedContentDeque: parserTypes.ClosingUnexpectedContentDeque,
    unexpectedContentPositionDeque: parserTypes.ClosingUnexpectedContentPositionDeque,
    closingIndicatorPosition: parserTypes.Position,
) ?closingIndicator.Record.UnexpectedContent {
    if (unexpectedContentDeque.front()) |unexpectedContent| {
        if (unexpectedContentPositionDeque.front()) |unexpectedContentPosition| {
            if (unexpectedContentPosition.unexpectedContentPosition.columnNumber <
                closingIndicatorPosition.columnNumber)
            {
                return unexpectedContent;
            }
        }
    }
    return null;
}
