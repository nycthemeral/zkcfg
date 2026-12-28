const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    pub const Alarm0001 = struct {
        alarmPosition: parserTypes.Position,

        pub fn init(position: parserTypes.Position) Alarm0001 {
            return Alarm0001{
                .alarmPosition = position,
            };
        }
    };

    spacePosition: ?parserTypes.Position = null,
    space: ?parserTypes.CodePoint = null,
    tabPosition: ?parserTypes.Position = null,
    tab: ?parserTypes.CodePoint = null,
    alarms0001: std.ArrayList(Alarm0001),

    pub fn initSpace(
        position: parserTypes.Position,
        space: parserTypes.CodePoint,
    ) Record {
        return Record{
            .spacePosition = position,
            .space = space,
            .alarms0001 = std.ArrayList(Alarm0001).empty,
        };
    }

    pub fn initTab(
        position: parserTypes.Position,
        tab: parserTypes.CodePoint,
    ) Record {
        return Record{
            .tabPosition = position,
            .tab = tab,
            .alarms0001 = std.ArrayList(Alarm0001).empty,
        };
    }
};

pub const Result = struct {
    leadingWhitespace: Record,
    cursor: parserTypes.Cursor,
};
