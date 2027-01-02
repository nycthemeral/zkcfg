const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const decodeTypes = @import("../types/decode-types.zig");
const alarmRecord = @import("alarm.zig");
const frontmatter = @import("frontmatter.zig");
const leadingWhitespace = @import("leading-whitespace.zig");
const lineEnding = @import("line-ending.zig");
const precedingLineEnding = @import("preceding-line-ending.zig");
const precedingContent = @import("preceding-content.zig");
const postLineEnding = @import("post-line-ending.zig");
const postContent = @import("post-content.zig");
const openingIndicator = @import("opening-indicator.zig");
const closingIndicator = @import("closing-indicator.zig");

pub const OpeningIndicator = struct {
    slotChain: parserTypes.SlotChain.column0Slots,
    openingIndicatorFirst: ?parserTypes.CodePoint = null,
    unexpectedContentAfterFirst: std.ArrayList(openingIndicator.Record.UnexpectedContent),
    openingIndicatorSecond: ?parserTypes.CodePoint = null,
    unexpectedContentAfterSecond: std.ArrayList(openingIndicator.Record.UnexpectedContent),
    openingIndicatorThird: ?parserTypes.CodePoint = null,
    unexpectedContentAfterThird: std.ArrayList(openingIndicator.Record.UnexpectedContent),

    pub fn init(slotChain: parserTypes.SlotChain.column0Slots) OpeningIndicator {
        return OpeningIndicator{
            .slotChain = slotChain,
            .unexpectedContentAfterFirst = std.ArrayList(openingIndicator.Record.UnexpectedContent).empty,
            .unexpectedContentAfterSecond = std.ArrayList(openingIndicator.Record.UnexpectedContent).empty,
            .unexpectedContentAfterThird = std.ArrayList(openingIndicator.Record.UnexpectedContent).empty,
        };
    }
};

pub const ClosingIndicator = struct {
    slotChain: parserTypes.SlotChain.column0Slots,
    closingIndicatorFirst: ?parserTypes.CodePoint = null,
    unexpectedContentAfterFirst: std.ArrayList(closingIndicator.Record.UnexpectedContent),
    closingIndicatorSecond: ?parserTypes.CodePoint = null,
    unexpectedContentAfterSecond: std.ArrayList(closingIndicator.Record.UnexpectedContent),
    closingIndicatorThird: ?parserTypes.CodePoint = null,
    unexpectedContentAfterThird: std.ArrayList(closingIndicator.Record.UnexpectedContent),

    pub fn init(slotChain: parserTypes.SlotChain.column0Slots) ClosingIndicator {
        return ClosingIndicator{
            .slotChain = slotChain,
            .unexpectedContentAfterFirst = std.ArrayList(closingIndicator.Record.UnexpectedContent).empty,
            .unexpectedContentAfterSecond = std.ArrayList(closingIndicator.Record.UnexpectedContent).empty,
            .unexpectedContentAfterThird = std.ArrayList(closingIndicator.Record.UnexpectedContent).empty,
        };
    }
};

pub const KeyValuePairError = error{
    EmptyKey,
    KeyStartsWithLeadingWhitespace,
    KeyStartsWithClosingIndicator,
    KeyContainsSeparator,
    KeyContainsLineEnding,
    EmptyValue,
    ValueContainsLineEnding,
};

pub const KeyValuePair = struct {
    slotChain: parserTypes.SlotChain.column0Slots,
    key: std.ArrayList(parserTypes.CodePoint),
    colon: ?parserTypes.CodePoint = null,
    space: ?parserTypes.CodePoint = null,
    value: std.ArrayList(parserTypes.CodePoint),

    pub fn init(slotChain: parserTypes.SlotChain.column0Slots) KeyValuePair {
        return KeyValuePair{
            .slotChain = slotChain,
            .key = std.ArrayList(parserTypes.CodePoint).empty,
            .value = std.ArrayList(parserTypes.CodePoint).empty,
        };
    }
};

pub const Slot = struct {
    position: parserTypes.Position,
    leadingWhitespace: ?leadingWhitespace.Record = null,
    precedingContent: ?precedingContent.Record = null,
    precedingLineEnding: ?precedingLineEnding.Record = null,
    openingIndicator: ?OpeningIndicator = null,
    lineEnding: ?lineEnding.Record = null,
    keyValuePair: ?KeyValuePair = null,
    closingIndicator: ?ClosingIndicator = null,
    postContent: ?postContent.Record = null,
    postLineEnding: ?postLineEnding.Record = null,
    faultReplacementOrigins: decodeTypes.FaultReplacementOriginDeque,

    pub fn init(position: parserTypes.Position) Slot {
        return Slot{
            .position = position,
            .faultReplacementOrigins = decodeTypes.FaultReplacementOriginDeque.empty,
        };
    }
};

pub const EncodingFaultError = error{
    Utf8Fault,
    Utf16Fault,
    Utf32Fault,
    TrailingBytes,
};

pub const EncodingFault = struct {
    position: parserTypes.Position,
    utf8: ?decodeTypes.Byte = null,
    utf16: ?decodeTypes.Word = null,
    utf32: ?decodeTypes.PackedDword = null,
    utf16TrailingBytes: ?decodeTypes.ByteDeque = null,
    utf32TrailingBytes: ?decodeTypes.ByteDeque = null,
};

pub const EncodingFaultEntries = std.ArrayList(EncodingFault);

pub const EncodingFaultList = struct {
    slots: std.ArrayList(Slot),
    entries: EncodingFaultEntries,

    pub fn init(record: ZkcfgRecord) EncodingFaultList {
        return EncodingFaultList{
            .slots = record.slots,
            .entries = EncodingFaultEntries.empty,
        };
    }
};

pub const ZkcfgRecord = struct {
    bufferStart: parserTypes.Position,
    bufferEnd: parserTypes.Position,
    byteOrderMark: ?decodeTypes.Bytes,
    alarms: alarmRecord.List,
    slots: std.ArrayList(Slot),

    pub fn init(parseResult: frontmatter.Result) ZkcfgRecord {
        return ZkcfgRecord{
            .bufferStart = parseResult.frontmatter.bufferStart,
            .bufferEnd = parseResult.frontmatter.bufferEnd,
            .byteOrderMark = parseResult.byteOrderMark,
            .alarms = parseResult.frontmatter.alarms,
            .slots = std.ArrayList(Slot).empty,
        };
    }

    pub fn initFromRecord(record: ZkcfgRecord) ZkcfgRecord {
        return ZkcfgRecord{
            .bufferStart = record.bufferStart,
            .bufferEnd = record.bufferEnd,
            .byteOrderMark = record.byteOrderMark,
            .alarms = record.alarms,
            .slots = std.ArrayList(Slot).empty,
        };
    }
};
