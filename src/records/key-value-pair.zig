const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    pub const Alarm0025 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0025 {
            return Alarm0025{
                .alarmPosition = position,
            };
        }
    };

    pub const Alarm0026 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0026 {
            return Alarm0026{
                .alarmPosition = position,
            };
        }
    };

    pub const Alarm0029 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0029 {
            return Alarm0029{
                .alarmPosition = position,
            };
        }
    };

    keyValuePairLocation: parserTypes.ContentLocation,
    keyLocation: parserTypes.ContentLocation,
    key: std.ArrayList(parserTypes.CodePoint),
    keyHash: parserTypes.KeyHash,
    firstColonPosition: ?parserTypes.Position = null,
    colonPosition: parserTypes.Position,
    colon: ?parserTypes.CodePoint,
    spacePosition: parserTypes.Position,
    space: ?parserTypes.CodePoint,
    valueLocation: parserTypes.ContentLocation,
    value: std.ArrayList(parserTypes.CodePoint),
    alarms0025: std.ArrayList(Alarm0025),
    alarms0026: std.ArrayList(Alarm0026),
    alarms0029: std.ArrayList(Alarm0029),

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
            .keyHash = parserTypes.KeyHashParameters.offsetBasis,
            .colonPosition = position,
            .colon = null,
            .spacePosition = position,
            .space = null,
            .valueLocation = parserTypes.ContentLocation{
                .beginning = position,
                .end = position,
            },
            .value = std.ArrayList(parserTypes.CodePoint).empty,
            .alarms0025 = std.ArrayList(Alarm0025).empty,
            .alarms0026 = std.ArrayList(Alarm0026).empty,
            .alarms0029 = std.ArrayList(Alarm0029).empty,
        };
    }
};

pub const Result = struct {
    keyValuePair: Record,
    cursor: parserTypes.Cursor,
};
