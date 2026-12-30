const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const decodeTypes = @import("../types/decode-types.zig");

pub fn decodeSource(
    allocator: std.mem.Allocator,
    framedSource: decodeTypes.FramedSource,
) !decodeTypes.DecodedSource {
    if (framedSource.utf8) |utf8Source| {
        return try decodeUtf8(allocator, framedSource, utf8Source);
    }

    if (framedSource.utf16.front() != null) {
        return try decodeUtf16(allocator, framedSource);
    }

    if (framedSource.utf32.front() != null) {
        return try decodeUtf32(allocator, framedSource);
    }

    var decodedSource: decodeTypes.DecodedSource =
        decodeTypes.DecodedSource.init(framedSource.byteOrderMark);

    if (framedSource.utf16TrailingBytes.front() != null) {
        try decodedSource.codePoints.append(
            allocator,
            std.unicode.replacement_character,
        );
        try decodedSource.faultReplacementOrigins.pushBack(
            allocator,
            decodeTypes.FaultReplacementOrigin{
                .utf16TrailingBytes = framedSource.utf16TrailingBytes,
            },
        );
        decodedSource.trailingBytes = framedSource.utf16TrailingBytes;
        decodedSource.documentBuffer = decodedSource.codePoints.items;
    } else if (framedSource.utf32TrailingBytes.front() != null) {
        try decodedSource.codePoints.append(
            allocator,
            std.unicode.replacement_character,
        );
        try decodedSource.faultReplacementOrigins.pushBack(
            allocator,
            decodeTypes.FaultReplacementOrigin{
                .utf32TrailingBytes = framedSource.utf32TrailingBytes,
            },
        );
        decodedSource.trailingBytes = framedSource.utf32TrailingBytes;
        decodedSource.documentBuffer = decodedSource.codePoints.items;
    }

    return decodedSource;
}

