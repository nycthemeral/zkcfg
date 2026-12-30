const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");
const parserTypes = @import("../types/parser-types.zig");
const frontmatter = @import("../records/frontmatter.zig");
const leadingWhitespace = @import("../records/leading-whitespace.zig");
const lineEnding = @import("../records/line-ending.zig");
const precedingLineEnding = @import("../records/preceding-line-ending.zig");
const precedingContent = @import("../records/preceding-content.zig");
const postLineEnding = @import("../records/post-line-ending.zig");
const postContent = @import("../records/post-content.zig");
const reconciled = @import("../records/reconciled.zig");
const reconcileIndicator = @import("reconcile-indicator.zig");

pub fn reconcileZkcfgRecord(
    allocator: std.mem.Allocator,
    parseResult: frontmatter.Result,
) !reconciled.ZkcfgRecord {
    var reconciledZkcfgRecord: reconciled.ZkcfgRecord = reconciled.ZkcfgRecord.init(parseResult);
    var leadingWhitespaceDeque: parserTypes.LeadingWhitespaceRecordDeque =
        parserTypes.LeadingWhitespaceDeque.fromFrontmatter(parseResult.frontmatter);
    var lineEndingsDeque: parserTypes.LineEndingRecordDeque =
        parserTypes.LineEndingDeque.fromFrontmatter(parseResult.frontmatter);
    var precedingLineEndingsDeque: parserTypes.PrecedingLineEndingRecordDeque =
        parserTypes.PrecedingLineEndingDeque.fromFrontmatter(parseResult.frontmatter);
    var precedingContentDeque: parserTypes.PrecedingContentRecordDeque =
        parserTypes.PrecedingContentDeque.fromFrontmatter(parseResult.frontmatter);
    var postLineEndingsDeque: parserTypes.PostLineEndingRecordDeque =
        parserTypes.PostLineEndingDeque.fromFrontmatter(parseResult.frontmatter);
    var postContentDeque: parserTypes.PostContentRecordDeque =
        parserTypes.PostContentDeque.fromFrontmatter(parseResult.frontmatter);
    var slotsDeque: parserTypes.ZkcfgRecordDeque =
        parserTypes.SlotDeque.fromFrontmatter(parseResult.frontmatter);
    var faultReplacementOriginsDeque: decodeTypes.FaultReplacementOriginDeque =
        parseResult.faultReplacementOrigins;

    while (earliestFrontPosition(
        leadingWhitespaceDeque.front(),
        lineEndingsDeque.front(),
        precedingLineEndingsDeque.front(),
        precedingContentDeque.front(),
        postLineEndingsDeque.front(),
        postContentDeque.front(),
        slotsDeque.front(),
    )) |nextPosition| {
        if (leadingWhitespacePosition(leadingWhitespaceDeque.front())) |frontPosition| {
            if (frontPosition.lineNumber == nextPosition.lineNumber and
                frontPosition.columnNumber == nextPosition.columnNumber)
            {
                if (leadingWhitespaceDeque.popFront()) |leadingWhitespaceRecord| {
                    var reconciledSlot: reconciled.Slot = reconciled.Slot.init(nextPosition);
                    reconciledSlot.leadingWhitespace = leadingWhitespaceRecord;
                    try reconciledZkcfgRecord.slots.append(allocator, reconciledSlot);
                }
            }
        }
        if (lineEndingPosition(lineEndingsDeque.front())) |frontPosition| {
            if (frontPosition.lineNumber == nextPosition.lineNumber and
                frontPosition.columnNumber == nextPosition.columnNumber)
            {
                if (lineEndingsDeque.popFront()) |lineEndingRecord| {
                    var reconciledSlot: reconciled.Slot = reconciled.Slot.init(nextPosition);
                    reconciledSlot.lineEnding = lineEndingRecord;
                    try reconciledZkcfgRecord.slots.append(allocator, reconciledSlot);
                }
            }
        }
        if (precedingLineEndingPosition(precedingLineEndingsDeque.front())) |frontPosition| {
            if (frontPosition.lineNumber == nextPosition.lineNumber and
                frontPosition.columnNumber == nextPosition.columnNumber)
            {
                if (precedingLineEndingsDeque.popFront()) |precedingLineEndingRecord| {
                    var reconciledSlot: reconciled.Slot = reconciled.Slot.init(nextPosition);
                    reconciledSlot.precedingLineEnding = precedingLineEndingRecord;
                    try reconciledZkcfgRecord.slots.append(allocator, reconciledSlot);
                }
            }
        }
        if (precedingContentPosition(precedingContentDeque.front())) |frontPosition| {
            if (frontPosition.lineNumber == nextPosition.lineNumber and
                frontPosition.columnNumber == nextPosition.columnNumber)
            {
                if (precedingContentDeque.popFront()) |precedingContentRecord| {
                    var reconciledSlot: reconciled.Slot = reconciled.Slot.init(nextPosition);
                    reconciledSlot.precedingContent = precedingContentRecord;
                    if (precedingContentRecord.precedingContent ==
                        std.unicode.replacement_character)
                    {
                        if (faultReplacementOriginsDeque.popFront()) |faultOrigin| {
                            try reconciledSlot.faultReplacementOrigins.pushBack(
                                allocator,
                                faultOrigin,
                            );
                        }
                    }
                    try reconciledZkcfgRecord.slots.append(allocator, reconciledSlot);
                }
            }
        }
        if (postLineEndingPosition(postLineEndingsDeque.front())) |frontPosition| {
            if (frontPosition.lineNumber == nextPosition.lineNumber and
                frontPosition.columnNumber == nextPosition.columnNumber)
            {
                if (postLineEndingsDeque.popFront()) |postLineEndingRecord| {
                    var reconciledSlot: reconciled.Slot = reconciled.Slot.init(nextPosition);
                    reconciledSlot.postLineEnding = postLineEndingRecord;
                    try reconciledZkcfgRecord.slots.append(allocator, reconciledSlot);
                }
            }
        }
        if (postContentPosition(postContentDeque.front())) |frontPosition| {
            if (frontPosition.lineNumber == nextPosition.lineNumber and
                frontPosition.columnNumber == nextPosition.columnNumber)
            {
                if (postContentDeque.popFront()) |postContentRecord| {
                    var reconciledSlot: reconciled.Slot = reconciled.Slot.init(nextPosition);
                    reconciledSlot.postContent = postContentRecord;
                    if (postContentRecord.postContent == std.unicode.replacement_character) {
                        if (faultReplacementOriginsDeque.popFront()) |faultOrigin| {
                            try reconciledSlot.faultReplacementOrigins.pushBack(
                                allocator,
                                faultOrigin,
                            );
                        }
                    }
                    try reconciledZkcfgRecord.slots.append(allocator, reconciledSlot);
                }
            }
        }
        if (slotPosition(slotsDeque.front())) |frontPosition| {
            if (frontPosition.lineNumber == nextPosition.lineNumber and
                frontPosition.columnNumber == nextPosition.columnNumber)
            {
                if (slotsDeque.popFront()) |frontmatterSlot| {
                    if (frontmatterSlot.openingIndicator) |openingIndicatorRecord| {
                        var reconciledSlot: reconciled.Slot = reconciled.Slot.init(nextPosition);
                        reconciledSlot.openingIndicator =
                            try reconcileIndicator.reconcileOpeningIndicator(
                                allocator,
                                frontmatterSlot.slotChain,
                                openingIndicatorRecord,
                            );
                        for (openingIndicatorRecord.unexpectedContent.items) |unexpectedContent| {
                            if (unexpectedContent.unexpectedContent ==
                                std.unicode.replacement_character)
                            {
                                if (faultReplacementOriginsDeque.popFront()) |faultOrigin| {
                                    try reconciledSlot.faultReplacementOrigins.pushBack(
                                        allocator,
                                        faultOrigin,
                                    );
                                }
                            }
                        }
                        try reconciledZkcfgRecord.slots.append(allocator, reconciledSlot);
                    } else if (frontmatterSlot.keyValuePair) |keyValuePairRecord| {
                        var reconciledSlot: reconciled.Slot = reconciled.Slot.init(nextPosition);
                        reconciledSlot.keyValuePair = reconciled.KeyValuePair{
                            .slotChain = frontmatterSlot.slotChain,
                            .key = keyValuePairRecord.key,
                            .colon = keyValuePairRecord.colon,
                            .space = keyValuePairRecord.space,
                            .value = keyValuePairRecord.value,
                        };
                        for (keyValuePairRecord.key.items) |key| {
                            if (key == std.unicode.replacement_character) {
                                if (faultReplacementOriginsDeque.popFront()) |faultOrigin| {
                                    try reconciledSlot.faultReplacementOrigins.pushBack(
                                        allocator,
                                        faultOrigin,
                                    );
                                }
                            }
                        }
                        for (keyValuePairRecord.value.items) |value| {
                            if (value == std.unicode.replacement_character) {
                                if (faultReplacementOriginsDeque.popFront()) |faultOrigin| {
                                    try reconciledSlot.faultReplacementOrigins.pushBack(
                                        allocator,
                                        faultOrigin,
                                    );
                                }
                            }
                        }
                        try reconciledZkcfgRecord.slots.append(allocator, reconciledSlot);
                    } else if (frontmatterSlot.closingIndicator) |closingIndicatorRecord| {
                        var reconciledSlot: reconciled.Slot = reconciled.Slot.init(nextPosition);
                        reconciledSlot.closingIndicator =
                            try reconcileIndicator.reconcileClosingIndicator(
                                allocator,
                                frontmatterSlot.slotChain,
                                closingIndicatorRecord,
                            );
                        for (closingIndicatorRecord.unexpectedContent.items) |unexpectedContent| {
                            if (unexpectedContent.unexpectedContent ==
                                std.unicode.replacement_character)
                            {
                                if (faultReplacementOriginsDeque.popFront()) |faultOrigin| {
                                    try reconciledSlot.faultReplacementOrigins.pushBack(
                                        allocator,
                                        faultOrigin,
                                    );
                                }
                            }
                        }
                        try reconciledZkcfgRecord.slots.append(allocator, reconciledSlot);
                    }
                }
            }
        }
    }

    return reconciledZkcfgRecord;
}

