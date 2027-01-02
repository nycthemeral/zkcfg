const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const parserTypes = @import("../types/parser-types.zig");
const reconciled = @import("../records/reconciled.zig");

pub fn validateKey(
    decodedKey: decodeTypes.DecodedSource,
) reconciled.KeyValuePairError!decodeTypes.DecodedSource {
    var keyDeque: parserTypes.CodePointDeque =
        parserTypes.KeyDeque.fromVarCodePoints(decodedKey.codePoints.items);

    if (keyDeque.front()) |firstKey| {
        if (frontmatterTypes.Frontmatter.Rules.prohibitsLeadingWhitespace and
            (firstKey == parserTypes.Whitespace.space or
                firstKey == parserTypes.Whitespace.tab))
        {
            return reconciled.KeyValuePairError.KeyStartsWithLeadingWhitespace;
        }
        if (firstKey ==
            frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.first)
        {
            return reconciled.KeyValuePairError.KeyStartsWithClosingIndicator;
        }
    } else if (frontmatterTypes.Frontmatter.Rules.prohibitsEmptyKey) {
        return reconciled.KeyValuePairError.EmptyKey;
    }

    while (keyDeque.popFront()) |key| {
        if (key == parserTypes.LineEnding.lineFeed or
            key == parserTypes.LineEnding.carriageReturn)
        {
            return reconciled.KeyValuePairError.KeyContainsLineEnding;
        }
        if (key == frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
            keyDeque.front() == frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space)
        {
            return reconciled.KeyValuePairError.KeyContainsSeparator;
        }
    }

    return decodedKey;
}

pub fn validateValue(
    decodedValue: decodeTypes.DecodedSource,
) reconciled.KeyValuePairError!decodeTypes.DecodedSource {
    var valueDeque: parserTypes.CodePointDeque =
        parserTypes.KeyDeque.fromVarCodePoints(decodedValue.codePoints.items);

    if (frontmatterTypes.Frontmatter.Rules.prohibitsEmptyValue and
        valueDeque.front() == null)
    {
        return reconciled.KeyValuePairError.EmptyValue;
    }

    while (valueDeque.popFront()) |value| {
        if (value == parserTypes.LineEnding.lineFeed or
            value == parserTypes.LineEnding.carriageReturn)
        {
            return reconciled.KeyValuePairError.ValueContainsLineEnding;
        }
    }

    return decodedValue;
}

pub fn validateEncoding(
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) reconciled.EncodingFaultError!reconciled.ZkcfgRecord {
    for (reconciledZkcfgRecord.slots.items) |reconciledSlot| {
        var faultOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
            reconciledSlot.faultReplacementOrigins.iterator();
        while (faultOriginIterator.next()) |faultOrigin| {
            if (faultOrigin.utf8 != null) {
                return reconciled.EncodingFaultError.Utf8Fault;
            }
            if (faultOrigin.utf16 != null) {
                return reconciled.EncodingFaultError.Utf16Fault;
            }
            if (faultOrigin.utf32 != null) {
                return reconciled.EncodingFaultError.Utf32Fault;
            }
            if (faultOrigin.utf16TrailingBytes != null or
                faultOrigin.utf32TrailingBytes != null)
            {
                return reconciled.EncodingFaultError.TrailingBytes;
            }
        }
    }
    return reconciledZkcfgRecord;
}

pub fn collectEncodingFaults(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) !reconciled.EncodingFaultEntries {
    var collectedFaults: reconciled.EncodingFaultList =
        reconciled.EncodingFaultList.init(reconciledZkcfgRecord);

    for (collectedFaults.slots.items) |reconciledSlot| {
        var faultOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
            reconciledSlot.faultReplacementOrigins.iterator();
        while (faultOriginIterator.next()) |faultOrigin| {
            if (faultOrigin.utf8 != null or
                faultOrigin.utf16 != null or
                faultOrigin.utf32 != null or
                faultOrigin.utf16TrailingBytes != null or
                faultOrigin.utf32TrailingBytes != null)
            {
                try collectedFaults.entries.append(
                    allocator,
                    reconciled.EncodingFault{
                        .position = reconciledSlot.position,
                        .utf8 = faultOrigin.utf8,
                        .utf16 = faultOrigin.utf16,
                        .utf32 = faultOrigin.utf32,
                        .utf16TrailingBytes = faultOrigin.utf16TrailingBytes,
                        .utf32TrailingBytes = faultOrigin.utf32TrailingBytes,
                    },
                );
            }
        }
    }

    return collectedFaults.entries;
}
