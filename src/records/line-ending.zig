const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    carriageReturnPosition: ?parserTypes.Position = null,
    carriageReturn: ?parserTypes.CodePoint = null,
    lineFeedPosition: ?parserTypes.Position = null,
    lineFeed: ?parserTypes.CodePoint = null,
};

pub const Result = struct {
    lineEnding: Record,
    cursor: parserTypes.Cursor,
};
