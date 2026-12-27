const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const openingIndicatorRecord = @import("../records/opening-indicator.zig");
const lineEnding = @import("../records/line-ending.zig");
const lineEndingParser = @import("../parser/line-ending.zig");
const cursorOps = @import("../parser/cursor-ops.zig");

pub fn recognizeOpeningIndicator(
    allocator: std.mem.Allocator,
    lineEndings: std.ArrayList(lineEnding.Record),
    cursor: parserTypes.Cursor,
) !?openingIndicatorRecord.Result {
    if (cursorOps.currentCodePoint(cursor) == null) return null;

    var scanCursor: parserTypes.Cursor = cursor;
    var recognizedLineEndings: std.ArrayList(lineEnding.Record) = lineEndings;
    var openingIndicator: openingIndicatorRecord.Record =
        openingIndicatorRecord.Record.init(cursor.position);

    while (cursorOps.currentCodePoint(scanCursor) != null and
        !(openingIndicator.openingIndicatorFirst ==
            frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first and
            openingIndicator.openingIndicatorSecond ==
                frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.second and
            openingIndicator.openingIndicatorThird ==
                frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.third))
    {
        if (openingIndicator.openingIndicatorFirst) |firstIndicator| {
            if (openingIndicator.openingIndicatorSecond) |secondIndicator| {
                if (cursorOps.currentCodePoint(scanCursor) ==
                    frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.third)
                {
                    if (cursorOps.currentCodePoint(scanCursor)) |thirdIndicator| {
                        openingIndicator.openingIndicatorThirdPosition = scanCursor.position;
                        openingIndicator.openingIndicatorThird = thirdIndicator;
                        scanCursor = cursorOps.advanceCodePoint(scanCursor);
                    }
                } else {
                    try openingIndicator.openingIndicatorContentPosition.append(
                        allocator,
                        openingIndicator.openingIndicatorFirstPosition,
                    );
                    try openingIndicator.openingIndicatorContent.append(
                        allocator,
                        firstIndicator,
                    );

                    if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                        if (firstIndicator == parserTypes.Whitespace.space) {
                            try openingIndicator.alarms0021.append(
                                allocator,
                                openingIndicatorRecord.Record.Alarm0021{
                                    .alarmPosition = openingIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }

                        if (firstIndicator == parserTypes.Whitespace.tab) {
                            try openingIndicator.alarms0022.append(
                                allocator,
                                openingIndicatorRecord.Record.Alarm0022{
                                    .alarmPosition = openingIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }

                        if (firstIndicator != parserTypes.Whitespace.space and
                            firstIndicator != parserTypes.Whitespace.tab)
                        {
                            try openingIndicator.alarms0023.append(
                                allocator,
                                openingIndicatorRecord.Record.Alarm0023{
                                    .alarmPosition = openingIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }
                    }

                    try openingIndicator.openingIndicatorContentPosition.append(
                        allocator,
                        openingIndicator.openingIndicatorSecondPosition,
                    );
                    try openingIndicator.openingIndicatorContent.append(
                        allocator,
                        secondIndicator,
                    );

                    if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                        if (secondIndicator == parserTypes.Whitespace.space) {
                            try openingIndicator.alarms0021.append(
                                allocator,
                                openingIndicatorRecord.Record.Alarm0021{
                                    .alarmPosition = openingIndicator.openingIndicatorSecondPosition,
                                },
                            );
                        }

                        if (secondIndicator == parserTypes.Whitespace.tab) {
                            try openingIndicator.alarms0022.append(
                                allocator,
                                openingIndicatorRecord.Record.Alarm0022{
                                    .alarmPosition = openingIndicator.openingIndicatorSecondPosition,
                                },
                            );
                        }

                        if (secondIndicator != parserTypes.Whitespace.space and
                            secondIndicator != parserTypes.Whitespace.tab)
                        {
                            try openingIndicator.alarms0023.append(
                                allocator,
                                openingIndicatorRecord.Record.Alarm0023{
                                    .alarmPosition = openingIndicator.openingIndicatorSecondPosition,
                                },
                            );
                        }
                    }

                    openingIndicator.openingIndicatorFirst = null;
                    openingIndicator.openingIndicatorFirstPosition = cursor.position;
                    openingIndicator.openingIndicatorSecond = null;
                    openingIndicator.openingIndicatorSecondPosition = cursor.position;
                }
            } else {
                if (cursorOps.currentCodePoint(scanCursor) ==
                    frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.second)
                {
                    if (cursorOps.currentCodePoint(scanCursor)) |secondIndicator| {
                        openingIndicator.openingIndicatorSecondPosition = scanCursor.position;
                        openingIndicator.openingIndicatorSecond = secondIndicator;
                        scanCursor = cursorOps.advanceCodePoint(scanCursor);
                    }
                } else {
                    try openingIndicator.openingIndicatorContentPosition.append(
                        allocator,
                        openingIndicator.openingIndicatorFirstPosition,
                    );
                    try openingIndicator.openingIndicatorContent.append(
                        allocator,
                        firstIndicator,
                    );

                    if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                        if (firstIndicator == parserTypes.Whitespace.space) {
                            try openingIndicator.alarms0021.append(
                                allocator,
                                openingIndicatorRecord.Record.Alarm0021{
                                    .alarmPosition = openingIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }

                        if (firstIndicator == parserTypes.Whitespace.tab) {
                            try openingIndicator.alarms0022.append(
                                allocator,
                                openingIndicatorRecord.Record.Alarm0022{
                                    .alarmPosition = openingIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }

                        if (firstIndicator != parserTypes.Whitespace.space and
                            firstIndicator != parserTypes.Whitespace.tab)
                        {
                            try openingIndicator.alarms0023.append(
                                allocator,
                                openingIndicatorRecord.Record.Alarm0023{
                                    .alarmPosition = openingIndicator.openingIndicatorFirstPosition,
                                },
                            );
                        }
                    }

                    openingIndicator.openingIndicatorFirst = null;
                    openingIndicator.openingIndicatorFirstPosition = cursor.position;
                }
            }
        } else {
            if (cursorOps.currentCodePoint(scanCursor) ==
                frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first)
            {
                if (cursorOps.currentCodePoint(scanCursor)) |firstIndicator| {
                    openingIndicator.openingIndicatorFirstPosition = scanCursor.position;
                    openingIndicator.openingIndicatorFirst = firstIndicator;
                    scanCursor = cursorOps.advanceCodePoint(scanCursor);
                }
            } else {
                if (cursorOps.currentCodePoint(scanCursor)) |openingIndicatorContent| {
                    if (openingIndicatorContent == parserTypes.LineEnding.lineFeed or
                        openingIndicatorContent == parserTypes.LineEnding.carriageReturn)
                    {
                        if (try lineEndingParser.recognizeLineEnding(
                            allocator,
                            recognizedLineEndings,
                            scanCursor,
                        )) |recognizedLineEnding| {
                            recognizedLineEndings = recognizedLineEnding.lineEndings;
                            scanCursor = recognizedLineEnding.cursor;
                        }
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
        }
    }

    if (openingIndicator.openingIndicatorThird == null) {
        if (openingIndicator.openingIndicatorFirst) |firstIndicator| {
            try openingIndicator.openingIndicatorContentPosition.append(
                allocator,
                openingIndicator.openingIndicatorFirstPosition,
            );
            try openingIndicator.openingIndicatorContent.append(
                allocator,
                firstIndicator,
            );

            if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                if (firstIndicator == parserTypes.Whitespace.space) {
                    try openingIndicator.alarms0021.append(
                        allocator,
                        openingIndicatorRecord.Record.Alarm0021{
                            .alarmPosition = openingIndicator.openingIndicatorFirstPosition,
                        },
                    );
                }

                if (firstIndicator == parserTypes.Whitespace.tab) {
                    try openingIndicator.alarms0022.append(
                        allocator,
                        openingIndicatorRecord.Record.Alarm0022{
                            .alarmPosition = openingIndicator.openingIndicatorFirstPosition,
                        },
                    );
                }

                if (firstIndicator != parserTypes.Whitespace.space and
                    firstIndicator != parserTypes.Whitespace.tab)
                {
                    try openingIndicator.alarms0023.append(
                        allocator,
                        openingIndicatorRecord.Record.Alarm0023{
                            .alarmPosition = openingIndicator.openingIndicatorFirstPosition,
                        },
                    );
                }
            }

            openingIndicator.openingIndicatorFirst = null;
            openingIndicator.openingIndicatorFirstPosition = cursor.position;
        }

        if (openingIndicator.openingIndicatorSecond) |secondIndicator| {
            try openingIndicator.openingIndicatorContentPosition.append(
                allocator,
                openingIndicator.openingIndicatorSecondPosition,
            );
            try openingIndicator.openingIndicatorContent.append(
                allocator,
                secondIndicator,
            );

            if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                if (secondIndicator == parserTypes.Whitespace.space) {
                    try openingIndicator.alarms0021.append(
                        allocator,
                        openingIndicatorRecord.Record.Alarm0021{
                            .alarmPosition = openingIndicator.openingIndicatorSecondPosition,
                        },
                    );
                }

                if (secondIndicator == parserTypes.Whitespace.tab) {
                    try openingIndicator.alarms0022.append(
                        allocator,
                        openingIndicatorRecord.Record.Alarm0022{
                            .alarmPosition = openingIndicator.openingIndicatorSecondPosition,
                        },
                    );
                }

                if (secondIndicator != parserTypes.Whitespace.space and
                    secondIndicator != parserTypes.Whitespace.tab)
                {
                    try openingIndicator.alarms0023.append(
                        allocator,
                        openingIndicatorRecord.Record.Alarm0023{
                            .alarmPosition = openingIndicator.openingIndicatorSecondPosition,
                        },
                    );
                }
            }

            openingIndicator.openingIndicatorSecond = null;
            openingIndicator.openingIndicatorSecondPosition = cursor.position;
        }
    }

    if (cursorOps.currentCodePoint(scanCursor) == null and
        openingIndicator.openingIndicatorThird == null and
        openingIndicator.openingIndicatorContent.items.len == 0)
    {
        return null;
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
        .lineEndings = recognizedLineEndings,
        .cursor = scanCursor,
    };
}
