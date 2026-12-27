const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const frontmatter = @import("../records/frontmatter.zig");
const openingIndicator = @import("../records/opening-indicator.zig");
const closingIndicator = @import("../records/closing-indicator.zig");
const keyValuePair = @import("../records/key-value-pair.zig");
const openingIndicatorParser = @import("../parser/opening-indicator.zig");
const closingIndicatorParser = @import("../parser/closing-indicator.zig");
const keyValuePairParser = @import("../parser/key-value-pair.zig");
const leadingWhitespaceParser = @import("../parser/leading-whitespace.zig");
const lineEndingParser = @import("../parser/line-ending.zig");
const cursorOps = @import("../parser/cursor-ops.zig");
const alarms = @import("../parser/alarms.zig");

pub fn zkSourceScan(
    allocator: std.mem.Allocator,
    zkSource: parserTypes.DocumentBuffer,
) !frontmatter.Record {
    var scanCursor: parserTypes.Cursor = parserTypes.Cursor{
        .buffer = zkSource,
        .position = parserTypes.Position{
            .lineNumber = 0,
            .columnNumber = 0,
        },
        .offset = 0,
    };
    var recognizedFrontmatter: frontmatter.Record = frontmatter.Record.init(scanCursor.position);
    var recognizedOpeningIndicator: openingIndicator.Record =
        openingIndicator.Record.init(scanCursor.position);

    while (cursorOps.currentCodePoint(scanCursor) != null and
        recognizedOpeningIndicator.openingIndicatorThird == null)
    {
        while (leadingWhitespaceParser.recognizeLeadingWhitespace(
            scanCursor,
        )) |recognizedLeadingWhitespace| {
            try recognizedFrontmatter.leadingWhitespace.append(
                allocator,
                recognizedLeadingWhitespace.leadingWhitespace,
            );
            scanCursor = recognizedLeadingWhitespace.cursor;
        }

        if (try openingIndicatorParser.recognizeOpeningIndicator(
            allocator,
            recognizedOpeningIndicator,
            scanCursor,
        )) |openingIndicatorResult| {
            recognizedOpeningIndicator = openingIndicatorResult.openingIndicator;
            scanCursor = openingIndicatorResult.cursor;
        }

        while (lineEndingParser.recognizeLineEnding(
            scanCursor,
        )) |recognizedLineEnding| {
            try recognizedFrontmatter.lineEndings.append(
                allocator,
                recognizedLineEnding.lineEnding,
            );
            scanCursor = recognizedLineEnding.cursor;
        }
        scanCursor = cursorOps.advanceCursorLine(scanCursor);
    }

    if (recognizedOpeningIndicator.openingIndicatorThird != null or
        parserTypes.KeyDeque.fromVarCodePoints(
            recognizedOpeningIndicator.openingIndicatorContent.items,
        ).front() != null)
    {
        if (frontmatterTypes.Frontmatter.Rules.beginsDocument and
            frontmatterTypes.Frontmatter.Rules.prohibitsFrontmatterAfterFirstLine and
            recognizedOpeningIndicator.openingIndicatorFirst ==
                frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first and
            recognizedOpeningIndicator.openingIndicatorFirstPosition.lineNumber >
                recognizedFrontmatter.bufferStart.lineNumber)
        {
            for (
                recognizedOpeningIndicator.openingIndicatorContentPosition.items,
            ) |openingIndicatorContentPosition| {
                if (openingIndicatorContentPosition.lineNumber <
                    recognizedOpeningIndicator.openingIndicatorFirstPosition.lineNumber and
                    recognizedFrontmatter.alarms0011.items.len == 0)
                {
                    try recognizedFrontmatter.alarms0011.append(
                        allocator,
                        frontmatter.Record.Alarm0011{
                            .alarmPosition = recognizedOpeningIndicator.openingIndicatorFirstPosition,
                        },
                    );
                }
            }

            if (recognizedFrontmatter.alarms0011.items.len == 0) {
                try recognizedFrontmatter.alarms0012.append(
                    allocator,
                    frontmatter.Record.Alarm0012{
                        .alarmPosition = recognizedOpeningIndicator.openingIndicatorFirstPosition,
                    },
                );
            }
        }

        try recognizedFrontmatter.slots.append(
            allocator,
            parserTypes.ZkcfgRecord{
                .slotChain = parserTypes.SlotChain.column0Slots.column0Chain(
                    recognizedFrontmatter.slots.items.len,
                ),
                .openingIndicator = recognizedOpeningIndicator,
            },
        );
    }

    while (leadingWhitespaceParser.recognizeLeadingWhitespace(
        scanCursor,
    )) |recognizedLeadingWhitespace| {
        try recognizedFrontmatter.leadingWhitespace.append(
            allocator,
            recognizedLeadingWhitespace.leadingWhitespace,
        );
        scanCursor = recognizedLeadingWhitespace.cursor;
    }

    if (frontmatterTypes.Frontmatter.Content.requiresContent and
        recognizedFrontmatter.slots.items.len == 1 and
        cursorOps.currentCodePoint(scanCursor) ==
            frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.first and
        cursorOps.currentCodePoint(cursorOps.advanceCodePoint(scanCursor)) ==
            frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.second and
        cursorOps.currentCodePoint(
            cursorOps.advanceCodePoint(cursorOps.advanceCodePoint(scanCursor)),
        ) == frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.third)
    {
        try recognizedFrontmatter.alarms0016.append(
            allocator,
            frontmatter.Record.Alarm0016{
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
                try recognizedFrontmatter.alarms0025.append(
                    allocator,
                    frontmatter.Record.Alarm0025{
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
                try recognizedFrontmatter.alarms0029.append(
                    allocator,
                    frontmatter.Record.Alarm0029{
                        .alarmPosition = recognizedKeyValuePair.keyValuePair.valueLocation.beginning,
                    },
                );
            }

            if (frontmatterTypes.Frontmatter.Rules.prohibitsDuplicateKeys) {
                if (findDuplicateKeyPosition(
                    recognizedFrontmatter,
                    recognizedKeyValuePair.keyValuePair,
                )) |duplicateKeyPosition| {
                    try recognizedFrontmatter.alarms0030.append(
                        allocator,
                        frontmatter.Record.Alarm0030{
                            .alarmPosition = duplicateKeyPosition,
                        },
                    );
                }
            }

            try recognizedFrontmatter.slots.append(
                allocator,
                parserTypes.ZkcfgRecord{
                    .slotChain = parserTypes.SlotChain.column0Slots.column0Chain(
                        recognizedFrontmatter.slots.items.len,
                    ),
                    .keyValuePair = recognizedKeyValuePair.keyValuePair,
                },
            );
            scanCursor = recognizedKeyValuePair.cursor;
        }

        while (lineEndingParser.recognizeLineEnding(
            scanCursor,
        )) |recognizedLineEnding| {
            try recognizedFrontmatter.lineEndings.append(
                allocator,
                recognizedLineEnding.lineEnding,
            );
            scanCursor = recognizedLineEnding.cursor;
        }
        scanCursor = cursorOps.advanceCursorLine(scanCursor);

        while (leadingWhitespaceParser.recognizeLeadingWhitespace(
            scanCursor,
        )) |recognizedLeadingWhitespace| {
            try recognizedFrontmatter.leadingWhitespace.append(
                allocator,
                recognizedLeadingWhitespace.leadingWhitespace,
            );
            scanCursor = recognizedLeadingWhitespace.cursor;
        }
    }

    var recognizedClosingIndicator: closingIndicator.Record =
        closingIndicator.Record.init(scanCursor.position);

    while (cursorOps.currentCodePoint(scanCursor) != null) {
        while (leadingWhitespaceParser.recognizeLeadingWhitespace(
            scanCursor,
        )) |recognizedLeadingWhitespace| {
            try recognizedFrontmatter.leadingWhitespace.append(
                allocator,
                recognizedLeadingWhitespace.leadingWhitespace,
            );
            scanCursor = recognizedLeadingWhitespace.cursor;
        }

        if (try closingIndicatorParser.recognizeClosingIndicator(
            allocator,
            recognizedClosingIndicator,
            scanCursor,
        )) |closingIndicatorResult| {
            recognizedClosingIndicator = closingIndicatorResult.closingIndicator;
            scanCursor = closingIndicatorResult.cursor;
        }

        while (lineEndingParser.recognizeLineEnding(
            scanCursor,
        )) |recognizedLineEnding| {
            try recognizedFrontmatter.lineEndings.append(
                allocator,
                recognizedLineEnding.lineEnding,
            );
            scanCursor = recognizedLineEnding.cursor;
        }
        scanCursor = cursorOps.advanceCursorLine(scanCursor);
    }

    if (recognizedClosingIndicator.closingIndicatorThird != null or
        parserTypes.KeyDeque.fromVarCodePoints(
            recognizedClosingIndicator.closingIndicatorContent.items,
        ).front() != null)
    {
        if (!frontmatterTypes.Frontmatter.Content.allowsEmptyContent and
            recognizedFrontmatter.slots.items.len == 1 and
            recognizedFrontmatter.alarms0016.items.len == 0)
        {
            try recognizedFrontmatter.alarms0017.append(
                allocator,
                frontmatter.Record.Alarm0017{
                    .alarmLocation = parserTypes.ContentLocation{
                        .beginning = recognizedClosingIndicator.closingIndicatorFirstPosition,
                        .end = recognizedClosingIndicator.closingIndicatorFirstPosition,
                    },
                },
            );
        }

        try recognizedFrontmatter.slots.append(
            allocator,
            parserTypes.ZkcfgRecord{
                .slotChain = parserTypes.SlotChain.column0Slots.column0Chain(
                    recognizedFrontmatter.slots.items.len,
                ),
                .closingIndicator = recognizedClosingIndicator,
            },
        );
    } else {
        if (frontmatterTypes.Frontmatter.Rules.endsDocument) {
            for (recognizedFrontmatter.slots.items) |frontmatterSlot| {
                if (frontmatterSlot.openingIndicator) |recordedOpeningIndicator| {
                    if (recordedOpeningIndicator.openingIndicatorFirst ==
                        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first and
                        recognizedFrontmatter.alarms0024.items.len == 0)
                    {
                        try recognizedFrontmatter.alarms0024.append(
                            allocator,
                            frontmatter.Record.Alarm0024{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    }
                }
            }
        }
    }

    recognizedFrontmatter.bufferEnd = scanCursor.position;
    recognizedFrontmatter.alarms = try alarms.collectAlarms(allocator, recognizedFrontmatter);

    return recognizedFrontmatter;
}

fn findDuplicateKeyPosition(
    recognizedFrontmatter: frontmatter.Record,
    recognizedKeyValuePair: keyValuePair.Record,
) ?parserTypes.Position {
    if (!(recognizedKeyValuePair.colon ==
        frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
        recognizedKeyValuePair.space ==
            frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space))
    {
        return null;
    }

    for (recognizedFrontmatter.slots.items) |column0Slot| {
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
