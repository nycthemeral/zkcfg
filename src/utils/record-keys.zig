const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");
const encodeTypes = @import("../types/encode-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const parserTypes = @import("../types/parser-types.zig");
const reconciled = @import("../records/reconciled.zig");

pub fn collectKeys(
    allocator: std.mem.Allocator,
    reconciledZkcfgRecord: reconciled.ZkcfgRecord,
) !parserTypes.KeyEntries {
    var collectedKeys: parserTypes.KeyList =
        parserTypes.KeyList.init(reconciledZkcfgRecord);

    for (collectedKeys.slots.items) |reconciledSlot| {
        if (reconciledSlot.keyValuePair) |recordedKeyValuePair| {
            if (recordedKeyValuePair.colon ==
                frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
                recordedKeyValuePair.space ==
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space)
            {
                try collectedKeys.entries.append(
                    allocator,
                    try encodeKeyBytes(allocator, recordedKeyValuePair, reconciledSlot),
                );
            }
        }
    }

    return collectedKeys.entries;
}

fn encodeKeyBytes(
    allocator: std.mem.Allocator,
    recordedKeyValuePair: reconciled.KeyValuePair,
    reconciledSlot: reconciled.Slot,
) !decodeTypes.Bytes {
    var writer: encodeTypes.ByteWriter = encodeTypes.ByteWriter.init(allocator);
    var faultOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
        reconciledSlot.faultReplacementOrigins.iterator();

    for (recordedKeyValuePair.key.items) |recordedKey| {
        if (recordedKey == std.unicode.replacement_character) {
            if (faultOriginIterator.next()) |faultOrigin| {
                if (faultOrigin.utf8) |utf8Fault| {
                    try writer.writer.writeByte(utf8Fault);
                } else {
                    try writer.writer.printUnicodeCodepoint(recordedKey);
                }
            } else {
                try writer.writer.printUnicodeCodepoint(recordedKey);
            }
        } else {
            try writer.writer.printUnicodeCodepoint(recordedKey);
        }
    }

    return writer.written();
}
