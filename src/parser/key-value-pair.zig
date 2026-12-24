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
        cursorOps.currentCodePoint(scanCursor) !=
            frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |key| {
            try keyValuePair.key.append(allocator, key);
            keyValuePair.keyLocation.end = scanCursor.position;
            keyValuePair.keyValuePairLocation.end = scanCursor.position;
            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }
    }

    if (cursorOps.currentCodePoint(scanCursor) ==
        frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |separator| {
            keyValuePair.separatorPosition = scanCursor.position;
            keyValuePair.separator = separator;
            keyValuePair.keyValuePairLocation.end = scanCursor.position;

            if (frontmatterTypes.Frontmatter.Rules.prohibitsEmptyKey and
                scanCursor.position.columnNumber == 0)
            {
                try keyValuePair.alarms0026.append(
                    allocator,
                    keyValuePairRecord.Record.Alarm0026{
                        .alarmPosition = scanCursor.position,
                    },
                );
            }

            scanCursor = cursorOps.advanceCodePoint(scanCursor);

            if (cursorOps.currentCodePoint(scanCursor) == parserTypes.Whitespace.tab) {
                try keyValuePair.alarms0028.append(
                    allocator,
                    keyValuePairRecord.Record.Alarm0028{
                        .alarmPosition = scanCursor.position,
                    },
                );
            }

            if (cursorOps.currentCodePoint(scanCursor) != null and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.Whitespace.space and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.Whitespace.tab and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn)
            {
                try keyValuePair.alarms0027.append(
                    allocator,
                    keyValuePairRecord.Record.Alarm0027{
                        .alarmPosition = scanCursor.position,
                    },
                );
            }
        }
    }

    if (cursorOps.currentCodePoint(scanCursor) ==
        frontmatterTypes.Frontmatter.Syntax.keyValuePair.space)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |space| {
            keyValuePair.spacePosition = scanCursor.position;
            keyValuePair.space = space;
            keyValuePair.keyValuePairLocation.end = scanCursor.position;
            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }
    } else {
        if (cursorOps.currentCodePoint(scanCursor)) |kvpContent| {
            if (kvpContent != parserTypes.LineEnding.lineFeed and
                kvpContent != parserTypes.LineEnding.carriageReturn)
            {
                try keyValuePair.kvpContentPosition.append(
                    allocator,
                    scanCursor.position,
                );
                try keyValuePair.kvpContent.append(
                    allocator,
                    kvpContent,
                );
                scanCursor = cursorOps.advanceCodePoint(scanCursor);
            }
        }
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
