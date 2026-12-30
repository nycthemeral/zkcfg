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

    pub const Alarm0027 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0027 {
            return Alarm0027{
                .alarmPosition = position,
            };
        }
    };

    openingIndicatorFirstPosition: ?parserTypes.Position = null,
    openingIndicatorFirst: ?parserTypes.CodePoint = null,
    openingIndicatorSecondPosition: ?parserTypes.Position = null,
    openingIndicatorSecond: ?parserTypes.CodePoint = null,
    openingIndicatorThirdPosition: ?parserTypes.Position = null,
    openingIndicatorThird: ?parserTypes.CodePoint = null,
    unexpectedContentPosition: std.ArrayList(UnexpectedContentPosition),
    unexpectedContent: std.ArrayList(UnexpectedContent),
    alarms0021: std.ArrayList(Alarm0021),
    alarms0022: std.ArrayList(Alarm0022),
    alarms0023: std.ArrayList(Alarm0023),
    alarms0027: std.ArrayList(Alarm0027),

    pub fn init(
        firstPosition: parserTypes.Position,
        first: parserTypes.CodePoint,
    ) Record {
        return Record{
            .openingIndicatorFirstPosition = firstPosition,
            .openingIndicatorFirst = first,
            .unexpectedContentPosition = std.ArrayList(UnexpectedContentPosition).empty,
            .unexpectedContent = std.ArrayList(UnexpectedContent).empty,
            .alarms0021 = std.ArrayList(Alarm0021).empty,
            .alarms0022 = std.ArrayList(Alarm0022).empty,
            .alarms0023 = std.ArrayList(Alarm0023).empty,
            .alarms0027 = std.ArrayList(Alarm0027).empty,
        };
    }
};

pub const Result = struct {
    openingIndicator: Record,
    cursor: parserTypes.Cursor,
};