fn earliestFrontPosition(
    leadingWhitespaceRecord: ?leadingWhitespace.Record,
    lineEndingRecord: ?lineEnding.Record,
    precedingLineEndingRecord: ?precedingLineEnding.Record,
    precedingContentRecord: ?precedingContent.Record,
    postLineEndingRecord: ?postLineEnding.Record,
    postContentRecord: ?postContent.Record,
    frontmatterSlot: ?parserTypes.ZkcfgRecord,
) ?parserTypes.Position {
    return earlierPosition(
        earlierPosition(
            earlierPosition(
                earlierPosition(
                    earlierPosition(
                        earlierPosition(
                            leadingWhitespacePosition(leadingWhitespaceRecord),
                            lineEndingPosition(lineEndingRecord),
                        ),
                        precedingLineEndingPosition(precedingLineEndingRecord),
                    ),
                    precedingContentPosition(precedingContentRecord),
                ),
                postLineEndingPosition(postLineEndingRecord),
            ),
            postContentPosition(postContentRecord),
        ),
        slotPosition(frontmatterSlot),
    );
}

fn earlierPosition(
    currentPosition: ?parserTypes.Position,
    candidatePosition: ?parserTypes.Position,
) ?parserTypes.Position {
    if (candidatePosition) |nextCandidatePosition| {
        if (currentPosition) |existingPosition| {
            if (nextCandidatePosition.lineNumber < existingPosition.lineNumber) {
                return nextCandidatePosition;
            }
            if (nextCandidatePosition.lineNumber == existingPosition.lineNumber and
                nextCandidatePosition.columnNumber < existingPosition.columnNumber)
            {
                return nextCandidatePosition;
            }
            return existingPosition;
        }
        return nextCandidatePosition;
    }
    return currentPosition;
}

