const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");
const stage1 = @import("stage1.zig");
const stage2 = @import("stage2.zig");
const stage3 = @import("stage3.zig");

pub fn decodeSource(
    allocator: std.mem.Allocator,
    sourceBytes: decodeTypes.Bytes,
) !decodeTypes.DecodedSource {
    return try stage3.decodeSource(
        allocator,
        try stage2.frameSource(
            allocator,
            try stage1.detectEncodingIdentity(sourceBytes),
        ),
    );
}

pub fn decodeUtf8Bytes(
    allocator: std.mem.Allocator,
    sourceBytes: decodeTypes.Bytes,
) !decodeTypes.DecodedSource {
    return try stage3.decodeSource(
        allocator,
        try stage2.frameSource(
            allocator,
            decodeTypes.DetectedSource{
                .utf8 = sourceBytes,
            },
        ),
    );
}
