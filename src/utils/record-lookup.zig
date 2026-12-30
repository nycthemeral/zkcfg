const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");
const encodeTypes = @import("../types/encode-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const parserTypes = @import("../types/parser-types.zig");
const lineEnding = @import("../records/line-ending.zig");
const reconciled = @import("../records/reconciled.zig");
const decode = @import("../decode/zkcfg-decode.zig");
const recordValidation = @import("record-validation.zig");

pub fn getKeyValuePair(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    key: decodeTypes.Bytes,
) !?decodeTypes.Bytes {
    return try findKeyValuePair(
        allocator,
        reconciledZkcfgRecord,
        try decode.decodeUtf8Bytes(allocator, key),
    );
}

pub fn replaceKeyValuePair(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    key: decodeTypes.Bytes,
    value: decodeTypes.Bytes,
) !reconciled.ZkcfgRecord {
    return try rebuildWithUpdatedKeyValuePair(
        allocator,
        reconciledZkcfgRecord,
        try decode.decodeUtf8Bytes(allocator, key),
        try recordValidation.validateValue(
            try decode.decodeUtf8Bytes(allocator, value),
        ),
    );
}

pub fn appendKeyValuePair(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    key: decodeTypes.Bytes,
    value: decodeTypes.Bytes,
) !reconciled.ZkcfgRecord {
    return try insertKeyValuePair(
        allocator,
        reconciledZkcfgRecord,
        try recordValidation.validateKey(
            try decode.decodeUtf8Bytes(allocator, key),
        ),
        try recordValidation.validateValue(
            try decode.decodeUtf8Bytes(allocator, value),
        ),
    );
}

fn findKeyValuePair(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    decodedKey: decodeTypes.DecodedSource,
) !?decodeTypes.Bytes {
    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        if (reconciledSlot.keyValuePair) |recordedKeyValuePair| {
            if (matchKey(decodedKey, recordedKeyValuePair)) |matchedKeyValuePair| {
                var writer: encodeTypes.ByteWriter = encodeTypes.ByteWriter.init(allocator);
                var valueFaultOrigins: decodeTypes.FaultReplacementOriginDeque =
                    skipKeyFaultOrigins(matchedKeyValuePair, reconciledSlot);
                for (matchedKeyValuePair.value.items) |matchedValue| {
                    if (matchedValue == std.unicode.replacement_character) {
                        if (valueFaultOrigins.popFront()) |faultOrigin| {
                            if (faultOrigin.utf8) |utf8Fault| {
                                try writer.writer.writeByte(utf8Fault);
                            } else {
                                try writer.writer.printUnicodeCodepoint(matchedValue);
                            }
                        } else {
                            try writer.writer.printUnicodeCodepoint(matchedValue);
                        }
                    } else {
                        try writer.writer.printUnicodeCodepoint(matchedValue);
                    }
                }
                return writer.written();
            }
        }
    }

    return null;
}

fn skipKeyFaultOrigins(
    matchedKeyValuePair: reconciled.KeyValuePair,
    reconciledSlot: reconciled.Slot,
) decodeTypes.FaultReplacementOriginDeque {
    var faultOriginDeque: decodeTypes.FaultReplacementOriginDeque =
        reconciledSlot.faultReplacementOrigins;
    for (matchedKeyValuePair.key.items) |matchedKey| {
        if (matchedKey == std.unicode.replacement_character) {
            if (faultOriginDeque.popFront() == null) {
                return faultOriginDeque;
            }
        }
    }
    return faultOriginDeque;
}

