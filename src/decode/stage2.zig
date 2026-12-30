const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");

pub fn frameSource(
    allocator: std.mem.Allocator,
    detectedSource: decodeTypes.DetectedSource,
) !decodeTypes.FramedSource {
    if (detectedSource.utf8) |utf8| {
        var framedSource: decodeTypes.FramedSource =
            decodeTypes.FramedSource.init(detectedSource.byteOrderMark);
        framedSource.utf8 = utf8;
        return framedSource;
    }

    if (detectedSource.utf16LittleEndian) |utf16LittleEndian| {
        return try frameUtf16(
            allocator,
            utf16LittleEndian,
            decodeTypes.ByteOrderMark.utf16LittleEndian,
            decodeTypes.ByteOrder.little,
        );
    }

    if (detectedSource.utf16BigEndian) |utf16BigEndian| {
        return try frameUtf16(
            allocator,
            utf16BigEndian,
            decodeTypes.ByteOrderMark.utf16BigEndian,
            decodeTypes.ByteOrder.big,
        );
    }

    if (detectedSource.utf32LittleEndian) |utf32LittleEndian| {
        return try frameUtf32(
            allocator,
            utf32LittleEndian,
            decodeTypes.ByteOrderMark.utf32LittleEndian,
            decodeTypes.ByteOrder.little,
        );
    }

    if (detectedSource.utf32BigEndian) |utf32BigEndian| {
        return try frameUtf32(
            allocator,
            utf32BigEndian,
            decodeTypes.ByteOrderMark.utf32BigEndian,
            decodeTypes.ByteOrder.big,
        );
    }

    return decodeTypes.FramedSource.init(detectedSource.byteOrderMark);
}

fn frameUtf16(
    allocator: std.mem.Allocator,
    sourceBytes: decodeTypes.Bytes,
    byteOrderMark: decodeTypes.Bytes,
    byteOrder: decodeTypes.ByteOrder,
) !decodeTypes.FramedSource {
    var framedSource: decodeTypes.FramedSource =
        decodeTypes.FramedSource.init(byteOrderMark);
    var reader: decodeTypes.ByteReader =
        decodeTypes.ByteReader.fixed(sourceBytes);
    reader.toss(byteOrderMark.len);

    while (reader.bufferedLen() >= byteOrderMark.len) {
        try framedSource.utf16.pushBack(
            allocator,
            try reader.takeInt(decodeTypes.Word, byteOrder),
        );
    }

    while (decodeTypes.ByteDequeView.fromVarBytes(reader.buffered()).front() != null) {
        try framedSource.utf16TrailingBytes.pushBack(
            allocator,
            try reader.takeByte(),
        );
    }

    return framedSource;
}

fn frameUtf32(
    allocator: std.mem.Allocator,
    sourceBytes: decodeTypes.Bytes,
    byteOrderMark: decodeTypes.Bytes,
    byteOrder: decodeTypes.ByteOrder,
) !decodeTypes.FramedSource {
    var framedSource: decodeTypes.FramedSource =
        decodeTypes.FramedSource.init(byteOrderMark);
    var reader: decodeTypes.ByteReader =
        decodeTypes.ByteReader.fixed(sourceBytes);
    reader.toss(byteOrderMark.len);

    while (reader.bufferedLen() >= byteOrderMark.len) {
        try framedSource.utf32.pushBack(
            allocator,
            try reader.takeStruct(decodeTypes.PackedDword, byteOrder),
        );
    }

    while (decodeTypes.ByteDequeView.fromVarBytes(reader.buffered()).front() != null) {
        try framedSource.utf32TrailingBytes.pushBack(
            allocator,
            try reader.takeByte(),
        );
    }

    return framedSource;
}
