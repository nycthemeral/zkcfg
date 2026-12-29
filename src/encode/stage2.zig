const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");
const encodeTypes = @import("../types/encode-types.zig");

pub fn orderSource(
    allocator: std.mem.Allocator,
    encodedSource: encodeTypes.EncodedSource,
) !encodeTypes.OrderedSource {
    if (encodedSource.byteOrder) |byteOrder| {
        if (encodedSource.utf32.front() != null) {
            return try orderUtf32(allocator, encodedSource, byteOrder);
        }

        if (encodedSource.utf16.front() != null) {
            return try orderUtf16(allocator, encodedSource, byteOrder);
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

fn orderUtf16(
    allocator: std.mem.Allocator,
    encodedSource: encodeTypes.EncodedSource,
    byteOrder: decodeTypes.ByteOrder,
) !encodeTypes.OrderedSource {
    var writer: encodeTypes.ByteWriter =
        encodeTypes.ByteWriter.init(allocator);
    var utf16Iterator: decodeTypes.WordDeque.Iterator =
        encodedSource.utf16.iterator();

    while (utf16Iterator.next()) |encodedUtf16| {
        try writer.writer.writeInt(decodeTypes.Word, encodedUtf16, byteOrder);
    }

    if (encodedSource.trailingBytes) |trailingBytes| {
        var trailingIterator: decodeTypes.ByteDeque.Iterator =
            trailingBytes.iterator();
        while (trailingIterator.next()) |trailingContent| {
            try writer.writer.writeByte(trailingContent);
        }
    }

    return encodeTypes.OrderedSource{
        .bytes = decodeTypes.ByteDequeView.fromVarBytes(writer.written()),
        .byteOrderMark = encodedSource.byteOrderMark,
    };
}

fn orderUtf32(
    allocator: std.mem.Allocator,
    encodedSource: encodeTypes.EncodedSource,
    byteOrder: decodeTypes.ByteOrder,
) !encodeTypes.OrderedSource {
    var writer: encodeTypes.ByteWriter =
        encodeTypes.ByteWriter.init(allocator);
    var utf32Iterator: decodeTypes.PackedDwordDeque.Iterator =
        encodedSource.utf32.iterator();

    while (utf32Iterator.next()) |encodedUtf32| {
        try writer.writer.writeStruct(encodedUtf32, byteOrder);
    }

    if (encodedSource.trailingBytes) |trailingBytes| {
        var trailingIterator: decodeTypes.ByteDeque.Iterator =
            trailingBytes.iterator();
        while (trailingIterator.next()) |trailingContent| {
            try writer.writer.writeByte(trailingContent);
        }
    }

    return encodeTypes.OrderedSource{
        .bytes = decodeTypes.ByteDequeView.fromVarBytes(writer.written()),
        .byteOrderMark = encodedSource.byteOrderMark,
    };
}
