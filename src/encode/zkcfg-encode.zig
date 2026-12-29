const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");
const encodeTypes = @import("../types/encode-types.zig");
const serializeTypes = @import("../types/serialize-types.zig");
const stage1 = @import("stage1.zig");
const stage2 = @import("stage2.zig");
const stage3 = @import("stage3.zig");

pub fn encodeSource(
    allocator: std.mem.Allocator,
    serializedZkcfgRecord: serializeTypes.SerializedZkcfgRecord,
    writeBuffer: decodeTypes.VarBytes,
) !encodeTypes.RebuiltSource {
    return try stage3.rebuildSource(
        allocator,
        try stage2.orderSource(
            try stage1.encodeSource(
                allocator,
                serializedZkcfgRecord,
            ),
            writeBuffer,
        ),
    );
}
