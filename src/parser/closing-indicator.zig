const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const closingIndicatorRecord = @import("../records/closing-indicator.zig");
const lineEnding = @import("../records/line-ending.zig");
const lineEndingParser = @import("../parser/line-ending.zig");
const cursorOps = @import("../parser/cursor-ops.zig");

pub fn recognizeClosingIndicator(
    allocator: std.mem.Allocator,
    lineEndings: std.ArrayList(lineEnding.Record),
    cursor: parserTypes.Cursor,
) !?closingIndicatorRecord.Result {
    if (cursorOps.currentCodePoint(cursor) == null) return null;
    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.lineFeed) return null;
    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.carriageReturn) return null;

    var scanCursor: parserTypes.Cursor = cursor;
    var recognizedLineEndings: std.ArrayList(lineEnding.Record) = lineEndings;
    var closingIndicator: closingIndicatorRecord.Record =
        closingIndicatorRecord.Record.init(cursor.position);

    if (cursorOps.currentCodePoint(scanCursor) ==
        frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.first)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |firstIndicator| {
            closingIndicator.closingIndicatorFirstPosition = scanCursor.position;
            closingIndicator.closingIndicatorFirst = firstIndicator;
            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }

        if (cursorOps.currentCodePoint(scanCursor) ==
            frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.second)
        {
            if (cursorOps.currentCodePoint(scanCursor)) |secondIndicator| {
                closingIndicator.closingIndicatorSecondPosition = scanCursor.position;
                closingIndicator.closingIndicatorSecond = secondIndicator;
                scanCursor = cursorOps.advanceCodePoint(scanCursor);
            }

            if (cursorOps.currentCodePoint(scanCursor) ==
                frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.third)
            {
                if (cursorOps.currentCodePoint(scanCursor)) |thirdIndicator| {
                    closingIndicator.closingIndicatorThirdPosition = scanCursor.position;
                    closingIndicator.closingIndicatorThird = thirdIndicator;
                    scanCursor = cursorOps.advanceCodePoint(scanCursor);
                }
            }
        }
    }

    if (closingIndicator.closingIndicatorThird == null) {
        if (closingIndicator.closingIndicatorFirst) |firstIndicator| {
            try closingIndicator.closingIndicatorContentPosition.append(
                allocator,
                closingIndicator.closingIndicatorFirstPosition,
            );
            try closingIndicator.closingIndicatorContent.append(
                allocator,
                firstIndicator,
            );

            if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                if (firstIndicator == parserTypes.Whitespace.space) {
                    try closingIndicator.alarms0018.append(
                        allocator,
                        closingIndicatorRecord.Record.Alarm0018{
                            .alarmPosition = closingIndicator.closingIndicatorFirstPosition,
                        },
                    );
                }

                if (firstIndicator == parserTypes.Whitespace.tab) {
                    try closingIndicator.alarms0019.append(
                        allocator,
                        closingIndicatorRecord.Record.Alarm0019{
                            .alarmPosition = closingIndicator.closingIndicatorFirstPosition,
                        },
                    );
                }

                if (firstIndicator != parserTypes.Whitespace.space and
                    firstIndicator != parserTypes.Whitespace.tab)
                {
                    try closingIndicator.alarms0020.append(
                        allocator,
                        closingIndicatorRecord.Record.Alarm0020{
                            .alarmPosition = closingIndicator.closingIndicatorFirstPosition,
                        },
                    );
                }
            }

            closingIndicator.closingIndicatorFirst = null;
            closingIndicator.closingIndicatorFirstPosition = cursor.position;
        }

        if (closingIndicator.closingIndicatorSecond) |secondIndicator| {
            try closingIndicator.closingIndicatorContentPosition.append(
                allocator,
                closingIndicator.closingIndicatorSecondPosition,
            );
            try closingIndicator.closingIndicatorContent.append(
                allocator,
                secondIndicator,
            );

            if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                if (secondIndicator == parserTypes.Whitespace.space) {
                    try closingIndicator.alarms0018.append(
                        allocator,
                        closingIndicatorRecord.Record.Alarm0018{
                            .alarmPosition = closingIndicator.closingIndicatorSecondPosition,
                        },
                    );
                }

                if (secondIndicator == parserTypes.Whitespace.tab) {
                    try closingIndicator.alarms0019.append(
                        allocator,
                        closingIndicatorRecord.Record.Alarm0019{
                            .alarmPosition = closingIndicator.closingIndicatorSecondPosition,
                        },
                    );
                }

                if (secondIndicator != parserTypes.Whitespace.space and
                    secondIndicator != parserTypes.Whitespace.tab)
                {
                    try closingIndicator.alarms0020.append(
                        allocator,
                        closingIndicatorRecord.Record.Alarm0020{
                            .alarmPosition = closingIndicator.closingIndicatorSecondPosition,
                        },
                    );
                }
            }

            closingIndicator.closingIndicatorSecond = null;
            closingIndicator.closingIndicatorSecondPosition = cursor.position;
        }
    }

    while (cursorOps.currentCodePoint(scanCursor) != null) {
        if (cursorOps.currentCodePoint(scanCursor)) |closingIndicatorContent| {
            if (closingIndicatorContent == parserTypes.LineEnding.lineFeed or
                closingIndicatorContent == parserTypes.LineEnding.carriageReturn)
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
                try closingIndicator.closingIndicatorContentPosition.append(
                    allocator,
                    scanCursor.position,
                );
                try closingIndicator.closingIndicatorContent.append(
                    allocator,
                    closingIndicatorContent,
                );

                if (frontmatterTypes.Frontmatter.Rules.endsDocument and
                    closingIndicator.closingIndicatorThird ==
                        frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.third and
                    scanCursor.position.lineNumber >
                        closingIndicator.closingIndicatorFirstPosition.lineNumber and
                    closingIndicatorContent ==
                        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first)
                {
                    try closingIndicator.alarms0013.append(
                        allocator,
                        closingIndicatorRecord.Record.Alarm0013{
                            .alarmPosition = scanCursor.position,
                        },
                    );
                }

                if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                    if (closingIndicatorContent == parserTypes.Whitespace.space) {
                        try closingIndicator.alarms0018.append(
                            allocator,
                            closingIndicatorRecord.Record.Alarm0018{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    }

                    if (closingIndicatorContent == parserTypes.Whitespace.tab) {
                        try closingIndicator.alarms0019.append(
                            allocator,
                            closingIndicatorRecord.Record.Alarm0019{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    }

                    if (closingIndicatorContent != parserTypes.Whitespace.space and
                        closingIndicatorContent != parserTypes.Whitespace.tab)
                    {
                        try closingIndicator.alarms0020.append(
                            allocator,
                            closingIndicatorRecord.Record.Alarm0020{
                                .alarmPosition = scanCursor.position,
                            },
                        );
                    }
                }

                scanCursor = cursorOps.advanceCodePoint(scanCursor);
            }
        }
    }

    return closingIndicatorRecord.Result{
        .closingIndicator = closingIndicator,
        .lineEndings = recognizedLineEndings,
        .cursor = scanCursor,
    };
}
