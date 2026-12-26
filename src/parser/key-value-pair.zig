const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const keyValuePairRecord = @import("../records/key-value-pair.zig");
const cursorOps = @import("../parser/cursor-ops.zig");

pub fn recognizeKeyValuePair(
    allocator: std.mem.Allocator,
    cursor: parserTypes.Cursor,
) !?keyValuePairRecord.Result {
    if (cursorOps.currentCodePoint(cursor) == null) return null;
    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.lineFeed) return null;
    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.carriageReturn) return null;

    var scanCursor: parserTypes.Cursor = cursor;
    var keyValuePair: keyValuePairRecord.Record =
        keyValuePairRecord.Record.init(cursor.position);

    while (cursorOps.currentCodePoint(scanCursor) != null and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn and
        !(keyValuePair.colon ==
            frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
            keyValuePair.space ==
                frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space))
    {
        if (keyValuePair.colon) |colon| {
            if (cursorOps.currentCodePoint(scanCursor) ==
                frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space)
            {
                if (cursorOps.currentCodePoint(scanCursor)) |space| {
                    keyValuePair.spacePosition = scanCursor.position;
                    keyValuePair.space = space;
                    keyValuePair.keyValuePairLocation.end = scanCursor.position;
                    scanCursor = cursorOps.advanceCodePoint(scanCursor);
                }
            } else {
                try keyValuePair.key.append(allocator, colon);
                keyValuePair.keyLocation.end = keyValuePair.colonPosition;
                keyValuePair.keyValuePairLocation.end = keyValuePair.colonPosition;
                keyValuePair.colon = null;
                keyValuePair.colonPosition = cursor.position;
            }
        } else {
            if (cursorOps.currentCodePoint(scanCursor) ==
                frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon)
            {
                if (cursorOps.currentCodePoint(scanCursor)) |colon| {
                    keyValuePair.colonPosition = scanCursor.position;
                    keyValuePair.colon = colon;
                    keyValuePair.keyValuePairLocation.end = scanCursor.position;
                    scanCursor = cursorOps.advanceCodePoint(scanCursor);
                }
            } else {
                if (cursorOps.currentCodePoint(scanCursor)) |key| {
                    try keyValuePair.key.append(allocator, key);
                    keyValuePair.keyLocation.end = scanCursor.position;
                    keyValuePair.keyValuePairLocation.end = scanCursor.position;
                    scanCursor = cursorOps.advanceCodePoint(scanCursor);
                }
            }
        }
    }

    if (keyValuePair.colon) |colon| {
        if (keyValuePair.space == null) {
            try keyValuePair.key.append(allocator, colon);
            keyValuePair.keyLocation.end = keyValuePair.colonPosition;
            keyValuePair.keyValuePairLocation.end = keyValuePair.colonPosition;
            keyValuePair.colon = null;
            keyValuePair.colonPosition = cursor.position;
        }
    }

    if (keyValuePair.colon ==
        frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
        keyValuePair.space ==
            frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space and
        frontmatterTypes.Frontmatter.Rules.prohibitsEmptyKey and
        keyValuePair.colonPosition.columnNumber == 0)
    {
        try keyValuePair.alarms0026.append(
            allocator,
            keyValuePairRecord.Record.Alarm0026{
                .alarmPosition = keyValuePair.colonPosition,
            },
        );
    }

    keyValuePair.valueLocation.beginning = scanCursor.position;
    keyValuePair.valueLocation.end = scanCursor.position;

    while (cursorOps.currentCodePoint(scanCursor) != null and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |value| {
            try keyValuePair.value.append(allocator, value);
            keyValuePair.valueLocation.end = scanCursor.position;
            keyValuePair.keyValuePairLocation.end = scanCursor.position;
            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }
    }

    return keyValuePairRecord.Result{
        .keyValuePair = keyValuePair,
        .cursor = scanCursor,
    };
}