fn leadingWhitespacePosition(
    leadingWhitespaceRecord: ?leadingWhitespace.Record,
) ?parserTypes.Position {
    if (leadingWhitespaceRecord) |recognizedLeadingWhitespace| {
        if (recognizedLeadingWhitespace.spacePosition) |spacePosition| return spacePosition;
        return recognizedLeadingWhitespace.tabPosition;
    }
    return null;
}

fn lineEndingPosition(
    lineEndingRecord: ?lineEnding.Record,
) ?parserTypes.Position {
    if (lineEndingRecord) |recognizedLineEnding| {
        if (recognizedLineEnding.carriageReturnPosition) |carriageReturnPosition| {
            return carriageReturnPosition;
        }
        return recognizedLineEnding.lineFeedPosition;
    }
    return null;
}

fn precedingLineEndingPosition(
    precedingLineEndingRecord: ?precedingLineEnding.Record,
) ?parserTypes.Position {
    if (precedingLineEndingRecord) |recognizedPrecedingLineEnding| {
        if (recognizedPrecedingLineEnding.carriageReturnPosition) |carriageReturnPosition| {
            return carriageReturnPosition;
        }
        return recognizedPrecedingLineEnding.lineFeedPosition;
    }
    return null;
}

fn precedingContentPosition(
    precedingContentRecord: ?precedingContent.Record,
) ?parserTypes.Position {
    if (precedingContentRecord) |recognizedPrecedingContent| {
        return recognizedPrecedingContent.precedingContentPosition;
    }
    return null;
}

