//! Root source file for the zkcfg package.
const std = @import("std");
pub const decodeTypes = @import("types/decode-types.zig");
pub const encodeTypes = @import("types/encode-types.zig");
pub const parserTypes = @import("types/parser-types.zig");
pub const reconciled = @import("records/reconciled.zig");
const stdlibTypes = @import("types/stdlib-types.zig");
const frontmatter = @import("records/frontmatter.zig");
const decode = @import("decode/zkcfg-decode.zig");
const parser = @import("parser/zkcfg-parser.zig");
const reconcile = @import("utils/reconcile.zig");
const recordLookup = @import("utils/record-lookup.zig");
const recordKeys = @import("utils/record-keys.zig");
const recordCreate = @import("utils/record-create.zig");
const recordValidation = @import("utils/record-validation.zig");
const serialize = @import("serialize/zkcfg-serialize.zig");
const encode = @import("encode/zkcfg-encode.zig");

pub fn parseSourceFile(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: decodeTypes.FilePath,
) !reconciled.ZkcfgRecord {
    return try parseSourceMem(
        allocator,
        try decodeTypes.SourceDirectory.cwd().readFileAlloc(
            io,
            filePath,
            allocator,
            decodeTypes.ReadLimit.unlimited,
        ),
    );
}

pub fn writeSourceFile(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: decodeTypes.FilePath,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) !encodeTypes.RebuiltSource {
    return try writeRebuiltSource(
        io,
        filePath,
        try writeSourceMem(
            allocator,
            reconciledZkcfgRecord,
        ),
        stdlibTypes.WriteFileFlags.overwrite,
    );
}

pub fn createSourceFile(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: decodeTypes.FilePath,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) !encodeTypes.RebuiltSource {
    return try writeRebuiltSource(
        io,
        filePath,
        try writeSourceMem(
            allocator,
            reconciledZkcfgRecord,
        ),
        stdlibTypes.WriteFileFlags.exclusive,
    );
}

pub fn parseSourceMem(
    allocator: std.mem.Allocator,
    sourceBytes: decodeTypes.Bytes,
) !reconciled.ZkcfgRecord {
    return try reconcile.reconcileZkcfgRecord(
        allocator,
        try runParsing(
            allocator,
            try decode.decodeSource(
                allocator,
                sourceBytes,
            ),
        ),
    );
}

pub fn writeSourceMem(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) !encodeTypes.RebuiltSource {
    return try encode.encodeSource(
        allocator,
        try serialize.serializeZkcfgRecord(
            allocator,
            reconciledZkcfgRecord,
        ),
    );
}

pub fn createKeyValuePair(
    allocator: std.mem.Allocator,
    key: decodeTypes.Bytes,
    value: decodeTypes.Bytes,
) !reconciled.ZkcfgRecord {
    return try reconcile.reconcileZkcfgRecord(
        allocator,
        try runParsing(
            allocator,
            try recordCreate.buildKeyValuePairSource(
                allocator,
                key,
                value,
            ),
        ),
    );
}

pub fn listKeys(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) !parserTypes.KeyEntries {
    return try recordKeys.collectKeys(
        allocator,
        reconciledZkcfgRecord,
    );
}

pub fn validateEncoding(
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) reconciled.EncodingFaultError!reconciled.ZkcfgRecord {
    return try recordValidation.validateEncoding(reconciledZkcfgRecord);
}

pub fn listEncodingFaults(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) !reconciled.EncodingFaultEntries {
    return try recordValidation.collectEncodingFaults(
        allocator,
        reconciledZkcfgRecord,
    );
}

pub fn getKeyValuePair(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    key: decodeTypes.Bytes,
) !?decodeTypes.Bytes {
    return try recordLookup.getKeyValuePair(
        allocator,
        reconciledZkcfgRecord,
        key,
    );
}

pub fn replaceKeyValuePair(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    key: decodeTypes.Bytes,
    value: decodeTypes.Bytes,
) !reconciled.ZkcfgRecord {
    return try reparseRebuiltSource(
        allocator,
        try writeSourceMem(
            allocator,
            try recordLookup.replaceKeyValuePair(
                allocator,
                reconciledZkcfgRecord,
                key,
                value,
            ),
        ),
    );
}

pub fn appendKeyValuePair(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
    key: decodeTypes.Bytes,
    value: decodeTypes.Bytes,
) !reconciled.ZkcfgRecord {
    return try reparseRebuiltSource(
        allocator,
        try writeSourceMem(
            allocator,
            try recordLookup.appendKeyValuePair(
                allocator,
                reconciledZkcfgRecord,
                key,
                value,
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

fn reparseRebuiltSource(
    allocator: std.mem.Allocator,
    rebuiltSource: encodeTypes.RebuiltSource,
) !reconciled.ZkcfgRecord {
    return try parseSourceMem(allocator, rebuiltSource.sourceBytes);
}

fn writeRebuiltSource(
    io: std.Io,
    filePath: decodeTypes.FilePath,
    rebuiltSource: encodeTypes.RebuiltSource,
    flags: stdlibTypes.CreateFileOptions,
) !encodeTypes.RebuiltSource {
    try decodeTypes.SourceDirectory.cwd().writeFile(
        io,
        stdlibTypes.WriteFileOptions{
            .sub_path = filePath,
            .data = rebuiltSource.sourceBytes,
            .flags = flags,
        },
    );
    return rebuiltSource;
}
