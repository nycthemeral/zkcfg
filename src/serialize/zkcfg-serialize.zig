const std = @import("std");
const reconciled = @import("../records/reconciled.zig");
const serializeTypes = @import("../types/serialize-types.zig");

pub fn serializeZkcfgRecord(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) !serializeTypes.SerializedZkcfgRecord {
    var serializedZkcfgRecord: serializeTypes.SerializedZkcfgRecord =
        serializeTypes.SerializedZkcfgRecord.init(reconciledZkcfgRecord.byteOrderMark);

    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        if (reconciledSlot.leadingWhitespace) |serializedLeadingWhitespace| {
            if (serializedLeadingWhitespace.space) |space| {
                try serializedZkcfgRecord.codePoints.append(allocator, space);
            }
            if (serializedLeadingWhitespace.tab) |tab| {
                try serializedZkcfgRecord.codePoints.append(allocator, tab);
            }
        } else if (reconciledSlot.precedingContent) |serializedPrecedingContent| {
            if (serializedPrecedingContent.precedingContent) |precedingContent| {
                try serializedZkcfgRecord.codePoints.append(allocator, precedingContent);
            }
        } else if (reconciledSlot.precedingLineEnding) |serializedPrecedingLineEnding| {
            if (serializedPrecedingLineEnding.carriageReturn) |carriageReturn| {
                try serializedZkcfgRecord.codePoints.append(allocator, carriageReturn);
            }
            if (serializedPrecedingLineEnding.lineFeed) |lineFeed| {
                try serializedZkcfgRecord.codePoints.append(allocator, lineFeed);
            }
        } else if (reconciledSlot.openingIndicator) |serializedOpeningIndicator| {
            if (serializedOpeningIndicator.openingIndicatorFirst) |firstOpeningIndicator| {
                try serializedZkcfgRecord.codePoints.append(allocator, firstOpeningIndicator);
            }
            for (serializedOpeningIndicator.unexpectedContentAfterFirst.items) |unexpectedContent| {
                try serializedZkcfgRecord.codePoints.append(allocator, unexpectedContent.unexpectedContent);
            }
            if (serializedOpeningIndicator.openingIndicatorSecond) |secondOpeningIndicator| {
                try serializedZkcfgRecord.codePoints.append(allocator, secondOpeningIndicator);
            }
            for (serializedOpeningIndicator.unexpectedContentAfterSecond.items) |unexpectedContent| {
                try serializedZkcfgRecord.codePoints.append(allocator, unexpectedContent.unexpectedContent);
            }
            if (serializedOpeningIndicator.openingIndicatorThird) |thirdOpeningIndicator| {
                try serializedZkcfgRecord.codePoints.append(allocator, thirdOpeningIndicator);
            }
            for (serializedOpeningIndicator.unexpectedContentAfterThird.items) |unexpectedContent| {
                try serializedZkcfgRecord.codePoints.append(allocator, unexpectedContent.unexpectedContent);
            }
        } else if (reconciledSlot.lineEnding) |serializedLineEnding| {
            if (serializedLineEnding.carriageReturn) |carriageReturn| {
                try serializedZkcfgRecord.codePoints.append(allocator, carriageReturn);
            }
            if (serializedLineEnding.lineFeed) |lineFeed| {
                try serializedZkcfgRecord.codePoints.append(allocator, lineFeed);
            }
        } else if (reconciledSlot.keyValuePair) |serializedKeyValuePair| {
            for (serializedKeyValuePair.key.items) |key| {
                try serializedZkcfgRecord.codePoints.append(allocator, key);
            }
            if (serializedKeyValuePair.colon) |colon| {
                try serializedZkcfgRecord.codePoints.append(allocator, colon);
            }
            if (serializedKeyValuePair.space) |space| {
                try serializedZkcfgRecord.codePoints.append(allocator, space);
            }
            for (serializedKeyValuePair.value.items) |value| {
                try serializedZkcfgRecord.codePoints.append(allocator, value);
            }
        } else if (reconciledSlot.closingIndicator) |serializedClosingIndicator| {
            if (serializedClosingIndicator.closingIndicatorFirst) |firstClosingIndicator| {
                try serializedZkcfgRecord.codePoints.append(allocator, firstClosingIndicator);
            }
            for (serializedClosingIndicator.unexpectedContentAfterFirst.items) |unexpectedContent| {
                try serializedZkcfgRecord.codePoints.append(allocator, unexpectedContent.unexpectedContent);
            }
            if (serializedClosingIndicator.closingIndicatorSecond) |secondClosingIndicator| {
                try serializedZkcfgRecord.codePoints.append(allocator, secondClosingIndicator);
            }
            for (serializedClosingIndicator.unexpectedContentAfterSecond.items) |unexpectedContent| {
                try serializedZkcfgRecord.codePoints.append(allocator, unexpectedContent.unexpectedContent);
            }
            if (serializedClosingIndicator.closingIndicatorThird) |thirdClosingIndicator| {
                try serializedZkcfgRecord.codePoints.append(allocator, thirdClosingIndicator);
            }
            for (serializedClosingIndicator.unexpectedContentAfterThird.items) |unexpectedContent| {
                try serializedZkcfgRecord.codePoints.append(allocator, unexpectedContent.unexpectedContent);
            }
        } else if (reconciledSlot.postContent) |serializedPostContent| {
            if (serializedPostContent.postContent) |postContent| {
                try serializedZkcfgRecord.codePoints.append(allocator, postContent);
            }
        } else if (reconciledSlot.postLineEnding) |serializedPostLineEnding| {
            if (serializedPostLineEnding.carriageReturn) |carriageReturn| {
                try serializedZkcfgRecord.codePoints.append(allocator, carriageReturn);
            }
            if (serializedPostLineEnding.lineFeed) |lineFeed| {
                try serializedZkcfgRecord.codePoints.append(allocator, lineFeed);
            }
        }
    }

    serializedZkcfgRecord.faultReplacementOrigins = reconciledZkcfgRecord.faultReplacementOrigins;
    serializedZkcfgRecord.documentBuffer = serializedZkcfgRecord.codePoints.items;
    return serializedZkcfgRecord;
}