fn decodeUtf8(
    allocator: std.mem.Allocator,
    framedSource: decodeTypes.FramedSource,
    utf8Source: decodeTypes.Bytes,
) !decodeTypes.DecodedSource {
    var decodedSource: decodeTypes.DecodedSource =
        decodeTypes.DecodedSource.init(framedSource.byteOrderMark);
    var reader: decodeTypes.ByteReader =
        decodeTypes.ByteReader.fixed(utf8Source);
    if (framedSource.byteOrderMark) |byteOrderMark| {
        reader.toss(byteOrderMark.len);
    }
    var sourceDeque: decodeTypes.ByteDeque =
        decodeTypes.ByteDequeView.fromVarBytes(reader.buffered());

    while (sourceDeque.popFront()) |firstByte| {
        if (std.ascii.isAscii(firstByte)) {
            try decodedSource.codePoints.append(allocator, firstByte);
        } else if (firstByte >= decodeTypes.Utf8Parameters.twoByteLeadMin and
            firstByte <= decodeTypes.Utf8Parameters.twoByteLeadMax)
        {
            if (validContinuation(sourceDeque.front()) != null) {
                if (sourceDeque.popFront()) |secondByte| {
                    try decodedSource.codePoints.append(
                        allocator,
                        combineTwoByte(firstByte, secondByte),
                    );
                }
            } else {
                try decodedSource.codePoints.append(allocator, std.unicode.replacement_character);
                try decodedSource.utf8Faults.pushBack(allocator, firstByte);
                try decodedSource.faultReplacementOrigins.pushBack(
                    allocator,
                    decodeTypes.FaultReplacementOrigin{ .utf8 = firstByte },
                );
            }
        } else if (firstByte >= decodeTypes.Utf8Parameters.threeByteLeadMin and
            firstByte <= decodeTypes.Utf8Parameters.threeByteLeadMax)
        {
            if (validSecondByte(firstByte, sourceDeque.front()) != null) {
                if (sourceDeque.popFront()) |secondByte| {
                    if (validContinuation(sourceDeque.front()) != null) {
                        if (sourceDeque.popFront()) |thirdByte| {
                            try decodedSource.codePoints.append(
                                allocator,
                                combineThreeByte(firstByte, secondByte, thirdByte),
                            );
                            if (decodedSource.codePoints.last() ==
                                std.unicode.replacement_character)
                            {
                                try decodedSource.faultReplacementOrigins.pushBack(
                                    allocator,
                                    decodeTypes.FaultReplacementOrigin{
                                        .codePoint = std.unicode.replacement_character,
                                    },
                                );
                            }
                        }
                    } else {
                        try decodedSource.codePoints.append(
                            allocator,
                            std.unicode.replacement_character,
                        );
                        try decodedSource.utf8Faults.pushBack(allocator, firstByte);
                        try decodedSource.faultReplacementOrigins.pushBack(
                            allocator,
                            decodeTypes.FaultReplacementOrigin{ .utf8 = firstByte },
                        );
                        try decodedSource.codePoints.append(
                            allocator,
                            std.unicode.replacement_character,
                        );
                        try decodedSource.utf8Faults.pushBack(allocator, secondByte);
                        try decodedSource.faultReplacementOrigins.pushBack(
                            allocator,
                            decodeTypes.FaultReplacementOrigin{ .utf8 = secondByte },
                        );
                    }
                }
            } else {
                try decodedSource.codePoints.append(allocator, std.unicode.replacement_character);
                try decodedSource.utf8Faults.pushBack(allocator, firstByte);
                try decodedSource.faultReplacementOrigins.pushBack(
                    allocator,
                    decodeTypes.FaultReplacementOrigin{ .utf8 = firstByte },
                );
            }
        } else if (firstByte >= decodeTypes.Utf8Parameters.fourByteLeadMin and
            firstByte <= decodeTypes.Utf8Parameters.fourByteLeadMax)
        {
            if (validSecondByte(firstByte, sourceDeque.front()) != null) {
                if (sourceDeque.popFront()) |secondByte| {
                    if (validContinuation(sourceDeque.front()) != null) {
                        if (sourceDeque.popFront()) |thirdByte| {
                            if (validContinuation(sourceDeque.front()) != null) {
                                if (sourceDeque.popFront()) |fourthByte| {
                                    try decodedSource.codePoints.append(
                                        allocator,
                                        combineFourByte(
                                            firstByte,
                                            secondByte,
                                            thirdByte,
                                            fourthByte,
                                        ),
                                    );
                                }
                            } else {
                                try decodedSource.codePoints.append(
                                    allocator,
                                    std.unicode.replacement_character,
                                );
                                try decodedSource.utf8Faults.pushBack(allocator, firstByte);
                                try decodedSource.faultReplacementOrigins.pushBack(
                                    allocator,
                                    decodeTypes.FaultReplacementOrigin{ .utf8 = firstByte },
                                );
                                try decodedSource.codePoints.append(
                                    allocator,
                                    std.unicode.replacement_character,
                                );
                                try decodedSource.utf8Faults.pushBack(allocator, secondByte);
                                try decodedSource.faultReplacementOrigins.pushBack(
                                    allocator,
                                    decodeTypes.FaultReplacementOrigin{ .utf8 = secondByte },
                                );
                                try decodedSource.codePoints.append(
                                    allocator,
                                    std.unicode.replacement_character,
                                );
                                try decodedSource.utf8Faults.pushBack(allocator, thirdByte);
                                try decodedSource.faultReplacementOrigins.pushBack(
                                    allocator,
                                    decodeTypes.FaultReplacementOrigin{ .utf8 = thirdByte },
                                );
                            }
                        }
                    } else {
                        try decodedSource.codePoints.append(
                            allocator,
                            std.unicode.replacement_character,
                        );
                        try decodedSource.utf8Faults.pushBack(allocator, firstByte);
                        try decodedSource.faultReplacementOrigins.pushBack(
                            allocator,
                            decodeTypes.FaultReplacementOrigin{ .utf8 = firstByte },
                        );
                        try decodedSource.codePoints.append(
                            allocator,
                            std.unicode.replacement_character,
                        );
                        try decodedSource.utf8Faults.pushBack(allocator, secondByte);
                        try decodedSource.faultReplacementOrigins.pushBack(
                            allocator,
                            decodeTypes.FaultReplacementOrigin{ .utf8 = secondByte },
                        );
                    }
                }
            } else {
                try decodedSource.codePoints.append(allocator, std.unicode.replacement_character);
                try decodedSource.utf8Faults.pushBack(allocator, firstByte);
                try decodedSource.faultReplacementOrigins.pushBack(
                    allocator,
                    decodeTypes.FaultReplacementOrigin{ .utf8 = firstByte },
                );
            }
        } else {
            try decodedSource.codePoints.append(allocator, std.unicode.replacement_character);
            try decodedSource.utf8Faults.pushBack(allocator, firstByte);
            try decodedSource.faultReplacementOrigins.pushBack(
                allocator,
                decodeTypes.FaultReplacementOrigin{ .utf8 = firstByte },
            );
        }
    }

    decodedSource.documentBuffer = decodedSource.codePoints.items;
    return decodedSource;
}

