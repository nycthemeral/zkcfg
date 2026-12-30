const std = @import("std");
const parserTypes = @import("parser-types.zig");

// IO Operations
pub const ReadLimit = std.Io.Limit;
pub const SourceDirectory = std.Io.Dir;
pub const ByteReader = std.Io.Reader;
pub const ByteOrder = std.builtin.Endian;

// Byte Operations
pub const Byte = u8;
pub const Bytes = []const Byte;
pub const VarBytes = []Byte;
pub const ByteDeque = std.Deque(Byte);
pub const FilePath = Bytes;

pub const ByteDequeView = struct {
    pub fn fromVarBytes(buf: VarBytes) ByteDeque {
        return ByteDeque{
            .buffer = buf,
            .head = 0,
            .len = buf.len,
        };
    }
};

pub const Utf8Parameters = struct {
    pub const continuationMin: Byte = 0x80;
    pub const continuationMax: Byte = 0xBF;
    pub const continuationMask: parserTypes.CodePoint = 0x3F;
    pub const continuationShift: u5 = 6;

    pub const twoByteLeadMin: Byte = 0xC2;
    pub const twoByteLeadMax: Byte = 0xDF;
    pub const twoByteLeadMask: parserTypes.CodePoint = 0x1F;

    pub const threeByteLeadMin: Byte = 0xE0;
    pub const threeByteLeadMax: Byte = 0xEF;
    pub const threeByteLeadMask: parserTypes.CodePoint = 0x0F;
    pub const threeByteOverlongMin: Byte = 0xA0;
    pub const threeByteSurrogateLead: Byte = 0xED;
    pub const threeByteSurrogateMax: Byte = 0x9F;

    pub const fourByteLeadMin: Byte = 0xF0;
    pub const fourByteLeadMax: Byte = 0xF4;
    pub const fourByteLeadMask: parserTypes.CodePoint = 0x07;
    pub const fourByteOverlongMin: Byte = 0x90;
    pub const fourByteMaxSecond: Byte = 0x8F;
};

// Word Operations
pub const Word = u16;
pub const VarWords = []Word;
pub const WordDeque = std.Deque(Word);

pub const Utf16SurrogateParameters = struct {
    pub const supplementaryOffset: parserTypes.CodePoint = 0x10000;
    pub const highSurrogateShift: u5 = 10;
    pub const lowSurrogateMask: parserTypes.CodePoint = 0x3FF;
    pub const highSurrogateBase: parserTypes.CodePoint = 0xD800;
    pub const lowSurrogateBase: parserTypes.CodePoint = 0xDC00;
};

// Dword Operations
pub const Dword = u32;

pub const PackedDword = packed struct(Dword) {
    codePoint: parserTypes.CodePoint,
    overflow: u11 = 0,
};

pub const PackedDwordDeque = std.Deque(PackedDword);

pub const FaultReplacementOrigin = struct {
    codePoint: ?parserTypes.CodePoint = null,
    utf8: ?Byte = null,
    utf16: ?Word = null,
    utf32: ?PackedDword = null,
    utf16TrailingBytes: ?ByteDeque = null,
    utf32TrailingBytes: ?ByteDeque = null,
};

pub const FaultReplacementOriginDeque = std.Deque(FaultReplacementOrigin);

pub const ByteOrderMark = struct {
    pub const utf32LittleEndian: Bytes = "\xFF\xFE\x00\x00";
    pub const utf32BigEndian: Bytes = "\x00\x00\xFE\xFF";
    pub const utf16LittleEndian: Bytes = "\xFF\xFE";
    pub const utf16BigEndian: Bytes = "\xFE\xFF";
    pub const utf8: Bytes = "\xEF\xBB\xBF";

    pub const utf32LittleEndianValue: Dword = 0xFFFE0000;
    pub const utf32BigEndianValue: Dword = 0x0000FEFF;
    pub const utf16LittleEndianValue: Word = 0xFFFE;
    pub const utf16BigEndianValue: Word = 0xFEFF;
    pub const utf8Value: Dword = 0x00EFBBBF;
};

pub const DetectedSource = struct {
    utf32LittleEndian: ?Bytes = null,
    utf32BigEndian: ?Bytes = null,
    utf16LittleEndian: ?Bytes = null,
    utf16BigEndian: ?Bytes = null,
    utf8: ?Bytes = null,
    byteOrderMark: ?Bytes = null,
};

pub const FramedSource = struct {
    utf32: PackedDwordDeque,
    utf16: WordDeque,
    utf8: ?Bytes,
    byteOrderMark: ?Bytes,
    utf16TrailingBytes: ByteDeque,
    utf32TrailingBytes: ByteDeque,

    pub fn init(byteOrderMark: ?Bytes) FramedSource {
        return FramedSource{
            .utf32 = PackedDwordDeque.empty,
            .utf16 = WordDeque.empty,
            .utf8 = null,
            .byteOrderMark = byteOrderMark,
            .utf16TrailingBytes = ByteDeque.empty,
            .utf32TrailingBytes = ByteDeque.empty,
        };
    }
};

pub const DecodedSource = struct {
    documentBuffer: parserTypes.DocumentBuffer,
    codePoints: std.ArrayList(parserTypes.CodePoint),
    byteOrderMark: ?Bytes,
    utf8Faults: ByteDeque,
    utf16Faults: WordDeque,
    utf32Faults: PackedDwordDeque,
    trailingBytes: ?ByteDeque,
    faultReplacementOrigins: FaultReplacementOriginDeque,

    pub fn init(byteOrderMark: ?Bytes) DecodedSource {
        return DecodedSource{
            .documentBuffer = std.ArrayList(parserTypes.CodePoint).empty.items,
            .codePoints = std.ArrayList(parserTypes.CodePoint).empty,
            .byteOrderMark = byteOrderMark,
            .utf8Faults = ByteDeque.empty,
            .utf16Faults = WordDeque.empty,
            .utf32Faults = PackedDwordDeque.empty,
            .trailingBytes = null,
            .faultReplacementOrigins = FaultReplacementOriginDeque.empty,
        };
    }
};
