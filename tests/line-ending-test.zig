const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "line ending: LF after opening indicator and key-value pair records exact positions" {
    const testCondition = [12]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        'k',  ':', ' ', 'v',
        '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.lineEndings.items.len);

    try std.testing.expect(frontmatter.lineEndings.items[0].carriageReturnPosition == null);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, null),
        frontmatter.lineEndings.items[0].carriageReturn,
    );
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), frontmatter.lineEndings.items[0].lineFeed);
    try testHelpers.expectOptionalPositionEqual(0, 3, frontmatter.lineEndings.items[0].lineFeedPosition);

    try std.testing.expect(frontmatter.lineEndings.items[1].carriageReturnPosition == null);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, null),
        frontmatter.lineEndings.items[1].carriageReturn,
    );
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), frontmatter.lineEndings.items[1].lineFeed);
    try testHelpers.expectOptionalPositionEqual(1, 4, frontmatter.lineEndings.items[1].lineFeedPosition);
    arena.deinit();
}

test "line ending: lone CR and CR at end of buffer record carriage return without line feed" {
    const testCondition = [13]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\r',
        'k',  ':', ' ', 'v',
        '\r', '=', '=', '=',
        '\r',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 3), frontmatter.lineEndings.items.len);

    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        frontmatter.lineEndings.items[0].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(0, 3, frontmatter.lineEndings.items[0].carriageReturnPosition);
    try std.testing.expect(frontmatter.lineEndings.items[0].lineFeedPosition == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), frontmatter.lineEndings.items[0].lineFeed);

    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        frontmatter.lineEndings.items[1].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(1, 4, frontmatter.lineEndings.items[1].carriageReturnPosition);
    try std.testing.expect(frontmatter.lineEndings.items[1].lineFeedPosition == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), frontmatter.lineEndings.items[1].lineFeed);

    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        frontmatter.lineEndings.items[2].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(2, 3, frontmatter.lineEndings.items[2].carriageReturnPosition);
    try std.testing.expect(frontmatter.lineEndings.items[2].lineFeedPosition == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), frontmatter.lineEndings.items[2].lineFeed);
    try testHelpers.expectPositionEqual(3, 0, frontmatter.bufferEnd);
    arena.deinit();
}

test "line ending: CRLF records both code points at adjacent columns across the full scan" {
    const testCondition = [16]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\r', '\n',
        'k',  ':', ' ', 'v',  '\r',
        '\n', '=', '=', '=',  '\r',
        '\n',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 3), frontmatter.lineEndings.items.len);

    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        frontmatter.lineEndings.items[0].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(0, 3, frontmatter.lineEndings.items[0].carriageReturnPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), frontmatter.lineEndings.items[0].lineFeed);
    try testHelpers.expectOptionalPositionEqual(0, 4, frontmatter.lineEndings.items[0].lineFeedPosition);

    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        frontmatter.lineEndings.items[1].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(1, 4, frontmatter.lineEndings.items[1].carriageReturnPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), frontmatter.lineEndings.items[1].lineFeed);
    try testHelpers.expectOptionalPositionEqual(1, 5, frontmatter.lineEndings.items[1].lineFeedPosition);

    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        frontmatter.lineEndings.items[2].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(2, 3, frontmatter.lineEndings.items[2].carriageReturnPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), frontmatter.lineEndings.items[2].lineFeed);
    try testHelpers.expectOptionalPositionEqual(2, 4, frontmatter.lineEndings.items[2].lineFeedPosition);
    try testHelpers.expectPositionEqual(3, 0, frontmatter.bufferEnd);
    arena.deinit();
}

test "line ending: single-line buffer without line endings records zero line endings" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.lineEndings.items.len);
    arena.deinit();
}

test "line ending: parser records mixed CRLF, CR, and LF across opening, blank lines, pairs, and closing" {
    const testCondition = [30]zkcfg.parserTypes.CodePoint{
        '\n', '=', '=',  '=',  '\r', '\n',
        '\n', 'k', ':',  ' ',  'v',  '\r',
        'a',  ':', ' ',  '1',  '\n', '=',
        '=',  '=', '\r', '\n', 't',  'a',
        'i',  'l', '\r', 'e',  'n',  'd',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 7), frontmatter.lineEndings.items.len);

    try std.testing.expect(frontmatter.lineEndings.items[0].carriageReturnPosition == null);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, null),
        frontmatter.lineEndings.items[0].carriageReturn,
    );
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), frontmatter.lineEndings.items[0].lineFeed);
    try testHelpers.expectOptionalPositionEqual(0, 0, frontmatter.lineEndings.items[0].lineFeedPosition);

    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        frontmatter.lineEndings.items[1].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(1, 3, frontmatter.lineEndings.items[1].carriageReturnPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), frontmatter.lineEndings.items[1].lineFeed);
    try testHelpers.expectOptionalPositionEqual(1, 4, frontmatter.lineEndings.items[1].lineFeedPosition);

    try std.testing.expect(frontmatter.lineEndings.items[2].carriageReturnPosition == null);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, null),
        frontmatter.lineEndings.items[2].carriageReturn,
    );
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), frontmatter.lineEndings.items[2].lineFeed);
    try testHelpers.expectOptionalPositionEqual(2, 0, frontmatter.lineEndings.items[2].lineFeedPosition);

    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        frontmatter.lineEndings.items[3].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(3, 4, frontmatter.lineEndings.items[3].carriageReturnPosition);
    try std.testing.expect(frontmatter.lineEndings.items[3].lineFeedPosition == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), frontmatter.lineEndings.items[3].lineFeed);

    try std.testing.expect(frontmatter.lineEndings.items[4].carriageReturnPosition == null);
    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, null),
        frontmatter.lineEndings.items[4].carriageReturn,
    );
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), frontmatter.lineEndings.items[4].lineFeed);
    try testHelpers.expectOptionalPositionEqual(4, 4, frontmatter.lineEndings.items[4].lineFeedPosition);

    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        frontmatter.lineEndings.items[5].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(5, 3, frontmatter.lineEndings.items[5].carriageReturnPosition);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, '\n'), frontmatter.lineEndings.items[5].lineFeed);
    try testHelpers.expectOptionalPositionEqual(5, 4, frontmatter.lineEndings.items[5].lineFeedPosition);

    try std.testing.expectEqual(
        @as(?zkcfg.parserTypes.CodePoint, '\r'),
        frontmatter.lineEndings.items[6].carriageReturn,
    );
    try testHelpers.expectOptionalPositionEqual(6, 4, frontmatter.lineEndings.items[6].carriageReturnPosition);
    try std.testing.expect(frontmatter.lineEndings.items[6].lineFeedPosition == null);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), frontmatter.lineEndings.items[6].lineFeed);
    arena.deinit();
}
