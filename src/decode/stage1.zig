const decodeTypes = @import("../types/decode-types.zig");

pub fn detectEncodingIdentity(
    sourceBytes: decodeTypes.Bytes,
) !decodeTypes.DetectedSource {
    if (try recognizeByteOrderMark(
        sourceBytes,
        decodeTypes.ByteOrderMark.utf32LittleEndian,
    )) |utf32LittleEndian| {
        return decodeTypes.DetectedSource{
            .utf32LittleEndian = utf32LittleEndian,
            .byteOrderMark = decodeTypes.ByteOrderMark.utf32LittleEndian,
        };
    }

    if (try recognizeByteOrderMark(
        sourceBytes,
        decodeTypes.ByteOrderMark.utf32BigEndian,
    )) |utf32BigEndian| {
        return decodeTypes.DetectedSource{
            .utf32BigEndian = utf32BigEndian,
            .byteOrderMark = decodeTypes.ByteOrderMark.utf32BigEndian,
        };
    }

    if (try recognizeByteOrderMark(
        sourceBytes,
        decodeTypes.ByteOrderMark.utf8,
    )) |utf8| {
        return decodeTypes.DetectedSource{
            .utf8 = utf8,
            .byteOrderMark = decodeTypes.ByteOrderMark.utf8,
        };
    }

    if (try recognizeByteOrderMark(
        sourceBytes,
        decodeTypes.ByteOrderMark.utf16LittleEndian,
    )) |utf16LittleEndian| {
        return decodeTypes.DetectedSource{
            .utf16LittleEndian = utf16LittleEndian,
            .byteOrderMark = decodeTypes.ByteOrderMark.utf16LittleEndian,
        };
    }

    if (try recognizeByteOrderMark(
        sourceBytes,
        decodeTypes.ByteOrderMark.utf16BigEndian,
    )) |utf16BigEndian| {
        return decodeTypes.DetectedSource{
            .utf16BigEndian = utf16BigEndian,
            .byteOrderMark = decodeTypes.ByteOrderMark.utf16BigEndian,
        };
    }

    return decodeTypes.DetectedSource{
        .utf8 = sourceBytes,
    };
}

fn recognizeByteOrderMark(
    sourceBytes: decodeTypes.Bytes,
    byteOrderMark: decodeTypes.Bytes,
) !?decodeTypes.Bytes {
    if (sourceBytes.len < byteOrderMark.len) {
        return null;
    }

    var sourceReader: decodeTypes.ByteReader =
        decodeTypes.ByteReader.fixed(sourceBytes);

    for (byteOrderMark) |byteOrderMarkByte| {
        if (try sourceReader.takeByte() != byteOrderMarkByte) {
            return null;
        }
    }

    return sourceBytes;
}