fn secondByteMin(firstByte: decodeTypes.Byte) decodeTypes.Byte {
    if (firstByte == decodeTypes.Utf8Parameters.threeByteLeadMin) {
        return decodeTypes.Utf8Parameters.threeByteOverlongMin;
    }
    if (firstByte == decodeTypes.Utf8Parameters.fourByteLeadMin) {
        return decodeTypes.Utf8Parameters.fourByteOverlongMin;
    }
    return decodeTypes.Utf8Parameters.continuationMin;
}

fn secondByteMax(firstByte: decodeTypes.Byte) decodeTypes.Byte {
    if (firstByte == decodeTypes.Utf8Parameters.threeByteSurrogateLead) {
        return decodeTypes.Utf8Parameters.threeByteSurrogateMax;
    }
    if (firstByte == decodeTypes.Utf8Parameters.fourByteLeadMax) {
        return decodeTypes.Utf8Parameters.fourByteMaxSecond;
    }
    return decodeTypes.Utf8Parameters.continuationMax;
}

fn validContinuation(candidateByte: ?decodeTypes.Byte) ?decodeTypes.Byte {
    if (candidateByte) |continuationByte| {
        if (continuationByte >= decodeTypes.Utf8Parameters.continuationMin and
            continuationByte <= decodeTypes.Utf8Parameters.continuationMax)
        {
            return continuationByte;
        }
    }
    return null;
}

fn validSecondByte(
    firstByte: decodeTypes.Byte,
    candidateByte: ?decodeTypes.Byte,
) ?decodeTypes.Byte {
    if (candidateByte) |secondByte| {
        if (secondByte >= secondByteMin(firstByte) and
            secondByte <= secondByteMax(firstByte))
        {
            return secondByte;
        }
    }
    return null;
}

fn combineTwoByte(
    firstByte: parserTypes.CodePoint,
    secondByte: parserTypes.CodePoint,
) parserTypes.CodePoint {
    return ((firstByte & decodeTypes.Utf8Parameters.twoByteLeadMask) <<
        decodeTypes.Utf8Parameters.continuationShift) |
        (secondByte & decodeTypes.Utf8Parameters.continuationMask);
}

fn combineThreeByte(
    firstByte: parserTypes.CodePoint,
    secondByte: parserTypes.CodePoint,
    thirdByte: parserTypes.CodePoint,
) parserTypes.CodePoint {
    return ((((firstByte & decodeTypes.Utf8Parameters.threeByteLeadMask) <<
        decodeTypes.Utf8Parameters.continuationShift) |
        (secondByte & decodeTypes.Utf8Parameters.continuationMask)) <<
        decodeTypes.Utf8Parameters.continuationShift) |
        (thirdByte & decodeTypes.Utf8Parameters.continuationMask);
}

fn combineFourByte(
    firstByte: parserTypes.CodePoint,
    secondByte: parserTypes.CodePoint,
    thirdByte: parserTypes.CodePoint,
    fourthByte: parserTypes.CodePoint,
) parserTypes.CodePoint {
    return ((((((firstByte & decodeTypes.Utf8Parameters.fourByteLeadMask) <<
        decodeTypes.Utf8Parameters.continuationShift) |
        (secondByte & decodeTypes.Utf8Parameters.continuationMask)) <<
        decodeTypes.Utf8Parameters.continuationShift) |
        (thirdByte & decodeTypes.Utf8Parameters.continuationMask)) <<
        decodeTypes.Utf8Parameters.continuationShift) |
        (fourthByte & decodeTypes.Utf8Parameters.continuationMask);
}

