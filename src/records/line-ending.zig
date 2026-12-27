const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    carriageReturnPosition: parserTypes.Position,
    carriageReturn: ?parserTypes.CodePoint,
    lineFeedPosition: parserTypes.Position,
    lineFeed: ?parserTypes.CodePoint,

    pub fn init(position: parserTypes.Position) Record {
        return Record{
            .carriageReturnPosition = position,
            .carriageReturn = null,
            .lineFeedPosition = position,
            .lineFeed = null,
        };
    }
};

pub const Result = struct {
    lineEndings: std.ArrayList(Record),
    cursor: parserTypes.Cursor,
};