fn rebuildWithUpdatedKeyValuePair(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    decodedKey: decodeTypes.DecodedSource,
    decodedValue: decodeTypes.DecodedSource,
) !reconciled.ZkcfgRecord {
    var updatedRecord: reconciled.ZkcfgRecord =
        reconciled.ZkcfgRecord.initFromRecord(reconciledZkcfgRecord);

    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        if (reconciledSlot.keyValuePair) |recordedKeyValuePair| {
            if (matchKey(decodedKey, recordedKeyValuePair)) |matchedKeyValuePair| {
                var updatedSlot: reconciled.Slot = reconciled.Slot.init(reconciledSlot.position);
                updatedSlot.keyValuePair = reconciled.KeyValuePair{
                    .slotChain = matchedKeyValuePair.slotChain,
                    .key = matchedKeyValuePair.key,
                    .colon = matchedKeyValuePair.colon,
                    .space = matchedKeyValuePair.space,
                    .value = decodedValue.codePoints,
                };
                var keyFaultOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
                    reconciledSlot.faultReplacementOrigins.iterator();
                for (matchedKeyValuePair.key.items) |matchedKey| {
                    if (matchedKey == std.unicode.replacement_character) {
                        if (keyFaultOriginIterator.next()) |keyFaultOrigin| {
                            try updatedSlot.faultReplacementOrigins.pushBack(
                                allocator,
                                keyFaultOrigin,
                            );
                        }
                    }
                }
                var valueFaultOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
                    decodedValue.faultReplacementOrigins.iterator();
                while (valueFaultOriginIterator.next()) |valueFaultOrigin| {
                    try updatedSlot.faultReplacementOrigins.pushBack(
                        allocator,
                        valueFaultOrigin,
                    );
                }
                try updatedRecord.slots.append(allocator, updatedSlot);
            } else {
                try updatedRecord.slots.append(allocator, reconciledSlot);
            }
        } else {
            try updatedRecord.slots.append(allocator, reconciledSlot);
        }
    }

    return updatedRecord;
}

fn matchKey(
    decodedKey: decodeTypes.DecodedSource,
    recordedKeyValuePair: reconciled.KeyValuePair,
) ?reconciled.KeyValuePair {
    if (recordedKeyValuePair.colon !=
        frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon or
        recordedKeyValuePair.space !=
            frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space)
    {
        return null;
    }

    var targetKeyDeque: parserTypes.CodePointDeque =
        parserTypes.KeyDeque.fromVarCodePoints(decodedKey.codePoints.items);
    var recordedKeyDeque: parserTypes.CodePointDeque =
        parserTypes.KeyDeque.fromVarCodePoints(recordedKeyValuePair.key.items);

    while (recordedKeyDeque.popFront()) |recordedKey| {
        if (targetKeyDeque.popFront() != recordedKey) {
            return null;
        }
    }

    if (targetKeyDeque.front() != null) {
        return null;
    }

    return recordedKeyValuePair;
}

fn insertKeyValuePair(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    decodedKey: decodeTypes.DecodedSource,
    decodedValue: decodeTypes.DecodedSource,
) !reconciled.ZkcfgRecord {
    if (findMatchingKeyValuePair(reconciledZkcfgRecord, decodedKey) != null) {
        return try rebuildWithUpdatedKeyValuePair(
            allocator,
            reconciledZkcfgRecord,
            decodedKey,
            decodedValue,
        );
    }

    if (findClosingIndicator(reconciledZkcfgRecord) != null) {
        return try insertBeforeClosingIndicator(
            allocator,
            reconciledZkcfgRecord,
            decodedKey,
            decodedValue,
        );
    }

    if (findOpeningIndicator(reconciledZkcfgRecord) != null) {
        return try appendAtEnd(
            allocator,
            reconciledZkcfgRecord,
            decodedKey,
            decodedValue,
        );
    }

    return try appendFencedBlock(
        allocator,
        reconciledZkcfgRecord,
        decodedKey,
        decodedValue,
    );
}

