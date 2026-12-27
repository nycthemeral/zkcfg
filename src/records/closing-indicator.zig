const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    pub const ClosingIndicatorContent = struct {
        closingIndicatorContentPosition: parserTypes.Position,
        closingIndicatorContent: parserTypes.CodePoint,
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

    closingIndicatorFirstPosition: ?parserTypes.Position = null,
    closingIndicatorFirst: ?parserTypes.CodePoint = null,
    closingIndicatorSecondPosition: ?parserTypes.Position = null,
    closingIndicatorSecond: ?parserTypes.CodePoint = null,
    closingIndicatorThirdPosition: ?parserTypes.Position = null,
    closingIndicatorThird: ?parserTypes.CodePoint = null,
    closingIndicatorContent: std.ArrayList(ClosingIndicatorContent) =
        std.ArrayList(ClosingIndicatorContent).empty,
    alarms0018: std.ArrayList(Alarm0018) = std.ArrayList(Alarm0018).empty,
    alarms0019: std.ArrayList(Alarm0019) = std.ArrayList(Alarm0019).empty,
    alarms0020: std.ArrayList(Alarm0020) = std.ArrayList(Alarm0020).empty,
};

pub const Result = struct {
    closingIndicator: Record,
    cursor: parserTypes.Cursor,
};