fn postLineEndingPosition(
    postLineEndingRecord: ?postLineEnding.Record,
) ?parserTypes.Position {
    if (postLineEndingRecord) |recognizedPostLineEnding| {
        if (recognizedPostLineEnding.carriageReturnPosition) |carriageReturnPosition| {
            return carriageReturnPosition;
        }
        return recognizedPostLineEnding.lineFeedPosition;
    }
    return null;
}

fn postContentPosition(
    postContentRecord: ?postContent.Record,
) ?parserTypes.Position {
    if (postContentRecord) |recognizedPostContent| {
        return recognizedPostContent.postContentPosition;
    }
    return null;
}

fn slotPosition(
    frontmatterSlot: ?parserTypes.ZkcfgRecord,
) ?parserTypes.Position {
    if (frontmatterSlot) |recognizedSlot| {
        if (recognizedSlot.openingIndicator) |openingIndicatorRecord| {
            if (openingIndicatorRecord.openingIndicatorFirstPosition) |firstOpeningIndicatorPosition| {
                return firstOpeningIndicatorPosition;
            }
            if (openingIndicatorRecord.openingIndicatorSecondPosition) |secondOpeningIndicatorPosition| {
                return secondOpeningIndicatorPosition;
            }
            if (openingIndicatorRecord.openingIndicatorThirdPosition) |thirdOpeningIndicatorPosition| {
                return thirdOpeningIndicatorPosition;
            }
            return firstOpeningUnexpectedContentPosition(
                parserTypes.OpeningIndicatorUnexpectedContentPositionDeque.fromOpeningIndicator(
                    openingIndicatorRecord,
                ),
            );
        }
        if (recognizedSlot.keyValuePair) |keyValuePairRecord| {
            return keyValuePairRecord.keyValuePairLocation.beginning;
        }
        if (recognizedSlot.closingIndicator) |closingIndicatorRecord| {
            if (closingIndicatorRecord.closingIndicatorFirstPosition) |firstClosingIndicatorPosition| {
                return firstClosingIndicatorPosition;
            }
            if (closingIndicatorRecord.closingIndicatorSecondPosition) |secondClosingIndicatorPosition| {
                return secondClosingIndicatorPosition;
            }
            if (closingIndicatorRecord.closingIndicatorThirdPosition) |thirdClosingIndicatorPosition| {
                return thirdClosingIndicatorPosition;
            }
            return firstClosingUnexpectedContentPosition(
                parserTypes.ClosingIndicatorUnexpectedContentPositionDeque.fromClosingIndicator(
                    closingIndicatorRecord,
                ),
            );
        }
    }
    return null;
}

fn firstOpeningUnexpectedContentPosition(
    unexpectedContentPositionDeque: parserTypes.OpeningUnexpectedContentPositionDeque,
) ?parserTypes.Position {
    if (unexpectedContentPositionDeque.front()) |unexpectedContentPosition| {
        return unexpectedContentPosition.unexpectedContentPosition;
    }
    return null;
}

fn firstClosingUnexpectedContentPosition(
    unexpectedContentPositionDeque: parserTypes.ClosingUnexpectedContentPositionDeque,
) ?parserTypes.Position {
    if (unexpectedContentPositionDeque.front()) |unexpectedContentPosition| {
        return unexpectedContentPosition.unexpectedContentPosition;
    }
    return null;
}
