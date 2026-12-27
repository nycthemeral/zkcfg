const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const closingIndicator = @import("../records/closing-indicator.zig");
const cursorOps = @import("../parser/cursor-ops.zig");

pub fn recognizeClosingIndicator(
    allocator: std.mem.Allocator,
    record: closingIndicator.Record,
    cursor: parserTypes.Cursor,
) !?closingIndicator.Result {
    if (cursorOps.currentCodePoint(cursor) == null) return null;
    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.lineFeed) return null;
    if (cursorOps.currentCodePoint(cursor) == parserTypes.LineEnding.carriageReturn) return null;

    var scanCursor: parserTypes.Cursor = cursor;
    var recognizedClosingIndicator: closingIndicator.Record = record;

    if (recognizedClosingIndicator.closingIndicatorThird == null and
        cursorOps.currentCodePoint(scanCursor) ==
            frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.first)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |firstIndicator| {
            recognizedClosingIndicator.closingIndicatorFirstPosition = scanCursor.position;
            recognizedClosingIndicator.closingIndicatorFirst = firstIndicator;
            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }

        if (cursorOps.currentCodePoint(scanCursor) ==
            frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.second)
        {
            if (cursorOps.currentCodePoint(scanCursor)) |secondIndicator| {
                recognizedClosingIndicator.closingIndicatorSecondPosition = scanCursor.position;
                recognizedClosingIndicator.closingIndicatorSecond = secondIndicator;
                scanCursor = cursorOps.advanceCodePoint(scanCursor);
            }

            if (cursorOps.currentCodePoint(scanCursor) ==
                frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.third)
            {
                if (cursorOps.currentCodePoint(scanCursor)) |thirdIndicator| {
                    recognizedClosingIndicator.closingIndicatorThirdPosition = scanCursor.position;
                    recognizedClosingIndicator.closingIndicatorThird = thirdIndicator;
                    scanCursor = cursorOps.advanceCodePoint(scanCursor);
                }
            }
        }
    }

    if (recognizedClosingIndicator.closingIndicatorThird == null) {
        if (recognizedClosingIndicator.closingIndicatorFirst) |firstIndicator| {
            try recognizedClosingIndicator.closingIndicatorContentPosition.append(
                allocator,
                recognizedClosingIndicator.closingIndicatorFirstPosition,
            );
            try recognizedClosingIndicator.closingIndicatorContent.append(
                allocator,
                firstIndicator,
            );

            if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                if (firstIndicator == parserTypes.Whitespace.space) {
                    try recognizedClosingIndicator.alarms0018.append(
                        allocator,
                        closingIndicator.Record.Alarm0018{
                            .alarmPosition = recognizedClosingIndicator.closingIndicatorFirstPosition,
                        },
                    );
                }

                if (firstIndicator == parserTypes.Whitespace.tab) {
                    try recognizedClosingIndicator.alarms0019.append(
                        allocator,
                        closingIndicator.Record.Alarm0019{
                            .alarmPosition = recognizedClosingIndicator.closingIndicatorFirstPosition,
                        },
                    );
                }

                if (firstIndicator != parserTypes.Whitespace.space and
                    firstIndicator != parserTypes.Whitespace.tab)
                {
                    try recognizedClosingIndicator.alarms0020.append(
                        allocator,
                        closingIndicator.Record.Alarm0020{
                            .alarmPosition = recognizedClosingIndicator.closingIndicatorFirstPosition,
                        },
                    );
                }
            }

            recognizedClosingIndicator.closingIndicatorFirst = null;
            recognizedClosingIndicator.closingIndicatorFirstPosition = record.closingIndicatorFirstPosition;
        }

        if (recognizedClosingIndicator.closingIndicatorSecond) |secondIndicator| {
            try recognizedClosingIndicator.closingIndicatorContentPosition.append(
                allocator,
                recognizedClosingIndicator.closingIndicatorSecondPosition,
            );
            try recognizedClosingIndicator.closingIndicatorContent.append(
                allocator,
                secondIndicator,
            );

            if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                if (secondIndicator == parserTypes.Whitespace.space) {
                    try recognizedClosingIndicator.alarms0018.append(
                        allocator,
                        closingIndicator.Record.Alarm0018{
                            .alarmPosition = recognizedClosingIndicator.closingIndicatorSecondPosition,
                        },
                    );
                }

                if (secondIndicator == parserTypes.Whitespace.tab) {
                    try recognizedClosingIndicator.alarms0019.append(
                        allocator,
                        closingIndicator.Record.Alarm0019{
                            .alarmPosition = recognizedClosingIndicator.closingIndicatorSecondPosition,
                        },
                    );
                }

                if (secondIndicator != parserTypes.Whitespace.space and
                    secondIndicator != parserTypes.Whitespace.tab)
                {
                    try recognizedClosingIndicator.alarms0020.append(
                        allocator,
                        closingIndicator.Record.Alarm0020{
                            .alarmPosition = recognizedClosingIndicator.closingIndicatorSecondPosition,
                        },
                    );
                }
            }

            recognizedClosingIndicator.closingIndicatorSecond = null;
            recognizedClosingIndicator.closingIndicatorSecondPosition = record.closingIndicatorSecondPosition;
        }
    }

    while (cursorOps.currentCodePoint(scanCursor) != null and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.lineFeed and
        cursorOps.currentCodePoint(scanCursor) != parserTypes.LineEnding.carriageReturn)
    {
        if (cursorOps.currentCodePoint(scanCursor)) |closingIndicatorContent| {
            try recognizedClosingIndicator.closingIndicatorContentPosition.append(
                allocator,
                scanCursor.position,
            );
            try recognizedClosingIndicator.closingIndicatorContent.append(
                allocator,
                closingIndicatorContent,
            );

            if (frontmatterTypes.Frontmatter.Rules.endsDocument and
                recognizedClosingIndicator.closingIndicatorThird ==
                    frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.third and
                scanCursor.position.lineNumber >
                    recognizedClosingIndicator.closingIndicatorFirstPosition.lineNumber and
                closingIndicatorContent ==
                    frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first)
            {
                try recognizedClosingIndicator.alarms0013.append(
                    allocator,
                    closingIndicator.Record.Alarm0013{
                        .alarmPosition = scanCursor.position,
                    },
                );
            }

            if (frontmatterTypes.Frontmatter.Rules.prohibitsContentOnSameLineAsIndicators) {
                if (closingIndicatorContent == parserTypes.Whitespace.space) {
                    try recognizedClosingIndicator.alarms0018.append(
                        allocator,
                        closingIndicator.Record.Alarm0018{
                            .alarmPosition = scanCursor.position,
                        },
                    );
                }

                if (closingIndicatorContent == parserTypes.Whitespace.tab) {
                    try recognizedClosingIndicator.alarms0019.append(
                        allocator,
                        closingIndicator.Record.Alarm0019{
                            .alarmPosition = scanCursor.position,
                        },
                    );
                }

                if (closingIndicatorContent != parserTypes.Whitespace.space and
                    closingIndicatorContent != parserTypes.Whitespace.tab)
                {
                    try recognizedClosingIndicator.alarms0020.append(
                        allocator,
                        closingIndicator.Record.Alarm0020{
                            .alarmPosition = scanCursor.position,
                        },
                    );
                }
            }

            scanCursor = cursorOps.advanceCodePoint(scanCursor);
        }
    }

    return closingIndicator.Result{
        .closingIndicator = recognizedClosingIndicator,
        .cursor = scanCursor,
    };
}
