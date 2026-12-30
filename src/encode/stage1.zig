const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");
const encodeTypes = @import("../types/encode-types.zig");
const parserTypes = @import("../types/parser-types.zig");
const serializeTypes = @import("../types/serialize-types.zig");

pub fn encodeSource(
    allocator: std.mem.Allocator,
    serializedZkcfgRecord: serializeTypes.SerializedZkcfgRecord,
) !encodeTypes.EncodedSource {
    if (serializedZkcfgRecord.byteOrderMark) |byteOrderMark| {
        if (byteOrderMark.len == decodeTypes.ByteOrderMark.utf32LittleEndian.len) {
            if (std.mem.readVarInt(
                decodeTypes.Dword,
                byteOrderMark,
                decodeTypes.ByteOrder.big,
            ) == decodeTypes.ByteOrderMark.utf32LittleEndianValue) {
                return try encodeUtf32(
                    allocator,
                    serializedZkcfgRecord,
                    decodeTypes.ByteOrderMark.utf32LittleEndian,
                    decodeTypes.ByteOrder.little,
                );
            }

            if (std.mem.readVarInt(
                decodeTypes.Dword,
                byteOrderMark,
                decodeTypes.ByteOrder.big,
            ) == decodeTypes.ByteOrderMark.utf32BigEndianValue) {
                return try encodeUtf32(
                    allocator,
                    serializedZkcfgRecord,
                    decodeTypes.ByteOrderMark.utf32BigEndian,
                    decodeTypes.ByteOrder.big,
                );
            }
        } else if (byteOrderMark.len == decodeTypes.ByteOrderMark.utf16LittleEndian.len) {
            if (std.mem.readVarInt(
                decodeTypes.Word,
                byteOrderMark,
                decodeTypes.ByteOrder.big,
            ) == decodeTypes.ByteOrderMark.utf16LittleEndianValue) {
                return try encodeUtf16(
                    allocator,
                    serializedZkcfgRecord,
                    decodeTypes.ByteOrderMark.utf16LittleEndian,
                    decodeTypes.ByteOrder.little,
                );
            }

            if (std.mem.readVarInt(
                decodeTypes.Word,
                byteOrderMark,
                decodeTypes.ByteOrder.big,
            ) == decodeTypes.ByteOrderMark.utf16BigEndianValue) {
                return try encodeUtf16(
                    allocator,
                    serializedZkcfgRecord,
                    decodeTypes.ByteOrderMark.utf16BigEndian,
                    decodeTypes.ByteOrder.big,
                );
            }
        } else if (byteOrderMark.len == decodeTypes.ByteOrderMark.utf8.len) {
            if (std.mem.readVarInt(
                decodeTypes.Dword,
                byteOrderMark,
                decodeTypes.ByteOrder.big,
            ) == decodeTypes.ByteOrderMark.utf8Value) {
                return encodeTypes.EncodedSource{
                    .utf8 = try encodeUtf8(allocator, serializedZkcfgRecord),
                    .byteOrderMark = decodeTypes.ByteOrderMark.utf8,
                };
            }
        }
    }

    return encodeTypes.EncodedSource{
        .utf8 = try encodeUtf8(allocator, serializedZkcfgRecord),
    };
}

fn encodeUtf8(
    allocator: std.mem.Allocator,
    serializedZkcfgRecord: serializeTypes.SerializedZkcfgRecord,
) !decodeTypes.ByteDeque {
    var writer: encodeTypes.ByteWriter =
        encodeTypes.ByteWriter.init(allocator);
    var faultOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
        serializedZkcfgRecord.faultReplacementOrigins.iterator();

    for (serializedZkcfgRecord.documentBuffer) |serializedContent| {
        if (serializedContent == std.unicode.replacement_character) {
            if (faultOriginIterator.next()) |faultOrigin| {
                if (faultOrigin.utf8) |utf8Fault| {
                    try writer.writer.writeByte(utf8Fault);
                } else {
                    try writer.writer.printUnicodeCodepoint(serializedContent);
                }
            } else {
                try writer.writer.printUnicodeCodepoint(serializedContent);
            }
        } else {
            try writer.writer.printUnicodeCodepoint(serializedContent);
        }
    }

    return decodeTypes.ByteDequeView.fromVarBytes(writer.written());
}

