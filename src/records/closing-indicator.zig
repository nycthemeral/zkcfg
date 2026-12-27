const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const lineEnding = @import("../records/line-ending.zig");

pub const Record = struct {
    pub const Alarm0013 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0013 {
            return Alarm0013{
                .alarmPosition = position,
            };
        }
    };

    pub const Alarm0018 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0018 {
            return Alarm0018{
                .alarmPosition = position,
            };
        }
    };

    pub const Alarm0019 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0019 {
            return Alarm0019{
                .alarmPosition = position,
            };
        }
    };

    pub const Alarm0020 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0020 {
            return Alarm0020{
                .alarmPosition = position,
            };
        }
    };

    closingIndicatorFirstPosition: parserTypes.Position,
    closingIndicatorFirst: ?parserTypes.CodePoint,
    closingIndicatorSecondPosition: parserTypes.Position,
    closingIndicatorSecond: ?parserTypes.CodePoint,
    closingIndicatorThirdPosition: parserTypes.Position,
    closingIndicatorThird: ?parserTypes.CodePoint,
    closingIndicatorContentPosition: std.ArrayList(parserTypes.Position),
    closingIndicatorContent: std.ArrayList(parserTypes.CodePoint),
    alarms0013: std.ArrayList(Alarm0013),
    alarms0018: std.ArrayList(Alarm0018),
    alarms0019: std.ArrayList(Alarm0019),
    alarms0020: std.ArrayList(Alarm0020),

    pub fn init(position: parserTypes.Position) Record {
        return Record{
            .closingIndicatorFirstPosition = position,
            .closingIndicatorFirst = null,
            .closingIndicatorSecondPosition = position,
            .closingIndicatorSecond = null,
            .closingIndicatorThirdPosition = position,
            .closingIndicatorThird = null,
            .closingIndicatorContentPosition = std.ArrayList(parserTypes.Position).empty,
            .closingIndicatorContent = std.ArrayList(parserTypes.CodePoint).empty,
            .alarms0013 = std.ArrayList(Alarm0013).empty,
            .alarms0018 = std.ArrayList(Alarm0018).empty,
            .alarms0019 = std.ArrayList(Alarm0019).empty,
            .alarms0020 = std.ArrayList(Alarm0020).empty,
        };
    }
};

pub const Result = struct {
    closingIndicator: Record,
    lineEndings: std.ArrayList(lineEnding.Record),
    cursor: parserTypes.Cursor,
};
