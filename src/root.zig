//! Root source file for the zkcfg package.
const std = @import("std");
pub const parserTypes = @import("types/parser-types.zig");
pub const frontmatterTypes = @import("types/frontmatter-types.zig");
pub const decodeTypes = @import("types/decode-types.zig");
pub const serializeTypes = @import("types/serialize-types.zig");
pub const encodeTypes = @import("types/encode-types.zig");
pub const frontmatter = @import("records/frontmatter.zig");
pub const reconciled = @import("records/reconciled.zig");
pub const leadingWhitespaceRecord = @import("records/leading-whitespace.zig");
pub const lineEnding = @import("records/line-ending.zig");
pub const openingIndicatorRecord = @import("records/opening-indicator.zig");
pub const closingIndicatorRecord = @import("records/closing-indicator.zig");
pub const keyValuePairRecord = @import("records/key-value-pair.zig");
pub const alarmRecord = @import("records/alarm.zig");
pub const parser = @import("parser/zkcfg-parser.zig");
pub const decode = @import("decode/zkcfg-decode.zig");
pub const leadingWhitespace = @import("parser/leading-whitespace.zig");
pub const openingIndicator = @import("parser/opening-indicator.zig");
pub const closingIndicator = @import("parser/closing-indicator.zig");
pub const keyValuePair = @import("parser/key-value-pair.zig");
pub const cursorOps = @import("parser/cursor-ops.zig");
pub const reconcile = @import("utils/reconcile.zig");
pub const serialize = @import("serialize/zkcfg-serialize.zig");
pub const encode = @import("encode/zkcfg-encode.zig");

pub fn parseSource(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: decodeTypes.FilePath,
) !frontmatter.Result {
    return try runParsing(
        allocator,
        try decode.decodeSource(
            allocator,
            try decodeTypes.SourceDirectory.cwd().readFileAlloc(
                io,
                filePath,
                allocator,
                decodeTypes.ReadLimit.unlimited,
            ),
        ),
    );
}

fn runParsing(
    allocator: std.mem.Allocator,
    decodedSource: decodeTypes.DecodedSource,
) !frontmatter.Result {
    return frontmatter.Result{
        .frontmatter = try parser.zkSourceScan(
            allocator,
            decodedSource.documentBuffer,
        ),
        .byteOrderMark = decodedSource.byteOrderMark,
        .utf8Faults = decodedSource.utf8Faults,
        .utf16Faults = decodedSource.utf16Faults,
        .utf32Faults = decodedSource.utf32Faults,
        .trailingBytes = decodedSource.trailingBytes,
        .faultReplacementOrigins = decodedSource.faultReplacementOrigins,
    };
}
