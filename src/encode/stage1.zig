const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");
const encodeTypes = @import("../types/encode-types.zig");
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

fn utf8FaultByte(
    faultOrigin: ?decodeTypes.FaultReplacementOrigin,
) ?decodeTypes.Byte {
    if (faultOrigin) |origin| {
        return origin.utf8;
    }
    return null;
}

fn encodeUtf8(
    allocator: std.mem.Allocator,
    serializedZkcfgRecord: serializeTypes.SerializedZkcfgRecord,
) !decodeTypes.ByteDeque {
    var writer: encodeTypes.AllocatingByteWriter =
        encodeTypes.AllocatingByteWriter.init(allocator);
    var faultOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
        serializedZkcfgRecord.faultReplacementOrigins.iterator();

    for (serializedZkcfgRecord.documentBuffer) |serializedCodePoint| {
        if (serializedCodePoint == std.unicode.replacement_character) {
            if (utf8FaultByte(faultOriginIterator.next())) |utf8Fault| {
                try writer.writer.writeByte(utf8Fault);
            } else {
                try writer.writer.printUnicodeCodepoint(serializedCodePoint);
            }
        } else {
            try writer.writer.printUnicodeCodepoint(serializedCodePoint);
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
    var utf8Writer: encodeTypes.AllocatingByteWriter =
        encodeTypes.AllocatingByteWriter.init(allocator);

    for (serializedZkcfgRecord.documentBuffer) |serializedCodePoint| {
        if (serializedCodePoint == std.unicode.replacement_character) {
            if (faultOriginIterator.next()) |faultOrigin| {
                if (faultOrigin.utf16) |utf16Fault| {
                    try encodedSource.utf16.pushBack(allocator, utf16Fault);
                } else if (faultOrigin.trailingBytes) |trailingBytes| {
                    encodedSource.trailingBytes = trailingBytes;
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
        } else if (std.unicode.utf8ValidCodepoint(serializedCodePoint)) {
            try utf8Writer.writer.printUnicodeCodepoint(serializedCodePoint);
            for (try std.unicode.utf8ToUtf16LeAlloc(
                allocator,
                utf8Writer.written(),
            )) |utf16LittleEndian| {
                try encodedSource.utf16.pushBack(
                    allocator,
                    std.mem.littleToNative(decodeTypes.Word, utf16LittleEndian),
                );
            }
            utf8Writer.writer.undo(utf8Writer.written().len);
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

    for (serializedZkcfgRecord.documentBuffer) |serializedCodePoint| {
        if (serializedCodePoint == std.unicode.replacement_character) {
            if (faultOriginIterator.next()) |faultOrigin| {
                if (faultOrigin.utf32) |utf32Fault| {
                    try encodedSource.utf32.pushBack(allocator, utf32Fault);
                } else if (faultOrigin.trailingBytes) |trailingBytes| {
                    encodedSource.trailingBytes = trailingBytes;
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
        } else if (std.unicode.utf8ValidCodepoint(serializedCodePoint)) {
            try encodedSource.utf32.pushBack(
                allocator,
                decodeTypes.PackedDword{
                    .codePoint = serializedCodePoint,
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
