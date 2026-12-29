const std = @import("std");
const parserTypes = @import("parser-types.zig");
const decodeTypes = @import("decode-types.zig");

pub const SerializedZkcfgRecord = struct {
    documentBuffer: parserTypes.DocumentBuffer,
    codePoints: std.ArrayList(parserTypes.CodePoint),
    byteOrderMark: ?decodeTypes.Bytes,
    faultReplacementOrigins: decodeTypes.FaultReplacementOriginDeque,

    pub fn init(byteOrderMark: ?decodeTypes.Bytes) SerializedZkcfgRecord {
        return SerializedZkcfgRecord{
            .documentBuffer = std.ArrayList(parserTypes.CodePoint).empty.items,
            .codePoints = std.ArrayList(parserTypes.CodePoint).empty,
            .byteOrderMark = byteOrderMark,
            .faultReplacementOrigins = decodeTypes.FaultReplacementOriginDeque.empty,
        };
    }
};
