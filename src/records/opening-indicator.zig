const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const lineEnding = @import("../records/line-ending.zig");

pub const Record = struct {
    pub const Alarm0021 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0021 {
            return Alarm0021{
                .alarmPosition = position,
            };
        }
    };

    pub const Alarm0022 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0022 {
            return Alarm0022{
                .alarmPosition = position,
            };
        }
    };

    pub const Alarm0023 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0023 {
            return Alarm0023{
                .alarmPosition = position,
            };
        }
    };

    openingIndicatorFirstPosition: parserTypes.Position,
    openingIndicatorFirst: ?parserTypes.CodePoint,
    openingIndicatorSecondPosition: parserTypes.Position,
    openingIndicatorSecond: ?parserTypes.CodePoint,
    openingIndicatorThirdPosition: parserTypes.Position,
    openingIndicatorThird: ?parserTypes.CodePoint,
    openingIndicatorContentPosition: std.ArrayList(parserTypes.Position),
    openingIndicatorContent: std.ArrayList(parserTypes.CodePoint),
    alarms0021: std.ArrayList(Alarm0021),
    alarms0022: std.ArrayList(Alarm0022),
    alarms0023: std.ArrayList(Alarm0023),

    pub fn init(position: parserTypes.Position) Record {
        return Record{
            .openingIndicatorFirstPosition = position,
            .openingIndicatorFirst = null,
            .openingIndicatorSecondPosition = position,
            .openingIndicatorSecond = null,
            .openingIndicatorThirdPosition = position,
            .openingIndicatorThird = null,
            .openingIndicatorContentPosition = std.ArrayList(parserTypes.Position).empty,
            .openingIndicatorContent = std.ArrayList(parserTypes.CodePoint).empty,
            .alarms0021 = std.ArrayList(Alarm0021).empty,
            .alarms0022 = std.ArrayList(Alarm0022).empty,
            .alarms0023 = std.ArrayList(Alarm0023).empty,
        };
    }
};

pub const Result = struct {
    openingIndicator: Record,
    lineEndings: std.ArrayList(lineEnding.Record),
    cursor: parserTypes.Cursor,
};
