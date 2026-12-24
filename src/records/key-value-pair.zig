const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    pub const Alarm0026 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0026 {
            return Alarm0026{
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

    pub const Alarm0028 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0028 {
            return Alarm0028{
                .alarmPosition = position,
            };
        }
    };

    keyValuePairLocation: parserTypes.ContentLocation,
    keyLocation: parserTypes.ContentLocation,
    key: std.ArrayList(parserTypes.CodePoint),
    separatorPosition: parserTypes.Position,
    separator: parserTypes.CodePoint,
    spacePosition: parserTypes.Position,
    space: parserTypes.CodePoint,
    valueLocation: parserTypes.ContentLocation,
    value: std.ArrayList(parserTypes.CodePoint),
    kvpContentPosition: std.ArrayList(parserTypes.Position),
    kvpContent: std.ArrayList(parserTypes.CodePoint),
    alarms0026: std.ArrayList(Alarm0026),
    alarms0027: std.ArrayList(Alarm0027),
    alarms0028: std.ArrayList(Alarm0028),

    pub fn init(position: parserTypes.Position) Record {
        return Record{
            .keyValuePairLocation = parserTypes.ContentLocation{
                .beginning = position,
                .end = position,
            },
            .keyLocation = parserTypes.ContentLocation{
                .beginning = position,
                .end = position,
            },
            .key = std.ArrayList(parserTypes.CodePoint).empty,
            .separatorPosition = position,
            .separator = 0,
            .spacePosition = position,
            .space = 0,
            .valueLocation = parserTypes.ContentLocation{
                .beginning = position,
                .end = position,
            },
            .value = std.ArrayList(parserTypes.CodePoint).empty,
            .kvpContentPosition = std.ArrayList(parserTypes.Position).empty,
            .kvpContent = std.ArrayList(parserTypes.CodePoint).empty,
            .alarms0026 = std.ArrayList(Alarm0026).empty,
            .alarms0027 = std.ArrayList(Alarm0027).empty,
            .alarms0028 = std.ArrayList(Alarm0028).empty,
        };
    }
};

pub const Result = struct {
    keyValuePair: Record,
    cursor: parserTypes.Cursor,
};
