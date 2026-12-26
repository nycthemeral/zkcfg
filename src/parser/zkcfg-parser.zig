const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const frontmatterRecord = @import("../records/frontmatter.zig");
const keyValuePairRecord = @import("../records/key-value-pair.zig");
const openingIndicatorParser = @import("../parser/opening-indicator.zig");
const closingIndicatorParser = @import("../parser/closing-indicator.zig");
const keyValuePairParser = @import("../parser/key-value-pair.zig");
const leadingWhitespaceParser = @import("../parser/leading-whitespace.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const alarms = @import("../parser/alarms.zig");

pub fn zkSourceScan(
    allocator: std.mem.Allocator,
    zkSource: parserTypes.DocumentBuffer,
) !frontmatterRecord.Record {
    var scanCursor: parserTypes.Cursor = parserTypes.Cursor{
        .buffer = zkSource,
        .position = parserTypes.Position{
            .lineNumber = 0,
            .columnNumber = 0,
        },
        .offset = 0,
    };
    var frontmatter: frontmatterRecord.Record = frontmatterRecord.Record.init(scanCursor.position);

    if (try leadingWhitespaceParser.recognizeLeadingWhitespace(
        allocator,
        frontmatter.leadingWhitespace,
        scanCursor,
    )) |recognizedLeadingWhitespace| {
        frontmatter.leadingWhitespace = recognizedLeadingWhitespace.leadingWhitespace;
        scanCursor = recognizedLeadingWhitespace.cursor;
    }

    if (try openingIndicatorParser.recognizeOpeningIndicator(
        allocator,
        scanCursor,
    )) |recognizedOpeningIndicator| {
        if (frontmatterTypes.Frontmatter.Rules.beginsDocument and
            frontmatterTypes.Frontmatter.Rules.prohibitsFrontmatterAfterFirstLine and
            recognizedOpeningIndicator.openingIndicator.openingIndicatorFirst ==
                frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first and
            recognizedOpeningIndicator.openingIndicator.openingIndicatorFirstPosition.lineNumber >
                frontmatter.bufferStart.lineNumber)
        {
            for (
                recognizedOpeningIndicator.openingIndicator.openingIndicatorContentPosition.items,
            ) |openingIndicatorContentPosition| {
                if (openingIndicatorContentPosition.lineNumber <
                    recognizedOpeningIndicator.openingIndicator.openingIndicatorFirstPosition.lineNumber and
                    frontmatter.alarms0011.items.len == 0)
                {
                    try frontmatter.alarms0011.append(
                        allocator,
                        frontmatterRecord.Record.Alarm0011{
                            .alarmPosition = recognizedOpeningIndicator.openingIndicator.openingIndicatorFirstPosition,
                        },
                    );
                }
            }

            if (frontmatter.alarms0011.items.len == 0) {
                try frontmatter.alarms0012.append(
                    allocator,
                    frontmatterRecord.Record.Alarm0012{
                        .alarmPosition = recognizedOpeningIndicator.openingIndicator.openingIndicatorFirstPosition,
                    },
                );
            }
        }

        try frontmatter.slots.append(
            allocator,
            parserTypes.ZkcfgRecord{
                .slotChain = parserTypes.SlotChain.column0Slots.column0Chain(
                    frontmatter.slots.items.len,
                ),
                .openingIndicator = recognizedOpeningIndicator.openingIndicator,
            },
        );
        scanCursor = recognizedOpeningIndicator.cursor;
    }

    scanCursor = cursorOps.advanceLine(scanCursor);

    if (try leadingWhitespaceParser.recognizeLeadingWhitespace(
        allocator,
        frontmatter.leadingWhitespace,
        scanCursor,
    )) |recognizedLeadingWhitespace| {
        frontmatter.leadingWhitespace = recognizedLeadingWhitespace.leadingWhitespace;
        scanCursor = recognizedLeadingWhitespace.cursor;
    }

    if (frontmatterTypes.Frontmatter.Content.requiresContent and
        frontmatter.slots.items.len == 1 and
        cursorOps.currentCodePoint(scanCursor) ==
            frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.first and
        cursorOps.currentCodePoint(cursorOps.advanceCodePoint(scanCursor)) ==
            frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.second and
        cursorOps.currentCodePoint(
            cursorOps.advanceCodePoint(cursorOps.advanceCodePoint(scanCursor)),
        ) == frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.third)
    {
        try frontmatter.alarms0016.append(
            allocator,
            frontmatterRecord.Record.Alarm0016{
                .alarmPosition = scanCursor.position,
            },
        );
    }

    while (cursorOps.currentCodePoint(scanCursor) != null and
        !(cursorOps.currentCodePoint(scanCursor) ==
            frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.first and
            cursorOps.currentCodePoint(cursorOps.advanceCodePoint(scanCursor)) ==
                frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.second and
            cursorOps.currentCodePoint(
                cursorOps.advanceCodePoint(cursorOps.advanceCodePoint(scanCursor)),
            ) == frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.third))
    {
        if (try keyValuePairParser.recognizeKeyValuePair(
            allocator,
            scanCursor,
        )) |recognizedKeyValuePair| {
            if (!(recognizedKeyValuePair.keyValuePair.colon ==
                frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
                recognizedKeyValuePair.keyValuePair.space ==
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space))
            {
                try frontmatter.alarms0025.append(
                    allocator,
                    frontmatterRecord.Record.Alarm0025{
                        .alarmPosition = recognizedKeyValuePair.keyValuePair.keyValuePairLocation.beginning,
                    },
                );
            }

            if (frontmatterTypes.Frontmatter.Rules.prohibitsEmptyValue and
                recognizedKeyValuePair.keyValuePair.colon ==
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
                recognizedKeyValuePair.keyValuePair.space ==
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space and
                recognizedKeyValuePair.keyValuePair.kvpContent.items.len == 0 and
                recognizedKeyValuePair.keyValuePair.value.items.len == 0)
            {
                try frontmatter.alarms0029.append(
                    allocator,
                    frontmatterRecord.Record.Alarm0029{
                        .alarmPosition = recognizedKeyValuePair.keyValuePair.valueLocation.beginning,
                    },
                );
            }

            if (frontmatterTypes.Frontmatter.Rules.prohibitsDuplicateKeys) {
                if (findDuplicateKeyPosition(
                    frontmatter,
                    recognizedKeyValuePair.keyValuePair,
                )) |duplicateKeyPosition| {
                    try frontmatter.alarms0030.append(
                        allocator,
                        frontmatterRecord.Record.Alarm0030{
                            .alarmPosition = duplicateKeyPosition,
                        },
                    );
                }
            }

            try frontmatter.slots.append(
                allocator,
                parserTypes.ZkcfgRecord{
                    .slotChain = parserTypes.SlotChain.column0Slots.column0Chain(
                        frontmatter.slots.items.len,
                    ),
                    .keyValuePair = recognizedKeyValuePair.keyValuePair,
                },
            );
            scanCursor = recognizedKeyValuePair.cursor;
        }

        scanCursor = cursorOps.advanceLine(scanCursor);

        if (try leadingWhitespaceParser.recognizeLeadingWhitespace(
            allocator,
            frontmatter.leadingWhitespace,
            scanCursor,
        )) |recognizedLeadingWhitespace| {
            frontmatter.leadingWhitespace = recognizedLeadingWhitespace.leadingWhitespace;
            scanCursor = recognizedLeadingWhitespace.cursor;
        }
    }

    if (try closingIndicatorParser.recognizeClosingIndicator(
        allocator,
        scanCursor,
    )) |recognizedClosingIndicator| {
        if (!frontmatterTypes.Frontmatter.Content.allowsEmptyContent and
            frontmatter.slots.items.len == 1 and
            frontmatter.alarms0016.items.len == 0)
        {
            try frontmatter.alarms0017.append(
                allocator,
                frontmatterRecord.Record.Alarm0017{
                    .alarmLocation = parserTypes.ContentLocation{
                        .beginning = recognizedClosingIndicator.closingIndicator.closingIndicatorFirstPosition,
                        .end = recognizedClosingIndicator.closingIndicator.closingIndicatorFirstPosition,
                    },
                },
            );
        }

        try frontmatter.slots.append(
            allocator,
            parserTypes.ZkcfgRecord{
                .slotChain = parserTypes.SlotChain.column0Slots.column0Chain(
                    frontmatter.slots.items.len,
                ),
                .closingIndicator = recognizedClosingIndicator.closingIndicator,
            },
        );
        scanCursor = recognizedClosingIndicator.cursor;
    } else {
        if (frontmatterTypes.Frontmatter.Rules.endsDocument) {
            for (frontmatter.slots.items) |frontmatterSlot| {
                if (frontmatterSlot.openingIndicator) |openingIndicator| {
                    if (openingIndicator.openingIndicatorFirst ==
                        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first and
                        frontmatter.alarms0024.items.len == 0)
                    {
                        try frontmatter.alarms0024.append(
                            allocator,
                            frontmatterRecord.Record.Alarm0024{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    }
                }
            }
        }
    }

    frontmatter.bufferEnd = scanCursor.position;
    frontmatter.alarms = try alarms.collectAlarms(allocator, frontmatter);

    return frontmatter;
}

fn findDuplicateKeyPosition(
    frontmatter: frontmatterRecord.Record,
    recognizedKeyValuePair: keyValuePairRecord.Record,
) ?parserTypes.Position {
    if (!(recognizedKeyValuePair.colon ==
        frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
        recognizedKeyValuePair.space ==
            frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space))
    {
        return null;
    }

    for (frontmatter.slots.items) |column0Slot| {
        if (column0Slot.keyValuePair) |recordedKeyValuePair| {
            if (recordedKeyValuePair.colon ==
                frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
                recordedKeyValuePair.space ==
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space and
                recordedKeyValuePair.key.items.len ==
                    recognizedKeyValuePair.key.items.len)
            {
                var recordedKeyDeque: parserTypes.CodePointDeque =
                    parserTypes.KeyDeque.fromVarCodePoints(recordedKeyValuePair.key.items);
                var recognizedKeyDeque: parserTypes.CodePointDeque =
                    parserTypes.KeyDeque.fromVarCodePoints(recognizedKeyValuePair.key.items);

                while (recordedKeyDeque.front() != null and
                    recordedKeyDeque.front() == recognizedKeyDeque.front())
                {
                    if (recordedKeyDeque.popFront() != null and
                        recognizedKeyDeque.popFront() != null)
                    {
                        if (recordedKeyDeque.front() == null and
                            recognizedKeyDeque.front() == null)
                        {
                            return recognizedKeyValuePair.keyLocation.beginning;
                        }
                    }
                }
            }
        }
    }

    return null;
}