fn encodeUtf16(
    allocator: std.mem.Allocator,
    serializedZkcfgRecord: serializeTypes.SerializedZkcfgRecord,
    byteOrderMark: decodeTypes.Bytes,
    byteOrder: decodeTypes.ByteOrder,
) !encodeTypes.EncodedSource {
    var encodedSource: encodeTypes.EncodedSource =
        encodeTypes.EncodedSource.init(byteOrderMark);
    encodedSource.byteOrder = byteOrder;
    var faultOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
        serializedZkcfgRecord.faultReplacementOrigins.iterator();
    var contentDeque: parserTypes.CodePointDeque =
        parserTypes.KeyDeque.fromVarCodePoints(serializedZkcfgRecord.codePoints.items);

    while (contentDeque.popFront()) |serializedContent| {
        if (serializedContent == std.unicode.replacement_character) {
            if (faultOriginIterator.next()) |faultOrigin| {
                if (faultOrigin.utf16) |utf16Fault| {
                    try encodedSource.utf16.pushBack(allocator, utf16Fault);
                } else if (faultOrigin.utf16TrailingBytes) |utf16TrailingBytes| {
                    if (contentDeque.front() == null) {
                        encodedSource.trailingBytes = utf16TrailingBytes;
                    } else {
                        try encodedSource.utf16.pushBack(
                            allocator,
                            std.unicode.replacement_character,
                        );
                    }
                } else {
                    try encodedSource.utf16.pushBack(
                        allocator,
                        std.unicode.replacement_character,
                    );
                }
            } else {
                try encodedSource.utf16.pushBack(
                    allocator,
                    std.unicode.replacement_character,
                );
            }
        } else if (std.unicode.utf8ValidCodepoint(serializedContent)) {
            if (std.math.cast(decodeTypes.Word, serializedContent)) |utf16Word| {
                try encodedSource.utf16.pushBack(allocator, utf16Word);
            } else {
                if (std.math.cast(
                    decodeTypes.Word,
                    ((serializedContent -
                        decodeTypes.Utf16SurrogateParameters.supplementaryOffset) >>
                        decodeTypes.Utf16SurrogateParameters.highSurrogateShift) +
                        decodeTypes.Utf16SurrogateParameters.highSurrogateBase,
                )) |highSurrogate| {
                    try encodedSource.utf16.pushBack(allocator, highSurrogate);
                }
                if (std.math.cast(
                    decodeTypes.Word,
                    (serializedContent &
                        decodeTypes.Utf16SurrogateParameters.lowSurrogateMask) +
                        decodeTypes.Utf16SurrogateParameters.lowSurrogateBase,
                )) |lowSurrogate| {
                    try encodedSource.utf16.pushBack(allocator, lowSurrogate);
                }
            }
        } else {
            try encodedSource.utf16.pushBack(
                allocator,
                std.unicode.replacement_character,
            );
        }
    }

    return encodedSource;
}

fn encodeUtf32(
    allocator: std.mem.Allocator,
    serializedZkcfgRecord: serializeTypes.SerializedZkcfgRecord,
    byteOrderMark: decodeTypes.Bytes,
    byteOrder: decodeTypes.ByteOrder,
) !encodeTypes.EncodedSource {
    var encodedSource: encodeTypes.EncodedSource =
        encodeTypes.EncodedSource.init(byteOrderMark);
    encodedSource.byteOrder = byteOrder;
    var faultOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
        serializedZkcfgRecord.faultReplacementOrigins.iterator();
    var contentDeque: parserTypes.CodePointDeque =
        parserTypes.KeyDeque.fromVarCodePoints(serializedZkcfgRecord.codePoints.items);

    while (contentDeque.popFront()) |serializedContent| {
        if (serializedContent == std.unicode.replacement_character) {
            if (faultOriginIterator.next()) |faultOrigin| {
                if (faultOrigin.utf32) |utf32Fault| {
                    try encodedSource.utf32.pushBack(allocator, utf32Fault);
                } else if (faultOrigin.utf32TrailingBytes) |utf32TrailingBytes| {
                    if (contentDeque.front() == null) {
                        encodedSource.trailingBytes = utf32TrailingBytes;
                    } else {
                        try encodedSource.utf32.pushBack(
                            allocator,
                            decodeTypes.PackedDword{
                                .codePoint = std.unicode.replacement_character,
                            },
                        );
                    }
                } else {
                    try encodedSource.utf32.pushBack(
                        allocator,
                        decodeTypes.PackedDword{
                            .codePoint = std.unicode.replacement_character,
                        },
                    );
                }
            } else {
                try encodedSource.utf32.pushBack(
                    allocator,
                    decodeTypes.PackedDword{
                        .codePoint = std.unicode.replacement_character,
                    },
                );
            }
        } else if (std.unicode.utf8ValidCodepoint(serializedContent)) {
            try encodedSource.utf32.pushBack(
                allocator,
                decodeTypes.PackedDword{
                    .codePoint = serializedContent,
                },
            );
        } else {
            try encodedSource.utf32.pushBack(
                allocator,
                decodeTypes.PackedDword{
                    .codePoint = std.unicode.replacement_character,
                },
            );
        }
    }

    return encodedSource;
}
