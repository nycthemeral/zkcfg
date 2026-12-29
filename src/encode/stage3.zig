const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");
const encodeTypes = @import("../types/encode-types.zig");

pub fn rebuildSource(
    allocator: std.mem.Allocator,
    orderedSource: encodeTypes.OrderedSource,
) !encodeTypes.RebuiltSource {
    var rebuiltSource: encodeTypes.RebuiltSource =
        encodeTypes.RebuiltSource.init(orderedSource.byteOrderMark);

    if (orderedSource.byteOrderMark) |orderedByteOrderMark| {
        for (orderedByteOrderMark) |byteOrderMark| {
            try rebuiltSource.bytes.append(allocator, byteOrderMark);
        }
    }

    var orderedIterator: decodeTypes.ByteDeque.Iterator =
        orderedSource.bytes.iterator();
    while (orderedIterator.next()) |orderedContent| {
        try rebuiltSource.bytes.append(allocator, orderedContent);
    }

    rebuiltSource.sourceBytes = rebuiltSource.bytes.items;
    return rebuiltSource;
}
