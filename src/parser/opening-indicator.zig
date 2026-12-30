const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const openingIndicator = @import("../records/opening-indicator.zig");
const cursorOps = @import("../parser/cursor-ops.zig");

pub fn recognizeOpeningIndicator(
    allocator: std.mem.Allocator,
    cursor: parserTypes.Cursor,
) !?openingIndicator.Result {
    if (cursorOps.currentCodePoint(cursor) ==
        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first)
    {
        if (cursorOps.currentCodePoint(cursor)) |firstIndicator| {
            var recognizedOpeningIndicator: openingIndicator.Record =
                openingIndicator.Record.init(cursor.position, firstIndicator);
            var scanCursor: parserTypes.Cursor = cursorOps.advanceCodePoint(cursor);

            while (cursorOps.currentCodePoint(scanCursor) != null and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn and
                recognizedOpeningIndicator.openingIndicatorSecond !=
                    frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.second)
            {
                if (cursorOps.currentCodePoint(scanCursor) ==
                    frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.second)
                {
                    if (cursorOps.currentCodePoint(scanCursor)) |secondIndicator| {
                        recognizedOpeningIndicator.openingIndicatorSecondPosition = scanCursor.position;
                        recognizedOpeningIndicator.openingIndicatorSecond = secondIndicator;
                        scanCursor = cursorOps.advanceCodePoint(scanCursor);
                    }
                } else {
                    if (cursorOps.currentCodePoint(scanCursor)) |unexpectedContent| {
                        try recognizedOpeningIndicator.unexpectedContentPosition.append(
                            allocator,
                            openingIndicator.Record.UnexpectedContentPosition{
                                .unexpectedContentPosition = scanCursor.position,
                            },
                        );
                        try recognizedOpeningIndicator.unexpectedContent.append(
                            allocator,
                            openingIndicator.Record.UnexpectedContent{
                                .unexpectedContent = unexpectedContent,
                            },
                        );

                        if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                            if (unexpectedContent == parserTypes.Whitespace.space) {
                                try recognizedOpeningIndicator.alarms0021.append(
                                    allocator,
                                    openingIndicator.Record.Alarm0021{
                                        .alarmPosition = scanCursor.position,
                                    },
                                );
                            } else if (unexpectedContent == parserTypes.Whitespace.tab) {
                                try recognizedOpeningIndicator.alarms0022.append(
                                    allocator,
                                    openingIndicator.Record.Alarm0022{
                                        .alarmPosition = scanCursor.position,
                                    },
                                );
                            } else {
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

            while (cursorOps.currentCodePoint(scanCursor) != null and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn and
                recognizedOpeningIndicator.openingIndicatorThird !=
                    frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.third)
            {
                if (cursorOps.currentCodePoint(scanCursor) ==
                    frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.third)
                {
                    if (cursorOps.currentCodePoint(scanCursor)) |thirdIndicator| {
                        recognizedOpeningIndicator.openingIndicatorThirdPosition = scanCursor.position;
                        recognizedOpeningIndicator.openingIndicatorThird = thirdIndicator;
                        scanCursor = cursorOps.advanceCodePoint(scanCursor);
                    }
                } else {
                    if (cursorOps.currentCodePoint(scanCursor)) |unexpectedContent| {
                        try recognizedOpeningIndicator.unexpectedContentPosition.append(
                            allocator,
                            openingIndicator.Record.UnexpectedContentPosition{
                                .unexpectedContentPosition = scanCursor.position,
                            },
                        );
                        try recognizedOpeningIndicator.unexpectedContent.append(
                            allocator,
                            openingIndicator.Record.UnexpectedContent{
                                .unexpectedContent = unexpectedContent,
                            },
                        );

                        if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                            if (unexpectedContent == parserTypes.Whitespace.space) {
                                try recognizedOpeningIndicator.alarms0021.append(
                                    allocator,
                                    openingIndicator.Record.Alarm0021{
                                        .alarmPosition = scanCursor.position,
                                    },
                                );
                            } else if (unexpectedContent == parserTypes.Whitespace.tab) {
                                try recognizedOpeningIndicator.alarms0022.append(
                                    allocator,
                                    openingIndicator.Record.Alarm0022{
                                        .alarmPosition = scanCursor.position,
                                    },
                                );
                            } else {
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

            while (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators and
                cursorOps.currentCodePoint(scanCursor) != null and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn)
            {
                if (cursorOps.currentCodePoint(scanCursor)) |unexpectedContent| {
                    try recognizedOpeningIndicator.unexpectedContentPosition.append(
                        allocator,
                        openingIndicator.Record.UnexpectedContentPosition{
                            .unexpectedContentPosition = scanCursor.position,
                        },
                    );
                    try recognizedOpeningIndicator.unexpectedContent.append(
                        allocator,
                        openingIndicator.Record.UnexpectedContent{
                            .unexpectedContent = unexpectedContent,
                        },
                    );

                    if (unexpectedContent == parserTypes.Whitespace.space) {
                        try recognizedOpeningIndicator.alarms0021.append(
                            allocator,
                            openingIndicator.Record.Alarm0021{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    } else if (unexpectedContent == parserTypes.Whitespace.tab) {
                        try recognizedOpeningIndicator.alarms0022.append(
                            allocator,
                            openingIndicator.Record.Alarm0022{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    } else {
                        try recognizedOpeningIndicator.alarms0023.append(
                            allocator,
                            openingIndicator.Record.Alarm0023{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    }

                    scanCursor = cursorOps.advanceCodePoint(scanCursor);
                }
            }

            if (recognizedOpeningIndicator.openingIndicatorSecond == null or
                recognizedOpeningIndicator.openingIndicatorThird == null)
            {
                try recognizedOpeningIndicator.alarms0027.append(
                    allocator,
                    openingIndicator.Record.Alarm0027{
                        .alarmPosition = cursor.position,
                    },
                );
            }

            return openingIndicator.Result{
                .openingIndicator = recognizedOpeningIndicator,
                .cursor = scanCursor,
            };
        }
    }

    return null;
}
