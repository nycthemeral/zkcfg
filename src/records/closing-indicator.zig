const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    pub const UnexpectedContentPosition = struct {
        unexpectedContentPosition: parserTypes.Position,

        pub fn init(
            position: parserTypes.Position,
        ) UnexpectedContentPosition {
            return UnexpectedContentPosition{
                .unexpectedContentPosition = position,
            };
        }
    };

    pub const UnexpectedContent = struct {
        unexpectedContent: parserTypes.CodePoint,

        pub fn init(
            content: parserTypes.CodePoint,
        ) UnexpectedContent {
            return UnexpectedContent{
                .unexpectedContent = content,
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

    pub const Alarm0028 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0028 {
            return Alarm0028{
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
    unexpectedContentPosition: std.ArrayList(UnexpectedContentPosition),
    unexpectedContent: std.ArrayList(UnexpectedContent),
    alarms0018: std.ArrayList(Alarm0018),
    alarms0019: std.ArrayList(Alarm0019),
    alarms0020: std.ArrayList(Alarm0020),
    alarms0028: std.ArrayList(Alarm0028),

    pub fn init(
        firstPosition: parserTypes.Position,
        first: parserTypes.CodePoint,
    ) Record {
        return Record{
            .closingIndicatorFirstPosition = firstPosition,
            .closingIndicatorFirst = first,
            .unexpectedContentPosition = std.ArrayList(UnexpectedContentPosition).empty,
            .unexpectedContent = std.ArrayList(UnexpectedContent).empty,
            .alarms0018 = std.ArrayList(Alarm0018).empty,
            .alarms0019 = std.ArrayList(Alarm0019).empty,
            .alarms0020 = std.ArrayList(Alarm0020).empty,
            .alarms0028 = std.ArrayList(Alarm0028).empty,
        };
    }
};

pub const Result = struct {
    closingIndicator: Record,
    cursor: parserTypes.Cursor,
};