fn decodeUtf16(
    allocator: std.mem.Allocator,
    framedSource: decodeTypes.FramedSource,
) !decodeTypes.DecodedSource {
    var decodedSource: decodeTypes.DecodedSource =
        decodeTypes.DecodedSource.init(framedSource.byteOrderMark);
    var sourceDeque: decodeTypes.WordDeque = framedSource.utf16;

    while (sourceDeque.popFront()) |firstWord| {
        if (std.unicode.utf16IsHighSurrogate(firstWord)) {
            if (sourceDeque.front()) |secondWord| {
                if (std.unicode.utf16IsLowSurrogate(secondWord)) {
                    if (sourceDeque.popFront()) |lowSurrogate| {
                        try decodedSource.codePoints.append(
                            allocator,
                            decodeTypes.Utf16SurrogateParameters.supplementaryOffset +
                                ((firstWord -
                                    decodeTypes.Utf16SurrogateParameters.highSurrogateBase) <<
                                    decodeTypes.Utf16SurrogateParameters.highSurrogateShift) +
                                (lowSurrogate -
                                    decodeTypes.Utf16SurrogateParameters.lowSurrogateBase),
                        );
                    }
                } else {
                    try decodedSource.codePoints.append(
                        allocator,
                        std.unicode.replacement_character,
                    );
                    try decodedSource.faultReplacementOrigins.pushBack(
                        allocator,
                        decodeTypes.FaultReplacementOrigin{
                            .utf16 = firstWord,
                        },
                    );
                    try decodedSource.utf16Faults.pushBack(allocator, firstWord);
                }
            } else {
                try decodedSource.codePoints.append(
                    allocator,
                    std.unicode.replacement_character,
                );
                try decodedSource.faultReplacementOrigins.pushBack(
                    allocator,
                    decodeTypes.FaultReplacementOrigin{
                        .utf16 = firstWord,
                    },
                );
                try decodedSource.utf16Faults.pushBack(allocator, firstWord);
            }
        } else if (std.unicode.utf16IsLowSurrogate(firstWord)) {
            try decodedSource.codePoints.append(
                allocator,
                std.unicode.replacement_character,
            );
            try decodedSource.faultReplacementOrigins.pushBack(
                allocator,
                decodeTypes.FaultReplacementOrigin{
                    .utf16 = firstWord,
                },
            );
            try decodedSource.utf16Faults.pushBack(allocator, firstWord);
        } else {
            try decodedSource.codePoints.append(allocator, firstWord);
            if (firstWord == std.unicode.replacement_character) {
                try decodedSource.faultReplacementOrigins.pushBack(
                    allocator,
                    decodeTypes.FaultReplacementOrigin{
                        .codePoint = firstWord,
                    },
                );
            }
        }
    }

    if (framedSource.utf16TrailingBytes.front() != null) {
        try decodedSource.codePoints.append(
            allocator,
            std.unicode.replacement_character,
        );
        try decodedSource.faultReplacementOrigins.pushBack(
            allocator,
            decodeTypes.FaultReplacementOrigin{
                .utf16TrailingBytes = framedSource.utf16TrailingBytes,
            },
        );
        decodedSource.trailingBytes = framedSource.utf16TrailingBytes;
    }

    decodedSource.documentBuffer = decodedSource.codePoints.items;
    return decodedSource;
}

fn decodeUtf32(
    allocator: std.mem.Allocator,
    framedSource: decodeTypes.FramedSource,
) !decodeTypes.DecodedSource {
    var decodedSource: decodeTypes.DecodedSource =
        decodeTypes.DecodedSource.init(framedSource.byteOrderMark);
    var sourceDeque: decodeTypes.PackedDwordDeque = framedSource.utf32;

    while (sourceDeque.popFront()) |packedDword| {
        if (packedDword.overflow == 0 and
            std.unicode.utf8ValidCodepoint(packedDword.codePoint))
        {
            try decodedSource.codePoints.append(allocator, packedDword.codePoint);
            if (packedDword.codePoint == std.unicode.replacement_character) {
                try decodedSource.faultReplacementOrigins.pushBack(
                    allocator,
                    decodeTypes.FaultReplacementOrigin{
                        .codePoint = packedDword.codePoint,
                    },
                );
            }
        } else {
            try decodedSource.codePoints.append(
                allocator,
                std.unicode.replacement_character,
            );
            try decodedSource.faultReplacementOrigins.pushBack(
                allocator,
                decodeTypes.FaultReplacementOrigin{
                    .utf32 = packedDword,
                },
            );
            try decodedSource.utf32Faults.pushBack(allocator, packedDword);
        }
    }

    if (framedSource.utf32TrailingBytes.front() != null) {
        try decodedSource.codePoints.append(
            allocator,
            std.unicode.replacement_character,
        );
        try decodedSource.faultReplacementOrigins.pushBack(
            allocator,
            decodeTypes.FaultReplacementOrigin{
                .utf32TrailingBytes = framedSource.utf32TrailingBytes,
            },
        );
        decodedSource.trailingBytes = framedSource.utf32TrailingBytes;
    }

    decodedSource.documentBuffer = decodedSource.codePoints.items;
    return decodedSource;
}
