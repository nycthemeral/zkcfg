const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    pub const Alarm0001 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0001 {
            return Alarm0001{
                .alarmPosition = position,
            };
        }
    };

    leadingWhitespacePosition: parserTypes.Position,
    leadingWhitespace: parserTypes.CodePoint,
    alarms0001: std.ArrayList(Alarm0001) = std.ArrayList(Alarm0001).empty,
};

pub const Result = struct {
    leadingWhitespace: Record,
    cursor: parserTypes.Cursor,
};
