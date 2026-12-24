const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");

pub const Record = struct {
    id: usize,
    location: parserTypes.ContentLocation,
    condition: []const u8,
    cause: []const u8,
};

pub const List = std.ArrayList(Record);
