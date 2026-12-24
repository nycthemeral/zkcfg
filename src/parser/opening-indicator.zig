const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const openingIndicatorRecord = @import("../records/opening-indicator.zig");
const cursorOps = @import("../parser/cursor-ops.zig");

pub fn recognizeOpeningIndicator(
    allocator: std.mem.Allocator,
    cursor: parserTypes.Cursor,
) !?openingIndicatorRecord.Result {
    if (cursorOps.currentCodePoint(cursor) == null) return null;

    var scanCursor: parserTypes.Cursor = cursor;
    var openingIndicator: openingIndicatorRecord.Record =
        openingIndicatorRecord.Record.init(cursor.position);

    while (cursorOps.currentCodePoint(scanCursor) != null and
        !(cursorOps.currentCodePoint(scanCursor) ==
            frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first and
            cursorOps.currentCodePoint(cursorOps.advanceCodePoint(scanCursor)) ==
                frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.second and
            cursorOps.currentCodePoint(
                cursorOps.advanceCodePoint(cursorOps.advanceCodePoint(scanCursor)),
            ) == frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.third))
    {
        if (cursorOps.currentCodePoint(scanCursor)) |openingIndicatorContent| {
            if (openingIndicatorContent == parserTypes.LineEnding.lineFeed or
                openingIndicatorContent == parserTypes.LineEnding.carriageReturn)
            {
                scanCursor = cursorOps.advanceLine(scanCursor);
            } else {
                try openingIndicator.openingIndicatorContentPosition.append(
                    allocator,
                    scanCursor.position,
                );
                try openingIndicator.openingIndicatorContent.append(
                    allocator,
                    openingIndicatorContent,
                );

                if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                    if (openingIndicatorContent == parserTypes.Whitespace.space) {
                        try openingIndicator.alarms0021.append(
                            allocator,
                            openingIndicatorRecord.Record.Alarm0021{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    }

                    if (openingIndicatorContent == parserTypes.Whitespace.tab) {
                        try openingIndicator.alarms0022.append(
                            allocator,
                            openingIndicatorRecord.Record.Alarm0022{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    }

                    if (openingIndicatorContent != parserTypes.Whitespace.space and
                        openingIndicatorContent != parserTypes.Whitespace.tab)
                    {
                        try openingIndicator.alarms0023.append(
                            allocator,
                            openingIndicatorRecord.Record.Alarm0023{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    }
                }

                scanCursor = cursorOps.advanceCodePoint(scanCursor);
            }
        }
    }

    if (cursorOps.currentCodePoint(scanCursor) == null and
        openingIndicator.openingIndicatorContent.items.len == 0)
    {
        return null;
    }

    if (cursorOps.currentCodePoint(scanCursor) ==
        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |firstIndicator| {
            openingIndicator.openingIndicatorFirstPosition = scanCursor.position;
            openingIndicator.openingIndicatorFirst = firstIndicator;
            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }
    }

    if (cursorOps.currentCodePoint(scanCursor) ==
        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.second)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |secondIndicator| {
            openingIndicator.openingIndicatorSecondPosition = scanCursor.position;
            openingIndicator.openingIndicatorSecond = secondIndicator;
            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }
    }

    if (cursorOps.currentCodePoint(scanCursor) ==
        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.third)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |thirdIndicator| {
            openingIndicator.openingIndicatorThirdPosition = scanCursor.position;
            openingIndicator.openingIndicatorThird = thirdIndicator;
            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }
    }

    while (cursorOps.currentCodePoint(scanCursor) != null and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |openingIndicatorContent| {
            try openingIndicator.openingIndicatorContentPosition.append(
                allocator,
                scanCursor.position,
            );
            try openingIndicator.openingIndicatorContent.append(
                allocator,
                openingIndicatorContent,
            );

            if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                if (openingIndicatorContent == parserTypes.Whitespace.space) {
                    try openingIndicator.alarms0021.append(
                        allocator,
                        openingIndicatorRecord.Record.Alarm0021{
                            .alarmPosition = scanCursor.position,
                        },
                    );
                }

                if (openingIndicatorContent == parserTypes.Whitespace.tab) {
                    try openingIndicator.alarms0022.append(
                        allocator,
                        openingIndicatorRecord.Record.Alarm0022{
                            .alarmPosition = scanCursor.position,
                        },
                    );
                }

                if (openingIndicatorContent != parserTypes.Whitespace.space and
                    openingIndicatorContent != parserTypes.Whitespace.tab)
                {
                    try openingIndicator.alarms0023.append(
                        allocator,
                        openingIndicatorRecord.Record.Alarm0023{
                            .alarmPosition = scanCursor.position,
                        },
                    );
                }
            }

            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }
    }

    return openingIndicatorRecord.Result{
        .openingIndicator = openingIndicator,
        .cursor = scanCursor,
    };
}
