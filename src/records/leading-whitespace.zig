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
    alarm0001: Alarm0001,

    pub fn init(
        position: parserTypes.Position,
        leadingWhitespace: parserTypes.CodePoint,
    ) Record {
        return Record{
            .leadingWhitespacePosition = position,
            .leadingWhitespace = leadingWhitespace,
            .alarm0001 = Alarm0001{
                .alarmPosition = position,
            },
        };
    }
};

pub const Result = struct {
    leadingWhitespace: std.ArrayList(Record),
    cursor: parserTypes.Cursor,
};
