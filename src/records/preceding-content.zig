const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    pub const Alarm0011 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0011 {
            return Alarm0011{
                .alarmPosition = position,
            };
        }
    };

    precedingContentPosition: ?parserTypes.Position = null,
    precedingContent: ?parserTypes.CodePoint = null,
    alarms0011: std.ArrayList(Alarm0011),

    pub fn init(
        position: parserTypes.Position,
        precedingContent: parserTypes.CodePoint,
    ) Record {
        return Record{
            .precedingContentPosition = position,
            .precedingContent = precedingContent,
            .alarms0011 = std.ArrayList(Alarm0011).empty,
        };
    }
};

pub const Result = struct {
    precedingContent: Record,
    cursor: parserTypes.Cursor,
};
