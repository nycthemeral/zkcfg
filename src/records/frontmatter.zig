const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const decodeTypes = @import("../types/decode-types.zig");
const leadingWhitespace = @import("../records/leading-whitespace.zig");
const lineEnding = @import("../records/line-ending.zig");
const precedingLineEnding = @import("../records/preceding-line-ending.zig");
const precedingContent = @import("../records/preceding-content.zig");
const postLineEnding = @import("../records/post-line-ending.zig");
const postContent = @import("../records/post-content.zig");
const alarmRecord = @import("../records/alarm.zig");

pub const Record = struct {
    pub const Alarm0013 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0013 {
            return Alarm0013{
                .alarmPosition = position,
            };
        }
    };

    pub const Alarm0016 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0016 {
            return Alarm0016{
                .alarmPosition = position,
            };
        }
    };

    pub const Alarm0017 = struct {
        alarmLocation: parserTypes.ContentLocation,

        pub fn init(position: parserTypes.Position) Alarm0017 {
            return Alarm0017{
                .alarmLocation = parserTypes.ContentLocation{
                    .beginning = position,
                    .end = position,
                },
            };
        }
    };

    pub const Alarm0024 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0024 {
            return Alarm0024{
                .alarmPosition = position,
            };
        }
    };

    pub const Alarm0030 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0030 {
            return Alarm0030{
                .alarmPosition = position,
            };
        }
    };

    bufferStart: parserTypes.Position,
    bufferEnd: parserTypes.Position,
    openingIndicatorPosition: ?parserTypes.Position = null,
    closingIndicatorPosition: ?parserTypes.Position = null,
    firstKeyValuePairPosition: ?parserTypes.Position = null,
    leadingWhitespace: std.ArrayList(leadingWhitespace.Record),
    lineEndings: std.ArrayList(lineEnding.Record),
    precedingLineEndings: std.ArrayList(precedingLineEnding.Record),
    precedingContent: std.ArrayList(precedingContent.Record),
    postLineEndings: std.ArrayList(postLineEnding.Record),
    postContent: std.ArrayList(postContent.Record),
    slots: std.ArrayList(parserTypes.ZkcfgRecord),
    seenKeys: parserTypes.SeenKeyMap,
    alarms0013: std.ArrayList(Alarm0013),
    alarms0016: std.ArrayList(Alarm0016),
    alarms0017: std.ArrayList(Alarm0017),
    alarms0024: std.ArrayList(Alarm0024),
    alarms0030: std.ArrayList(Alarm0030),
    alarms: alarmRecord.List,

    pub fn init(position: parserTypes.Position) Record {
        return Record{
            .bufferStart = position,
            .bufferEnd = position,
            .leadingWhitespace = std.ArrayList(leadingWhitespace.Record).empty,
            .lineEndings = std.ArrayList(lineEnding.Record).empty,
            .precedingLineEndings = std.ArrayList(precedingLineEnding.Record).empty,
            .precedingContent = std.ArrayList(precedingContent.Record).empty,
            .postLineEndings = std.ArrayList(postLineEnding.Record).empty,
            .postContent = std.ArrayList(postContent.Record).empty,
            .slots = std.ArrayList(parserTypes.ZkcfgRecord).empty,
            .seenKeys = parserTypes.SeenKeyMap.empty,
            .alarms0013 = std.ArrayList(Alarm0013).empty,
            .alarms0016 = std.ArrayList(Alarm0016).empty,
            .alarms0017 = std.ArrayList(Alarm0017).empty,
            .alarms0024 = std.ArrayList(Alarm0024).empty,
            .alarms0030 = std.ArrayList(Alarm0030).empty,
            .alarms = alarmRecord.List.empty,
        };
    }
};

pub const Result = struct {
    frontmatter: Record,
    byteOrderMark: ?decodeTypes.Bytes,
    utf8Faults: decodeTypes.ByteDeque,
    utf16Faults: decodeTypes.WordDeque,
    utf32Faults: decodeTypes.PackedDwordDeque,
    trailingBytes: ?decodeTypes.ByteDeque,
    faultReplacementOrigins: decodeTypes.FaultReplacementOriginDeque,
};
