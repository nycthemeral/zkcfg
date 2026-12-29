const decodeTypes = @import("../types/decode-types.zig");
const encodeTypes = @import("../types/encode-types.zig");

pub fn orderSource(
    encodedSource: encodeTypes.EncodedSource,
    writeBuffer: decodeTypes.VarBytes,
) !encodeTypes.OrderedSource {
    if (encodedSource.byteOrder) |byteOrder| {
        if (encodedSource.utf32.front() != null) {
            return try orderUtf32(encodedSource, byteOrder, writeBuffer);
        }

        if (encodedSource.utf16.front() != null) {
            return try orderUtf16(encodedSource, byteOrder, writeBuffer);
        }

        if (encodedSource.trailingBytes) |trailingBytes| {
            return encodeTypes.OrderedSource{
                .bytes = trailingBytes,
                .byteOrderMark = encodedSource.byteOrderMark,
            };
        }

        return encodeTypes.OrderedSource{
            .byteOrderMark = encodedSource.byteOrderMark,
        };
    }

    return encodeTypes.OrderedSource{
        .bytes = encodedSource.utf8,
        .byteOrderMark = encodedSource.byteOrderMark,
    };
}

fn appendTrailingBytes(
    trailingBytes: ?decodeTypes.ByteDeque,
    unusedBuffer: decodeTypes.VarBytes,
) !decodeTypes.VarBytes {
    var writer: encodeTypes.ByteWriter =
        encodeTypes.ByteWriter.fixed(unusedBuffer);

    if (trailingBytes) |trailingDeque| {
        var trailingIterator: decodeTypes.ByteDeque.Iterator =
            trailingDeque.iterator();
        while (trailingIterator.next()) |trailing| {
            try writer.writeByte(trailing);
        }
    }

    return writer.buffered();
}

fn orderUtf16(
    encodedSource: encodeTypes.EncodedSource,
    byteOrder: decodeTypes.ByteOrder,
    writeBuffer: decodeTypes.VarBytes,
) !encodeTypes.OrderedSource {
    var writer: encodeTypes.ByteWriter =
        encodeTypes.ByteWriter.fixed(writeBuffer);
    var utf16Iterator: decodeTypes.WordDeque.Iterator =
        encodedSource.utf16.iterator();

    while (utf16Iterator.next()) |utf16| {
        try writer.writeInt(decodeTypes.Word, utf16, byteOrder);
    }

    writer.advance(
        (try appendTrailingBytes(
            encodedSource.trailingBytes,
            writer.unusedCapacitySlice(),
        )).len,
    );

    return encodeTypes.OrderedSource{
        .bytes = decodeTypes.ByteDequeView.fromVarBytes(writer.buffered()),
        .byteOrderMark = encodedSource.byteOrderMark,
    };
}

fn orderUtf32(
    encodedSource: encodeTypes.EncodedSource,
    byteOrder: decodeTypes.ByteOrder,
    writeBuffer: decodeTypes.VarBytes,
) !encodeTypes.OrderedSource {
    var writer: encodeTypes.ByteWriter =
        encodeTypes.ByteWriter.fixed(writeBuffer);
    var utf32Iterator: decodeTypes.PackedDwordDeque.Iterator =
        encodedSource.utf32.iterator();

    while (utf32Iterator.next()) |utf32| {
        try writer.writeStruct(utf32, byteOrder);
    }

    writer.advance(
        (try appendTrailingBytes(
            encodedSource.trailingBytes,
            writer.unusedCapacitySlice(),
        )).len,
    );

    return encodeTypes.OrderedSource{
        .bytes = decodeTypes.ByteDequeView.fromVarBytes(writer.buffered()),
        .byteOrderMark = encodedSource.byteOrderMark,
    };
}
