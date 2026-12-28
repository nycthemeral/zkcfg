const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    pub const Alarm0020 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0020 {
            return Alarm0020{
                .alarmPosition = position,
            };
        }
    };

    carriageReturnPosition: ?parserTypes.Position = null,
    carriageReturn: ?parserTypes.CodePoint = null,
    lineFeedPosition: ?parserTypes.Position = null,
    lineFeed: ?parserTypes.CodePoint = null,
    alarms0020: std.ArrayList(Alarm0020),

    pub fn initCarriageReturn(
        position: parserTypes.Position,
        carriageReturn: parserTypes.CodePoint,
    ) Record {
        return Record{
            .carriageReturnPosition = position,
            .carriageReturn = carriageReturn,
            .alarms0020 = std.ArrayList(Alarm0020).empty,
        };
    }

    pub fn initLineFeed(
        position: parserTypes.Position,
        lineFeed: parserTypes.CodePoint,
    ) Record {
        return Record{
            .lineFeedPosition = position,
            .lineFeed = lineFeed,
            .alarms0020 = std.ArrayList(Alarm0020).empty,
        };
    }
};

pub const Result = struct {
    postLineEnding: Record,
    cursor: parserTypes.Cursor,
};