fn insertBeforeClosingIndicator(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    decodedKey: decodeTypes.DecodedSource,
    decodedValue: decodeTypes.DecodedSource,
) !reconciled.ZkcfgRecord {
    var updatedRecord: reconciled.ZkcfgRecord =
        reconciled.ZkcfgRecord.initFromRecord(reconciledZkcfgRecord);

    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        if (findMatchingKeyValuePair(updatedRecord, decodedKey) == null and
            (reconciledSlot.closingIndicator != null or
                leadingWhitespaceBeforeClosingIndicator(
                    reconciledZkcfgRecord,
                    reconciledSlot,
                ) != null))
        {
            if (updatedRecord.slots.last()) |previousSlot| {
                if (previousSlot.lineEnding == null) {
                    try updatedRecord.slots.append(
                        allocator,
                        createLineEndingSlot(reconciledZkcfgRecord, reconciledSlot.position),
                    );
                }
            }
            try updatedRecord.slots.append(
                allocator,
                try createKeyValuePairSlot(
                    allocator,
                    updatedRecord.slots.items.len,
                    reconciledSlot.position,
                    decodedKey,
                    decodedValue,
                ),
            );
            try updatedRecord.slots.append(
                allocator,
                createLineEndingSlot(reconciledZkcfgRecord, reconciledSlot.position),
            );
        }
        try updatedRecord.slots.append(allocator, reconciledSlot);
    }

    return updatedRecord;
}

fn appendAtEnd(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    decodedKey: decodeTypes.DecodedSource,
    decodedValue: decodeTypes.DecodedSource,
) !reconciled.ZkcfgRecord {
    var updatedRecord: reconciled.ZkcfgRecord =
        reconciled.ZkcfgRecord.initFromRecord(reconciledZkcfgRecord);

    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        try updatedRecord.slots.append(allocator, reconciledSlot);
    }

    if (updatedRecord.slots.last()) |previousSlot| {
        if (previousSlot.lineEnding == null) {
            try updatedRecord.slots.append(
                allocator,
                createLineEndingSlot(reconciledZkcfgRecord, reconciledZkcfgRecord.bufferEnd),
            );
        }
    }

    try updatedRecord.slots.append(
        allocator,
        try createKeyValuePairSlot(
            allocator,
            updatedRecord.slots.items.len,
            reconciledZkcfgRecord.bufferEnd,
            decodedKey,
            decodedValue,
        ),
    );

    return updatedRecord;
}

fn appendFencedBlock(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    decodedKey: decodeTypes.DecodedSource,
    decodedValue: decodeTypes.DecodedSource,
) !reconciled.ZkcfgRecord {
    var updatedRecord: reconciled.ZkcfgRecord =
        reconciled.ZkcfgRecord.initFromRecord(reconciledZkcfgRecord);

    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        try updatedRecord.slots.append(allocator, reconciledSlot);
    }

    if (updatedRecord.slots.last()) |previousSlot| {
        if (previousSlot.lineEnding == null and previousSlot.precedingLineEnding == null) {
            try updatedRecord.slots.append(
                allocator,
                createLineEndingSlot(reconciledZkcfgRecord, reconciledZkcfgRecord.bufferEnd),
            );
        }
    }

    var openingIndicator: reconciled.OpeningIndicator = reconciled.OpeningIndicator.init(
        parserTypes.SlotChain.column0Slots.column0Chain(updatedRecord.slots.items.len),
    );
    openingIndicator.openingIndicatorFirst =
        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first;
    openingIndicator.openingIndicatorSecond =
        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.second;
    openingIndicator.openingIndicatorThird =
        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.third;
    var openingSlot: reconciled.Slot = reconciled.Slot.init(reconciledZkcfgRecord.bufferEnd);
    openingSlot.openingIndicator = openingIndicator;
    try updatedRecord.slots.append(allocator, openingSlot);

    try updatedRecord.slots.append(
        allocator,
        createLineEndingSlot(reconciledZkcfgRecord, reconciledZkcfgRecord.bufferEnd),
    );

    try updatedRecord.slots.append(
        allocator,
        try createKeyValuePairSlot(
            allocator,
            updatedRecord.slots.items.len,
            reconciledZkcfgRecord.bufferEnd,
            decodedKey,
            decodedValue,
        ),
    );

    try updatedRecord.slots.append(
        allocator,
        createLineEndingSlot(reconciledZkcfgRecord, reconciledZkcfgRecord.bufferEnd),
    );

    var closingIndicator: reconciled.ClosingIndicator = reconciled.ClosingIndicator.init(
        parserTypes.SlotChain.column0Slots.column0Chain(updatedRecord.slots.items.len),
    );
    closingIndicator.closingIndicatorFirst =
        frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.first;
    closingIndicator.closingIndicatorSecond =
        frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.second;
    closingIndicator.closingIndicatorThird =
        frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.third;
    var closingSlot: reconciled.Slot = reconciled.Slot.init(reconciledZkcfgRecord.bufferEnd);
    closingSlot.closingIndicator = closingIndicator;
    try updatedRecord.slots.append(allocator, closingSlot);

    return updatedRecord;
}

