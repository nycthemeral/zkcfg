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
    if (cursorOps.currentCodePoint(cursor) ==
        frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.first)
    {
        return null;
    }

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
        if (cursorOps.currentCodePoint(scanCursor) ==
            frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon)
        {
            if (keyValuePair.firstColonPosition == null) {
                keyValuePair.firstColonPosition = scanCursor.position;
            }
            keyValuePair.colonPosition = scanCursor.position;
            keyValuePair.keyValuePairLocation.end = scanCursor.position;
            scanCursor = cursorOps.advanceCodePoint(scanCursor);

            if (cursorOps.currentCodePoint(scanCursor) ==
                frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space)
            {
                if (frontmatterTypes.Frontmatter.Rules.prohibitsEmptyKey and
                    parserTypes.KeyDeque.fromVarCodePoints(
                        keyValuePair.key.items,
                    ).front() == null)
                {
                    try keyValuePair.alarms0026.append(
                        allocator,
                        keyValuePairRecord.Record.Alarm0026{
                            .alarmPosition = keyValuePair.colonPosition,
                        },
                    );
                }
                keyValuePair.colon =
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon;
                keyValuePair.spacePosition = scanCursor.position;
                keyValuePair.space =
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space;
                keyValuePair.keyValuePairLocation.end = scanCursor.position;
                scanCursor = cursorOps.advanceCodePoint(scanCursor);
            } else {
                try keyValuePair.key.append(
                    allocator,
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon,
                );
                keyValuePair.keyHash = (keyValuePair.keyHash ^
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon) *%
                    parserTypes.KeyHashParameters.prime;
                keyValuePair.keyLocation.end = keyValuePair.colonPosition;
                keyValuePair.keyValuePairLocation.end = keyValuePair.colonPosition;
            }
        } else if (cursorOps.currentCodePoint(scanCursor)) |key| {
            try keyValuePair.key.append(allocator, key);
            keyValuePair.keyHash =
                (keyValuePair.keyHash ^ key) *% parserTypes.KeyHashParameters.prime;
            keyValuePair.keyLocation.end = scanCursor.position;
            keyValuePair.keyValuePairLocation.end = scanCursor.position;
            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }
    }

    if (keyValuePair.colon ==
        frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
        keyValuePair.space ==
            frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space)
    {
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

        if (frontmatterTypes.Frontmatter.Rules.prohibitsEmptyValue and
            parserTypes.KeyDeque.fromVarCodePoints(
                keyValuePair.value.items,
            ).front() == null)
        {
            try keyValuePair.alarms0029.append(
                allocator,
                keyValuePairRecord.Record.Alarm0029{
                    .alarmPosition = keyValuePair.valueLocation.beginning,
                },
            );
        }
    } else {
        try keyValuePair.alarms0025.append(
            allocator,
            keyValuePairRecord.Record.Alarm0025{
                .alarmPosition = cursor.position,
            },
        );
    }

    return keyValuePairRecord.Result{
        .keyValuePair = keyValuePair,
        .cursor = scanCursor,
    };
}
