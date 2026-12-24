const decodeTypes = @import("../types/decode-types.zig");

pub fn detectEncodingIdentity(
    sourceBytes: decodeTypes.VarBytes,
) decodeTypes.DetectedSource {
    if (recognizeByteOrderMark(
        sourceBytes,
        decodeTypes.ByteOrderMark.utf32LittleEndian,
    )) |utf32LittleEndian| {
        return decodeTypes.DetectedSource{
            .utf32LittleEndian = utf32LittleEndian,
            .byteOrderMark = decodeTypes.ByteOrderMark.utf32LittleEndian,
        };
    }

    if (recognizeByteOrderMark(
        sourceBytes,
        decodeTypes.ByteOrderMark.utf32BigEndian,
    )) |utf32BigEndian| {
        return decodeTypes.DetectedSource{
            .utf32BigEndian = utf32BigEndian,
            .byteOrderMark = decodeTypes.ByteOrderMark.utf32BigEndian,
        };
    }

    if (recognizeByteOrderMark(
        sourceBytes,
        decodeTypes.ByteOrderMark.utf8,
    )) |utf8| {
        return decodeTypes.DetectedSource{
            .utf8 = utf8,
            .byteOrderMark = decodeTypes.ByteOrderMark.utf8,
        };
    }

    if (recognizeByteOrderMark(
        sourceBytes,
        decodeTypes.ByteOrderMark.utf16LittleEndian,
    )) |utf16LittleEndian| {
        return decodeTypes.DetectedSource{
            .utf16LittleEndian = utf16LittleEndian,
            .byteOrderMark = decodeTypes.ByteOrderMark.utf16LittleEndian,
        };
    }

    if (recognizeByteOrderMark(
        sourceBytes,
        decodeTypes.ByteOrderMark.utf16BigEndian,
    )) |utf16BigEndian| {
        return decodeTypes.DetectedSource{
            .utf16BigEndian = utf16BigEndian,
            .byteOrderMark = decodeTypes.ByteOrderMark.utf16BigEndian,
        };
    }

    return decodeTypes.DetectedSource{
        .utf8 = decodeTypes.ByteDequeView.fromVarBytes(sourceBytes),
    };
}

fn recognizeByteOrderMark(
    sourceBytes: decodeTypes.VarBytes,
    byteOrderMark: decodeTypes.Bytes,
) ?decodeTypes.ByteDeque {
    if (sourceBytes.len < byteOrderMark.len) {
        return null;
    }

    var sourceDeque: decodeTypes.ByteDeque =
        decodeTypes.ByteDequeView.fromVarBytes(sourceBytes);

    for (byteOrderMark) |byteOrderMarkByte| {
        if (sourceDeque.popFront() != byteOrderMarkByte) {
            return null;
        }
    }

    return sourceDeque;
}