fn createKeyValuePairSlot(
    allocator: std.mem.Allocator,
    currentLen: usize,
    slotPosition: parserTypes.Position,
    decodedKey: decodeTypes.DecodedSource,
    decodedValue: decodeTypes.DecodedSource,
) !reconciled.Slot {
    var appendedSlot: reconciled.Slot = reconciled.Slot.init(slotPosition);
    appendedSlot.keyValuePair = reconciled.KeyValuePair{
        .slotChain = parserTypes.SlotChain.column0Slots.column0Chain(currentLen),
        .key = decodedKey.codePoints,
        .colon = frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon,
        .space = frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space,
        .value = decodedValue.codePoints,
    };
    var keyFaultOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
        decodedKey.faultReplacementOrigins.iterator();
    while (keyFaultOriginIterator.next()) |keyFaultOrigin| {
        try appendedSlot.faultReplacementOrigins.pushBack(allocator, keyFaultOrigin);
    }
    var valueFaultOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
        decodedValue.faultReplacementOrigins.iterator();
    while (valueFaultOriginIterator.next()) |valueFaultOrigin| {
        try appendedSlot.faultReplacementOrigins.pushBack(allocator, valueFaultOrigin);
    }
    return appendedSlot;
}

fn createLineEndingSlot(
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    slotPosition: parserTypes.Position,
) reconciled.Slot {
    var lineEndingSlot: reconciled.Slot = reconciled.Slot.init(slotPosition);
    lineEndingSlot.lineEnding = lineEnding.Record{
        .carriageReturn = findCarriageReturn(reconciledZkcfgRecord),
        .lineFeed = parserTypes.LineEnding.lineFeed,
    };
    return lineEndingSlot;
}

fn findMatchingKeyValuePair(
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    decodedKey: decodeTypes.DecodedSource,
) ?reconciled.KeyValuePair {
    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        if (reconciledSlot.keyValuePair) |recordedKeyValuePair| {
            if (matchKey(decodedKey, recordedKeyValuePair)) |matchedKeyValuePair| {
                return matchedKeyValuePair;
            }
        }
    }
    return null;
}

fn findClosingIndicator(
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) ?reconciled.ClosingIndicator {
    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        if (reconciledSlot.closingIndicator) |closingIndicatorRecord| {
            return closingIndicatorRecord;
        }
    }
    return null;
}

fn leadingWhitespaceBeforeClosingIndicator(
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    reconciledSlot: reconciled.Slot,
) ?reconciled.Slot {
    if (reconciledSlot.leadingWhitespace != null) {
        if (findClosingIndicatorPosition(reconciledZkcfgRecord)) |closingIndicatorPosition| {
            if (reconciledSlot.position.lineNumber == closingIndicatorPosition.lineNumber) {
                return reconciledSlot;
            }
        }
    }
    return null;
}

fn findClosingIndicatorPosition(
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) ?parserTypes.Position {
    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        if (reconciledSlot.closingIndicator != null) {
            return reconciledSlot.position;
        }
    }
    return null;
}

fn findOpeningIndicator(
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) ?reconciled.OpeningIndicator {
    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        if (reconciledSlot.openingIndicator) |openingIndicatorRecord| {
            return openingIndicatorRecord;
        }
    }
    return null;
}

fn findCarriageReturn(
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) ?parserTypes.CodePoint {
    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        if (reconciledSlot.lineEnding) |lineEndingRecord| {
            if (lineEndingRecord.carriageReturn) |carriageReturn| {
                if (lineEndingRecord.lineFeed != null) {
                    return carriageReturn;
                }
            }
        }
    }
    return null;
}
