const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const frontmatter = @import("../records/frontmatter.zig");
const keyValuePair = @import("../records/key-value-pair.zig");
const lineEnding = @import("../records/line-ending.zig");
const openingIndicatorParser = @import("../parser/opening-indicator.zig");
const closingIndicatorParser = @import("../parser/closing-indicator.zig");
const keyValuePairParser = @import("../parser/key-value-pair.zig");
const leadingWhitespaceParser = @import("../parser/leading-whitespace.zig");
const lineEndingParser = @import("../parser/line-ending.zig");
const precedingContentParser = @import("../parser/preceding-content.zig");
const precedingLineEndingParser = @import("../parser/preceding-line-ending.zig");
const postContentParser = @import("../parser/post-content.zig");
const postLineEndingParser = @import("../parser/post-line-ending.zig");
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

    while (cursorOps.currentCodePoint(scanCursor) != null and
        recognizedFrontmatter.openingIndicatorPosition == null)
    {
        while (try leadingWhitespaceParser.recognizeLeadingWhitespace(
            allocator,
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
            scanCursor,
        )) |recognizedOpeningIndicator| {
            if (recognizedOpeningIndicator.openingIndicator.openingIndicatorSecond != null and
                recognizedOpeningIndicator.openingIndicator.openingIndicatorThird != null)
            {
                recognizedFrontmatter.openingIndicatorPosition =
                    recognizedOpeningIndicator.openingIndicator.openingIndicatorFirstPosition;
            }

            try recognizedFrontmatter.slots.append(
                allocator,
                parserTypes.ZkcfgRecord{
                    .slotChain = parserTypes.SlotChain.column0Slots.column0Chain(
                        recognizedFrontmatter.slots.items.len,
                    ),
                    .openingIndicator = recognizedOpeningIndicator.openingIndicator,
                },
            );
            scanCursor = recognizedOpeningIndicator.cursor;

            if (lineEndingParser.recognizeLineEnding(
                scanCursor,
            )) |recognizedLineEnding| {
                try recognizedFrontmatter.lineEndings.append(
                    allocator,
                    recognizedLineEnding.lineEnding,
                );
                scanCursor = recognizedLineEnding.cursor;
                scanCursor = cursorOps.advanceCursorLine(scanCursor);
            }
        } else if (try precedingLineEndingParser.recognizePrecedingLineEnding(
            allocator,
            scanCursor,
        )) |recognizedPrecedingLineEnding| {
            try recognizedFrontmatter.precedingLineEndings.append(
                allocator,
                recognizedPrecedingLineEnding.precedingLineEnding,
            );
            scanCursor = recognizedPrecedingLineEnding.cursor;
            scanCursor = cursorOps.advanceCursorLine(scanCursor);
        } else {
            while (try precedingContentParser.recognizePrecedingContent(
                allocator,
                scanCursor,
            )) |recognizedPrecedingContent| {
                try recognizedFrontmatter.precedingContent.append(
                    allocator,
                    recognizedPrecedingContent.precedingContent,
                );
                scanCursor = recognizedPrecedingContent.cursor;
            }

            if (lineEndingParser.recognizeLineEnding(
                scanCursor,
            )) |recognizedLineEnding| {
                try recognizedFrontmatter.lineEndings.append(
                    allocator,
                    recognizedLineEnding.lineEnding,
                );
                scanCursor = recognizedLineEnding.cursor;
                scanCursor = cursorOps.advanceCursorLine(scanCursor);
            }
        }
    }

    while (cursorOps.currentCodePoint(scanCursor) != null and
        recognizedFrontmatter.openingIndicatorPosition != null and
        recognizedFrontmatter.closingIndicatorPosition == null)
    {
        while (try leadingWhitespaceParser.recognizeLeadingWhitespace(
            allocator,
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
            scanCursor,
        )) |recognizedClosingIndicator| {
            if (recognizedClosingIndicator.closingIndicator.closingIndicatorSecond != null and
                recognizedClosingIndicator.closingIndicator.closingIndicatorThird != null)
            {
                recognizedFrontmatter.closingIndicatorPosition =
                    recognizedClosingIndicator.closingIndicator.closingIndicatorFirstPosition;

                if (recognizedFrontmatter.firstKeyValuePairPosition == null) {
                    if (recognizedFrontmatter.openingIndicatorPosition) |recordedOpeningIndicatorPosition| {
                        if (recognizedClosingIndicator.closingIndicator
                            .closingIndicatorFirstPosition) |recordedClosingIndicatorPosition|
                        {
                            if (lineEndingPosition(
                                recognizedFrontmatter.lineEndings.last(),
                            )) |recordedLineEndingPosition| {
                                if (frontmatterTypes.Frontmatter.Content.requiresContent and
                                    recordedLineEndingPosition.lineNumber ==
                                        recordedOpeningIndicatorPosition.lineNumber)
                                {
                                    try recognizedFrontmatter.alarms0016.append(
                                        allocator,
                                        frontmatter.Record.Alarm0016{
                                            .alarmPosition = recordedClosingIndicatorPosition,
                                        },
                                    );
                                } else if (!frontmatterTypes.Frontmatter.Content.allowsEmptyContent) {
                                    try recognizedFrontmatter.alarms0017.append(
                                        allocator,
                                        frontmatter.Record.Alarm0017{
                                            .alarmLocation = parserTypes.ContentLocation{
                                                .beginning = recordedClosingIndicatorPosition,
                                                .end = recordedClosingIndicatorPosition,
                                            },
                                        },
                                    );
                                }
                            }
                        }
                    }
                }
            }

            try recognizedFrontmatter.slots.append(
                allocator,
                parserTypes.ZkcfgRecord{
                    .slotChain = parserTypes.SlotChain.column0Slots.column0Chain(
                        recognizedFrontmatter.slots.items.len,
                    ),
                    .closingIndicator = recognizedClosingIndicator.closingIndicator,
                },
            );
            scanCursor = recognizedClosingIndicator.cursor;
        } else if (try keyValuePairParser.recognizeKeyValuePair(
            allocator,
            scanCursor,
        )) |recognizedKeyValuePair| {
            if (recognizedFrontmatter.firstKeyValuePairPosition == null) {
                recognizedFrontmatter.firstKeyValuePairPosition =
                    recognizedKeyValuePair.keyValuePair.keyValuePairLocation.beginning;
            }

            if (frontmatterTypes.Frontmatter.Rules.prohibitsDuplicateKeys and
                recognizedKeyValuePair.keyValuePair.colon ==
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
                recognizedKeyValuePair.keyValuePair.space ==
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space)
            {
                if (recognizedFrontmatter.seenKeys.get(
                    recognizedKeyValuePair.keyValuePair.keyHash,
                )) |recordedKey| {
                    if (matchKeyPosition(
                        recordedKey,
                        recognizedKeyValuePair.keyValuePair,
                    )) |duplicateKeyPosition| {
                        try recognizedFrontmatter.alarms0030.append(
                            allocator,
                            frontmatter.Record.Alarm0030{
                                .alarmPosition = duplicateKeyPosition,
                            },
                        );
                    } else if (findDuplicateKeyPosition(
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
                } else {
                    try recognizedFrontmatter.seenKeys.put(
                        allocator,
                        recognizedKeyValuePair.keyValuePair.keyHash,
                        recognizedKeyValuePair.keyValuePair.key.items,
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

        if (recognizedFrontmatter.closingIndicatorPosition == null) {
            if (lineEndingParser.recognizeLineEnding(
                scanCursor,
            )) |recognizedLineEnding| {
                try recognizedFrontmatter.lineEndings.append(
                    allocator,
                    recognizedLineEnding.lineEnding,
                );
                scanCursor = recognizedLineEnding.cursor;
                scanCursor = cursorOps.advanceCursorLine(scanCursor);
            }
        }
    }

    while (cursorOps.currentCodePoint(scanCursor) != null) {
        while (try leadingWhitespaceParser.recognizeLeadingWhitespace(
            allocator,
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
            scanCursor,
        )) |recognizedOpeningIndicator| {
            if (recognizedOpeningIndicator.openingIndicator.openingIndicatorSecond != null and
                recognizedOpeningIndicator.openingIndicator.openingIndicatorThird != null)
            {
                if (recognizedOpeningIndicator.openingIndicator
                    .openingIndicatorFirstPosition) |recordedOpeningIndicatorPosition|
                {
                    try recognizedFrontmatter.alarms0013.append(
                        allocator,
                        frontmatter.Record.Alarm0013{
                            .alarmPosition = recordedOpeningIndicatorPosition,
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
                    .openingIndicator = recognizedOpeningIndicator.openingIndicator,
                },
            );
            scanCursor = recognizedOpeningIndicator.cursor;

            if (lineEndingParser.recognizeLineEnding(
                scanCursor,
            )) |recognizedLineEnding| {
                try recognizedFrontmatter.lineEndings.append(
                    allocator,
                    recognizedLineEnding.lineEnding,
                );
                scanCursor = recognizedLineEnding.cursor;
                scanCursor = cursorOps.advanceCursorLine(scanCursor);
            }
        } else if (try postLineEndingParser.recognizePostLineEnding(
            allocator,
            scanCursor,
        )) |recognizedPostLineEnding| {
            try recognizedFrontmatter.postLineEndings.append(
                allocator,
                recognizedPostLineEnding.postLineEnding,
            );
            scanCursor = recognizedPostLineEnding.cursor;
            scanCursor = cursorOps.advanceCursorLine(scanCursor);
        } else {
            while (try postContentParser.recognizePostContent(
                allocator,
                scanCursor,
            )) |recognizedPostContent| {
                try recognizedFrontmatter.postContent.append(
                    allocator,
                    recognizedPostContent.postContent,
                );
                scanCursor = recognizedPostContent.cursor;
            }

            if (lineEndingParser.recognizeLineEnding(
                scanCursor,
            )) |recognizedLineEnding| {
                try recognizedFrontmatter.lineEndings.append(
                    allocator,
                    recognizedLineEnding.lineEnding,
                );
                scanCursor = recognizedLineEnding.cursor;
                scanCursor = cursorOps.advanceCursorLine(scanCursor);
            }
        }
    }

    if (frontmatterTypes.Frontmatter.Rules.endsDocument and
        recognizedFrontmatter.openingIndicatorPosition != null and
        recognizedFrontmatter.closingIndicatorPosition == null)
    {
        try recognizedFrontmatter.alarms0024.append(
            allocator,
            frontmatter.Record.Alarm0024{
                .alarmPosition = scanCursor.position,
            },
        );
    }

    recognizedFrontmatter.bufferEnd = scanCursor.position;
    recognizedFrontmatter.alarms = try alarms.collectAlarms(allocator, recognizedFrontmatter);

    return recognizedFrontmatter;
}

fn matchKeyPosition(
    recordedKey: parserTypes.VarCodePoints,
    recognizedKeyValuePair: keyValuePair.Record,
) ?parserTypes.Position {
    var recordedKeyDeque: parserTypes.CodePointDeque =
        parserTypes.KeyDeque.fromVarCodePoints(recordedKey);
    var recognizedKeyDeque: parserTypes.CodePointDeque =
        parserTypes.KeyDeque.fromVarCodePoints(recognizedKeyValuePair.key.items);

    if (recordedKeyDeque.front() == null and
        recognizedKeyDeque.front() == null)
    {
        return recognizedKeyValuePair.keyLocation.beginning;
    }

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

    return null;
}

fn lineEndingPosition(
    lineEndingRecord: ?lineEnding.Record,
) ?parserTypes.Position {
    if (lineEndingRecord) |recognizedLineEnding| {
        if (recognizedLineEnding.carriageReturnPosition) |carriageReturnPosition| {
            return carriageReturnPosition;
        }
        return recognizedLineEnding.lineFeedPosition;
    }
    return null;
}

fn findDuplicateKeyPosition(
    recognizedFrontmatter: frontmatter.Record,
    recognizedKeyValuePair: keyValuePair.Record,
) ?parserTypes.Position {
    for (recognizedFrontmatter.slots.items) |frontmatterSlot| {
        if (frontmatterSlot.keyValuePair) |recordedKeyValuePair| {
            if (recordedKeyValuePair.colon ==
                frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
                recordedKeyValuePair.space ==
                    frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space and
                recordedKeyValuePair.keyHash == recognizedKeyValuePair.keyHash)
            {
                if (matchKeyPosition(
                    recordedKeyValuePair.key.items,
                    recognizedKeyValuePair,
                )) |duplicateKeyPosition| {
                    return duplicateKeyPosition;
                }
            }
        }
    }

    return null;
}
