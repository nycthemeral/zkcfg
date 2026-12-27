const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const closingIndicator = @import("../records/closing-indicator.zig");
const cursorOps = @import("../parser/cursor-ops.zig");

pub fn recognizeClosingIndicator(
    allocator: std.mem.Allocator,
    cursor: parserTypes.Cursor,
) !?closingIndicator.Result {
    if (cursorOps.currentCodePoint(cursor) ==
        frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.first)
    {
        if (cursorOps.currentCodePoint(cursor)) |firstIndicator| {
            var recognizedClosingIndicator: closingIndicator.Record = closingIndicator.Record{
                .closingIndicatorFirstPosition = cursor.position,
                .closingIndicatorFirst = firstIndicator,
            };
            var scanCursor: parserTypes.Cursor = cursorOps.advanceCodePoint(cursor);

            while (cursorOps.currentCodePoint(scanCursor) != null and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn and
                recognizedClosingIndicator.closingIndicatorSecond !=
                    frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.second)
            {
                if (cursorOps.currentCodePoint(scanCursor) ==
                    frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.second)
                {
                    if (cursorOps.currentCodePoint(scanCursor)) |secondIndicator| {
                        recognizedClosingIndicator.closingIndicatorSecondPosition = scanCursor.position;
                        recognizedClosingIndicator.closingIndicatorSecond = secondIndicator;
                        scanCursor = cursorOps.advanceCodePoint(scanCursor);
                    }
                } else if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                    if (cursorOps.currentCodePoint(scanCursor)) |closingIndicatorContent| {
                        try recognizedClosingIndicator.closingIndicatorContent.append(
                            allocator,
                            closingIndicator.Record.ClosingIndicatorContent{
                                .closingIndicatorContentPosition = scanCursor.position,
                                .closingIndicatorContent = closingIndicatorContent,
                            },
                        );

                        if (closingIndicatorContent == parserTypes.Whitespace.space) {
                            try recognizedClosingIndicator.alarms0018.append(
                                allocator,
                                closingIndicator.Record.Alarm0018{
                                    .alarmPosition = scanCursor.position,
                                },
                            );
                        } else if (closingIndicatorContent == parserTypes.Whitespace.tab) {
                            try recognizedClosingIndicator.alarms0019.append(
                                allocator,
                                closingIndicator.Record.Alarm0019{
                                    .alarmPosition = scanCursor.position,
                                },
                            );
                        } else {
                            try recognizedClosingIndicator.alarms0020.append(
                                allocator,
                                closingIndicator.Record.Alarm0020{
                                    .alarmPosition = scanCursor.position,
                                },
                            );
                        }

                        scanCursor = cursorOps.advanceCodePoint(scanCursor);
                    }
                }
            }

            while (cursorOps.currentCodePoint(scanCursor) != null and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
                cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn and
                recognizedClosingIndicator.closingIndicatorThird !=
                    frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.third)
            {
                if (cursorOps.currentCodePoint(scanCursor) ==
                    frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.third)
                {
                    if (cursorOps.currentCodePoint(scanCursor)) |thirdIndicator| {
                        recognizedClosingIndicator.closingIndicatorThirdPosition = scanCursor.position;
                        recognizedClosingIndicator.closingIndicatorThird = thirdIndicator;
                        scanCursor = cursorOps.advanceCodePoint(scanCursor);
                    }
                } else if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                    if (cursorOps.currentCodePoint(scanCursor)) |closingIndicatorContent| {
                        try recognizedClosingIndicator.closingIndicatorContent.append(
                            allocator,
                            closingIndicator.Record.ClosingIndicatorContent{
                                .closingIndicatorContentPosition = scanCursor.position,
                                .closingIndicatorContent = closingIndicatorContent,
                            },
                        );

                        if (closingIndicatorContent == parserTypes.Whitespace.space) {
                            try recognizedClosingIndicator.alarms0018.append(
                                allocator,
                                closingIndicator.Record.Alarm0018{
                                    .alarmPosition = scanCursor.position,
                                },
                            );
                        } else if (closingIndicatorContent == parserTypes.Whitespace.tab) {
                            try recognizedClosingIndicator.alarms0019.append(
                                allocator,
                                closingIndicator.Record.Alarm0019{
                                    .alarmPosition = scanCursor.position,
                                },
                            );
                        } else {
                            try recognizedClosingIndicator.alarms0020.append(
                                allocator,
                                closingIndicator.Record.Alarm0020{
                                    .alarmPosition = scanCursor.position,
                                },
                            );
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
                if (cursorOps.currentCodePoint(scanCursor)) |closingIndicatorContent| {
                    try recognizedClosingIndicator.closingIndicatorContent.append(
                        allocator,
                        closingIndicator.Record.ClosingIndicatorContent{
                            .closingIndicatorContentPosition = scanCursor.position,
                            .closingIndicatorContent = closingIndicatorContent,
                        },
                    );

                    if (closingIndicatorContent == parserTypes.Whitespace.space) {
                        try recognizedClosingIndicator.alarms0018.append(
                            allocator,
                            closingIndicator.Record.Alarm0018{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    } else if (closingIndicatorContent == parserTypes.Whitespace.tab) {
                        try recognizedClosingIndicator.alarms0019.append(
                            allocator,
                            closingIndicator.Record.Alarm0019{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    } else {
                        try recognizedClosingIndicator.alarms0020.append(
                            allocator,
                            closingIndicator.Record.Alarm0020{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    }

                    scanCursor = cursorOps.advanceCodePoint(scanCursor);
                }
            }

            return closingIndicator.Result{
                .closingIndicator = recognizedClosingIndicator,
                .cursor = scanCursor,
            };
        }
    }

    return null;
}
