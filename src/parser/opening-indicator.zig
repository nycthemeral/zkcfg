const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const openingIndicator = @import("../records/opening-indicator.zig");
const cursorOps = @import("../parser/cursor-ops.zig");

pub fn recognizeOpeningIndicator(
    allocator: std.mem.Allocator,
    record: openingIndicator.Record,
    cursor: parserTypes.Cursor,
) !?openingIndicator.Result {
    if (cursorOps.currentCodePoint(cursor) == null) return null;
    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.lineFeed) return null;
    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.carriageReturn) return null;

    var scanCursor: parserTypes.Cursor = cursor;
    var recognizedOpeningIndicator: openingIndicator.Record = record;

    while (cursorOps.currentCodePoint(scanCursor) != null and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn and
        !(recognizedOpeningIndicator.openingIndicatorFirst ==
            frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first and
            recognizedOpeningIndicator.openingIndicatorSecond ==
                frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.second and
            recognizedOpeningIndicator.openingIndicatorThird ==
                frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.third))
    {
        if (recognizedOpeningIndicator.openingIndicatorFirst) |firstIndicator| {
            if (recognizedOpeningIndicator.openingIndicatorSecond) |secondIndicator| {
                if (cursorOps.currentCodePoint(scanCursor) ==
                    frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.third)
                {
                    if (cursorOps.currentCodePoint(scanCursor)) |thirdIndicator| {
                        recognizedOpeningIndicator.openingIndicatorThirdPosition = scanCursor.position;
                        recognizedOpeningIndicator.openingIndicatorThird = thirdIndicator;
                        scanCursor = cursorOps.advanceCodePoint(scanCursor);
                    }
                } else {
                    try recognizedOpeningIndicator.openingIndicatorContentPosition.append(
                        allocator,
                        recognizedOpeningIndicator.openingIndicatorFirstPosition,
                    );
                    try recognizedOpeningIndicator.openingIndicatorContent.append(
                        allocator,
                        firstIndicator,
                    );

                    if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                        if (firstIndicator == parserTypes.Whitespace.space) {
                            try recognizedOpeningIndicator.alarms0021.append(
                                allocator,
                                openingIndicator.Record.Alarm0021{
                                    .alarmPosition = recognizedOpeningIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }

                        if (firstIndicator == parserTypes.Whitespace.tab) {
                            try recognizedOpeningIndicator.alarms0022.append(
                                allocator,
                                openingIndicator.Record.Alarm0022{
                                    .alarmPosition = recognizedOpeningIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }

                        if (firstIndicator != parserTypes.Whitespace.space and
                            firstIndicator != parserTypes.Whitespace.tab)
                        {
                            try recognizedOpeningIndicator.alarms0023.append(
                                allocator,
                                openingIndicator.Record.Alarm0023{
                                    .alarmPosition = recognizedOpeningIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }
                    }

                    try recognizedOpeningIndicator.openingIndicatorContentPosition.append(
                        allocator,
                        recognizedOpeningIndicator.openingIndicatorSecondPosition,
                    );
                    try recognizedOpeningIndicator.openingIndicatorContent.append(
                        allocator,
                        secondIndicator,
                    );

                    if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                        if (secondIndicator == parserTypes.Whitespace.space) {
                            try recognizedOpeningIndicator.alarms0021.append(
                                allocator,
                                openingIndicator.Record.Alarm0021{
                                    .alarmPosition = recognizedOpeningIndicator.openingIndicatorSecondPosition,
                                },
                            );
                        }

                        if (secondIndicator == parserTypes.Whitespace.tab) {
                            try recognizedOpeningIndicator.alarms0022.append(
                                allocator,
                                openingIndicator.Record.Alarm0022{
                                    .alarmPosition = recognizedOpeningIndicator.openingIndicatorSecondPosition,
                                },
                            );
                        }

                        if (secondIndicator != parserTypes.Whitespace.space and
                            secondIndicator != parserTypes.Whitespace.tab)
                        {
                            try recognizedOpeningIndicator.alarms0023.append(
                                allocator,
                                openingIndicator.Record.Alarm0023{
                                    .alarmPosition = recognizedOpeningIndicator.openingIndicatorSecondPosition,
                                },
                            );
                        }
                    }

                    recognizedOpeningIndicator.openingIndicatorFirst = null;
                    recognizedOpeningIndicator.openingIndicatorFirstPosition = record.openingIndicatorFirstPosition;
                    recognizedOpeningIndicator.openingIndicatorSecond = null;
                    recognizedOpeningIndicator.openingIndicatorSecondPosition = record.openingIndicatorSecondPosition;
                }
            } else {
                if (cursorOps.currentCodePoint(scanCursor) ==
                    frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.second)
                {
                    if (cursorOps.currentCodePoint(scanCursor)) |secondIndicator| {
                        recognizedOpeningIndicator.openingIndicatorSecondPosition = scanCursor.position;
                        recognizedOpeningIndicator.openingIndicatorSecond = secondIndicator;
                        scanCursor = cursorOps.advanceCodePoint(scanCursor);
                    }
                } else {
                    try recognizedOpeningIndicator.openingIndicatorContentPosition.append(
                        allocator,
                        recognizedOpeningIndicator.openingIndicatorFirstPosition,
                    );
                    try recognizedOpeningIndicator.openingIndicatorContent.append(
                        allocator,
                        firstIndicator,
                    );

                    if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                        if (firstIndicator == parserTypes.Whitespace.space) {
                            try recognizedOpeningIndicator.alarms0021.append(
                                allocator,
                                openingIndicator.Record.Alarm0021{
                                    .alarmPosition = recognizedOpeningIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }

                        if (firstIndicator == parserTypes.Whitespace.tab) {
                            try recognizedOpeningIndicator.alarms0022.append(
                                allocator,
                                openingIndicator.Record.Alarm0022{
                                    .alarmPosition = recognizedOpeningIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }

                        if (firstIndicator != parserTypes.Whitespace.space and
                            firstIndicator != parserTypes.Whitespace.tab)
                        {
                            try recognizedOpeningIndicator.alarms0023.append(
                                allocator,
                                openingIndicator.Record.Alarm0023{
                                    .alarmPosition = recognizedOpeningIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }
                    }

                    recognizedOpeningIndicator.openingIndicatorFirst = null;
                    recognizedOpeningIndicator.openingIndicatorFirstPosition = record.openingIndicatorFirstPosition;
                }
            }
        } else {
            if (cursorOps.currentCodePoint(scanCursor) ==
                frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first)
            {
                if (cursorOps.currentCodePoint(scanCursor)) |firstIndicator| {
                    recognizedOpeningIndicator.openingIndicatorFirstPosition = scanCursor.position;
                    recognizedOpeningIndicator.openingIndicatorFirst = firstIndicator;
                    scanCursor = cursorOps.advanceCodePoint(scanCursor);
                }
            } else {
                if (cursorOps.currentCodePoint(scanCursor)) |openingIndicatorContent| {
                    try recognizedOpeningIndicator.openingIndicatorContentPosition.append(
                        allocator,
                        scanCursor.position,
                    );
                    try recognizedOpeningIndicator.openingIndicatorContent.append(
                        allocator,
                        openingIndicatorContent,
                    );

                    if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                        if (openingIndicatorContent == parserTypes.Whitespace.space) {
                            try recognizedOpeningIndicator.alarms0021.append(
                                allocator,
                                openingIndicator.Record.Alarm0021{
                                    .alarmPosition = scanCursor.position,
                                },
                            );
                        }

                        if (openingIndicatorContent == parserTypes.Whitespace.tab) {
                            try recognizedOpeningIndicator.alarms0022.append(
                                allocator,
                                openingIndicator.Record.Alarm0022{
                                    .alarmPosition = scanCursor.position,
                                },
                            );
                        }

                        if (openingIndicatorContent != parserTypes.Whitespace.space and
                            openingIndicatorContent != parserTypes.Whitespace.tab)
                        {
                            try recognizedOpeningIndicator.alarms0023.append(
                                allocator,
                                openingIndicator.Record.Alarm0023{
                                    .alarmPosition = scanCursor.position,
                                },
                            );
                        }
                    }

                    scanCursor = cursorOps.advanceCodePoint(scanCursor);
                }
            }
        }
    }

    if (recognizedOpeningIndicator.openingIndicatorThird == null) {
        if (recognizedOpeningIndicator.openingIndicatorFirst) |firstIndicator| {
            try recognizedOpeningIndicator.openingIndicatorContentPosition.append(
                allocator,
                recognizedOpeningIndicator.openingIndicatorFirstPosition,
            );
            try recognizedOpeningIndicator.openingIndicatorContent.append(
                allocator,
                firstIndicator,
            );

            if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                if (firstIndicator == parserTypes.Whitespace.space) {
                    try recognizedOpeningIndicator.alarms0021.append(
                        allocator,
                        openingIndicator.Record.Alarm0021{
                            .alarmPosition = recognizedOpeningIndicator.openingIndicatorFirstPosition,
                        },
                    );
                }

                if (firstIndicator == parserTypes.Whitespace.tab) {
                    try recognizedOpeningIndicator.alarms0022.append(
                        allocator,
                        openingIndicator.Record.Alarm0022{
                            .alarmPosition = recognizedOpeningIndicator.openingIndicatorFirstPosition,
                        },
                    );
                }

                if (firstIndicator != parserTypes.Whitespace.space and
                    firstIndicator != parserTypes.Whitespace.tab)
                {
                    try recognizedOpeningIndicator.alarms0023.append(
                        allocator,
                        openingIndicator.Record.Alarm0023{
                            .alarmPosition = recognizedOpeningIndicator.openingIndicatorFirstPosition,
                        },
                    );
                }
            }

            recognizedOpeningIndicator.openingIndicatorFirst = null;
            recognizedOpeningIndicator.openingIndicatorFirstPosition = record.openingIndicatorFirstPosition;
        }

        if (recognizedOpeningIndicator.openingIndicatorSecond) |secondIndicator| {
            try recognizedOpeningIndicator.openingIndicatorContentPosition.append(
                allocator,
                recognizedOpeningIndicator.openingIndicatorSecondPosition,
            );
            try recognizedOpeningIndicator.openingIndicatorContent.append(
                allocator,
                secondIndicator,
            );

            if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                if (secondIndicator == parserTypes.Whitespace.space) {
                    try recognizedOpeningIndicator.alarms0021.append(
                        allocator,
                        openingIndicator.Record.Alarm0021{
                            .alarmPosition = recognizedOpeningIndicator.openingIndicatorSecondPosition,
                        },
                    );
                }

                if (secondIndicator == parserTypes.Whitespace.tab) {
                    try recognizedOpeningIndicator.alarms0022.append(
                        allocator,
                        openingIndicator.Record.Alarm0022{
                            .alarmPosition = recognizedOpeningIndicator.openingIndicatorSecondPosition,
                        },
                    );
                }

                if (secondIndicator != parserTypes.Whitespace.space and
                    secondIndicator != parserTypes.Whitespace.tab)
                {
                    try recognizedOpeningIndicator.alarms0023.append(
                        allocator,
                        openingIndicator.Record.Alarm0023{
                            .alarmPosition = recognizedOpeningIndicator.openingIndicatorSecondPosition,
                        },
                    );
                }
            }

            recognizedOpeningIndicator.openingIndicatorSecond = null;
            recognizedOpeningIndicator.openingIndicatorSecondPosition = record.openingIndicatorSecondPosition;
        }
    }

    while (cursorOps.currentCodePoint(scanCursor) != null and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |openingIndicatorContent| {
            try recognizedOpeningIndicator.openingIndicatorContentPosition.append(
                allocator,
                scanCursor.position,
            );
            try recognizedOpeningIndicator.openingIndicatorContent.append(
                allocator,
                openingIndicatorContent,
            );

            if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                if (openingIndicatorContent == parserTypes.Whitespace.space) {
                    try recognizedOpeningIndicator.alarms0021.append(
                        allocator,
                        openingIndicator.Record.Alarm0021{
                            .alarmPosition = scanCursor.position,
                        },
                    );
                }

                if (openingIndicatorContent == parserTypes.Whitespace.tab) {
                    try recognizedOpeningIndicator.alarms0022.append(
                        allocator,
                        openingIndicator.Record.Alarm0022{
                            .alarmPosition = scanCursor.position,
                        },
                    );
                }

                if (openingIndicatorContent != parserTypes.Whitespace.space and
                    openingIndicatorContent != parserTypes.Whitespace.tab)
                {
                    try recognizedOpeningIndicator.alarms0023.append(
                        allocator,
                        openingIndicator.Record.Alarm0023{
                            .alarmPosition = scanCursor.position,
                        },
                    );
                }
            }

            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }
    }

    return openingIndicator.Result{
        .openingIndicator = recognizedOpeningIndicator,
        .cursor = scanCursor,
    };
}
