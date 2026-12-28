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

    postContentPosition: ?parserTypes.Position = null,
    postContent: ?parserTypes.CodePoint = null,
    alarms0020: std.ArrayList(Alarm0020),

    pub fn init(
        position: parserTypes.Position,
        postContent: parserTypes.CodePoint,
    ) Record {
        return Record{
            .postContentPosition = position,
            .postContent = postContent,
            .alarms0020 = std.ArrayList(Alarm0020).empty,
        };
    }
};

pub const Result = struct {
    postContent: Record,
    cursor: parserTypes.Cursor,
};
