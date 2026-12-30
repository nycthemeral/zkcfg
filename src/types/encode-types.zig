const std = @import("std");
const decodeTypes = @import("decode-types.zig");
const parserTypes = @import("parser-types.zig");

pub const ByteWriter = std.Io.Writer.Allocating;
pub const WriteFileOptions = std.Io.Dir.WriteFileOptions;

pub const Utf16SurrogateParameters = struct {
    pub const supplementaryOffset: parserTypes.CodePoint = 0x10000;
    pub const highSurrogateShift: u5 = 10;
    pub const lowSurrogateMask: parserTypes.CodePoint = 0x3FF;
    pub const highSurrogateBase: parserTypes.CodePoint = 0xD800;
    pub const lowSurrogateBase: parserTypes.CodePoint = 0xDC00;
};

pub const EncodedSource = struct {
    utf32: decodeTypes.PackedDwordDeque = decodeTypes.PackedDwordDeque.empty,
    utf16: decodeTypes.WordDeque = decodeTypes.WordDeque.empty,
    utf8: decodeTypes.ByteDeque = decodeTypes.ByteDeque.empty,
    byteOrder: ?decodeTypes.ByteOrder = null,
    byteOrderMark: ?decodeTypes.Bytes = null,
    trailingBytes: ?decodeTypes.ByteDeque = null,

    pub fn init(byteOrderMark: ?decodeTypes.Bytes) EncodedSource {
        return EncodedSource{
            .utf32 = decodeTypes.PackedDwordDeque.empty,
            .utf16 = decodeTypes.WordDeque.empty,
            .utf8 = decodeTypes.ByteDeque.empty,
            .byteOrder = null,
            .byteOrderMark = byteOrderMark,
            .trailingBytes = null,
        };
    }
};

pub const OrderedSource = struct {
    bytes: decodeTypes.ByteDeque = decodeTypes.ByteDeque.empty,
    byteOrderMark: ?decodeTypes.Bytes = null,
};

pub const RebuiltSource = struct {
    sourceBytes: decodeTypes.Bytes,
    bytes: std.ArrayList(decodeTypes.Byte),
    byteOrderMark: ?decodeTypes.Bytes,

    pub fn init(byteOrderMark: ?decodeTypes.Bytes) RebuiltSource {
        return RebuiltSource{
            .sourceBytes = std.ArrayList(decodeTypes.Byte).empty.items,
            .bytes = std.ArrayList(decodeTypes.Byte).empty,
            .byteOrderMark = byteOrderMark,
        };
    }
};
