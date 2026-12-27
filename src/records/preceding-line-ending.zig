const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    pub const Alarm0012 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0012 {
            return Alarm0012{
                .alarmPosition = position,
            };
        }
    };

    carriageReturnPosition: ?parserTypes.Position = null,
    carriageReturn: ?parserTypes.CodePoint = null,
    lineFeedPosition: ?parserTypes.Position = null,
    lineFeed: ?parserTypes.CodePoint = null,
    alarms0012: std.ArrayList(Alarm0012) = std.ArrayList(Alarm0012).empty,
};

pub const Result = struct {
    precedingLineEnding: Record,
    cursor: parserTypes.Cursor,
};
