const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    pub const OpeningIndicatorContentPosition = struct {
        openingIndicatorContentPosition: parserTypes.Position,

        pub fn init(
            position: parserTypes.Position,
        ) OpeningIndicatorContentPosition {
            return OpeningIndicatorContentPosition{
                .openingIndicatorContentPosition = position,
            };
        }
    };

    pub const OpeningIndicatorContent = struct {
        openingIndicatorContent: parserTypes.CodePoint,

        pub fn init(
            content: parserTypes.CodePoint,
        ) OpeningIndicatorContent {
            return OpeningIndicatorContent{
                .openingIndicatorContent = content,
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

    openingIndicatorFirstPosition: ?parserTypes.Position = null,
    openingIndicatorFirst: ?parserTypes.CodePoint = null,
    openingIndicatorSecondPosition: ?parserTypes.Position = null,
    openingIndicatorSecond: ?parserTypes.CodePoint = null,
    openingIndicatorThirdPosition: ?parserTypes.Position = null,
    openingIndicatorThird: ?parserTypes.CodePoint = null,
    openingIndicatorContentPosition: std.ArrayList(
        OpeningIndicatorContentPosition,
    ),
    openingIndicatorContent: std.ArrayList(OpeningIndicatorContent),
    alarms0021: std.ArrayList(Alarm0021),
    alarms0022: std.ArrayList(Alarm0022),
    alarms0023: std.ArrayList(Alarm0023),

    pub fn init(
        firstPosition: parserTypes.Position,
        first: parserTypes.CodePoint,
        secondPosition: parserTypes.Position,
        second: parserTypes.CodePoint,
        thirdPosition: parserTypes.Position,
        third: parserTypes.CodePoint,
    ) Record {
        return Record{
            .openingIndicatorFirstPosition = firstPosition,
            .openingIndicatorFirst = first,
            .openingIndicatorSecondPosition = secondPosition,
            .openingIndicatorSecond = second,
            .openingIndicatorThirdPosition = thirdPosition,
            .openingIndicatorThird = third,
            .openingIndicatorContentPosition = std.ArrayList(
                OpeningIndicatorContentPosition,
            ).empty,
            .openingIndicatorContent = std.ArrayList(OpeningIndicatorContent).empty,
            .alarms0021 = std.ArrayList(Alarm0021).empty,
            .alarms0022 = std.ArrayList(Alarm0022).empty,
            .alarms0023 = std.ArrayList(Alarm0023).empty,
        };
    }
};

pub const Result = struct {
    openingIndicator: Record,
    cursor: parserTypes.Cursor,
};
