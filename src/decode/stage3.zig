const std = @import("std");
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

    while (decodeTypes.ByteDequeView.fromVarBytes(reader.buffered()).front() != null) {
        if (std.ascii.isAscii(try reader.peekByte())) {
            try decodedSource.codePoints.append(allocator, try reader.takeByte());
        } else if (reader.bufferedLen() >= decodeTypes.ByteOrderMark.utf16LittleEndian.len and
            std.unicode.utf8ValidateSlice(
                try reader.peek(decodeTypes.ByteOrderMark.utf16LittleEndian.len),
            ))
        {
            try decodedSource.codePoints.append(
                allocator,
                try std.unicode.utf8Decode(
                    try reader.take(decodeTypes.ByteOrderMark.utf16LittleEndian.len),
                ),
            );
        } else if (reader.bufferedLen() >= decodeTypes.ByteOrderMark.utf8.len and
            std.unicode.utf8ValidateSlice(
                try reader.peek(decodeTypes.ByteOrderMark.utf8.len),
            ))
        {
            try decodedSource.codePoints.append(
                allocator,
                try std.unicode.utf8Decode(
                    try reader.take(decodeTypes.ByteOrderMark.utf8.len),
                ),
            );
            if (decodedSource.codePoints.last() == std.unicode.replacement_character) {
                try decodedSource.faultReplacementOrigins.pushBack(
                    allocator,
                    decodeTypes.FaultReplacementOrigin{
                        .codePoint = std.unicode.replacement_character,
                    },
                );
            }
        } else if (reader.bufferedLen() >= decodeTypes.ByteOrderMark.utf32LittleEndian.len and
            std.unicode.utf8ValidateSlice(
                try reader.peek(decodeTypes.ByteOrderMark.utf32LittleEndian.len),
            ))
        {
            try decodedSource.codePoints.append(
                allocator,
                try std.unicode.utf8Decode(
                    try reader.take(decodeTypes.ByteOrderMark.utf32LittleEndian.len),
                ),
            );
        } else {
            try decodedSource.codePoints.append(
                allocator,
                std.unicode.replacement_character,
            );
            try decodedSource.utf8Faults.pushBack(allocator, try reader.takeByte());
            if (decodedSource.utf8Faults.back()) |faultByte| {
                try decodedSource.faultReplacementOrigins.pushBack(
                    allocator,
                    decodeTypes.FaultReplacementOrigin{
                        .utf8 = faultByte,
                    },
                );
            }
        }
    }

    decodedSource.documentBuffer = decodedSource.codePoints.items;
    return decodedSource;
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
