const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "alarm 0011: content line before opening fence emits one ALARM-0011 and no ALARM-0012" {
    const testCondition = [20]zkcfg.parserTypes.CodePoint{
        'p', 'r',  'e', 'f', 'a',  'c',
        'e', '\n', '=', '=', '=',  '\n',
        'k', ':',  ' ', 'v', '\n', '=',
        '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0011.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0011.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0012.items.len);
    arena.deinit();
}

test "alarm 0011: multiple content lines before opening fence emit a single ALARM-0011" {
    const testCondition = [21]zkcfg.parserTypes.CodePoint{
        'a', '\n', 'b', 'c', '\n', '=', '=', '=', '\n',
        'k', ':',  ' ', 'v', '\n', '=', '=', '=', '\n',
        'x', 'y',  'z',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), testCondition[0..17]);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0011.items.len);
    try testHelpers.expectPositionEqual(2, 0, frontmatter.alarms0011.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0012.items.len);
    arena.deinit();
}

test "alarm 0011: indented opening fence after content records opening column in ALARM-0011" {
    const testCondition = [16]zkcfg.parserTypes.CodePoint{
        'a', '\n', ' ', ' ', '=',  '=', '=', '\n',
        'k', ':',  ' ', 'v', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0011.items.len);
    try testHelpers.expectPositionEqual(1, 2, frontmatter.alarms0011.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0012.items.len);
    arena.deinit();
}

test "alarm 0011: content without an opening fence emits neither ALARM-0011 nor ALARM-0012" {
    const testCondition = [12]zkcfg.parserTypes.CodePoint{
        'h', 'e', 'a', 'd', '\n', 'k', ':', ' ', 'v', 'a', 'l', '\n',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0011.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0012.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0017.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0024.items.len);
    arena.deinit();
}

test "alarm 0012: a blank line before opening fence emits ALARM-0012 and no ALARM-0011" {
    const testCondition = [13]zkcfg.parserTypes.CodePoint{
        '\n', '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0011.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0012.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0012.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0012: multiple blank lines before opening fence emit one ALARM-0012 at opening line" {
    const testCondition = [15]zkcfg.parserTypes.CodePoint{
        '\n', '\r', '\n', '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0011.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0012.items.len);
    try testHelpers.expectPositionEqual(2, 0, frontmatter.alarms0012.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0012: whitespace-only first line before opening fence emits ALARM-0001 and ALARM-0012" {
    const testCondition = [15]zkcfg.parserTypes.CodePoint{
        ' ', '\t', '\n', '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0011.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0012.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0012.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0016: empty frontmatter with zero interior lines emits ALARM-0016 and no ALARM-0017" {
    const testCondition = [7]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0016.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0016.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0017.items.len);
    arena.deinit();
}

test "alarm 0016: empty frontmatter with CRLF emits ALARM-0016 at line one column zero" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\r', '\n', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0016.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0016.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0017.items.len);
    arena.deinit();
}

test "alarm 0016: indented closing fence immediately after opening records shifted ALARM-0016" {
    const testCondition = [9]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', ' ', ' ', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0016.items.len);
    try testHelpers.expectPositionEqual(1, 2, frontmatter.alarms0016.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0017.items.len);
    arena.deinit();
}

test "alarm 0017: frontmatter with one blank line emits ALARM-0017 and no ALARM-0016" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', '\n', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0017.items.len);
    try testHelpers.expectLocationEqual(2, 0, 2, 0, frontmatter.alarms0017.items[0].alarmLocation);
    arena.deinit();
}

test "alarm 0017: frontmatter with multiple blank lines emits one ALARM-0017 at closing fence" {
    const testCondition = [9]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', '\n', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0017.items.len);
    try testHelpers.expectLocationEqual(3, 0, 3, 0, frontmatter.alarms0017.items[0].alarmLocation);
    arena.deinit();
}

test "alarm 0017: frontmatter with whitespace-only interior line emits ALARM-0001 and ALARM-0017" {
    const testCondition = [10]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', ' ', '\t', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0017.items.len);
    try testHelpers.expectLocationEqual(2, 0, 2, 0, frontmatter.alarms0017.items[0].alarmLocation);
    arena.deinit();
}

test "alarm 0017: indented closing fence after blank line records shifted ALARM-0017 location" {
    const testCondition = [9]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', '\n', ' ', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0017.items.len);
    try testHelpers.expectLocationEqual(2, 1, 2, 1, frontmatter.alarms0017.items[0].alarmLocation);
    arena.deinit();
}

test "alarm 0024: bare opening indicator at end of buffer emits ALARM-0024 at buffer end" {
    const testCondition = [3]zkcfg.parserTypes.CodePoint{ '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0024.items.len);
    try testHelpers.expectPositionEqual(0, 3, frontmatter.alarms0024.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0024: opening indicator followed by newline emits ALARM-0024 on next line" {
    const testCondition = [4]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0024.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0024.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0024: unclosed frontmatter after key-value pair emits ALARM-0024 at end of buffer" {
    const withoutNewline = [8]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', 'k', ':', ' ', 'v' };
    const withNewline = [9]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const firstResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &withoutNewline);
    try std.testing.expectEqual(@as(usize, 1), firstResult.alarms0024.items.len);
    try testHelpers.expectPositionEqual(1, 4, firstResult.alarms0024.items[0].alarmPosition);
    const secondResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &withNewline);
    try std.testing.expectEqual(@as(usize, 1), secondResult.alarms0024.items.len);
    try testHelpers.expectPositionEqual(2, 0, secondResult.alarms0024.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0024: partial closing fence at end of buffer emits ALARM-0025 and ALARM-0024" {
    const testCondition = [11]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0025.items.len);
    try testHelpers.expectPositionEqual(2, 0, frontmatter.alarms0025.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0024.items.len);
    try testHelpers.expectPositionEqual(2, 2, frontmatter.alarms0024.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0024: empty buffer does not emit ALARM-0024" {
    const testCondition = [0]zkcfg.parserTypes.CodePoint{};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0024.items.len);
    arena.deinit();
}

test "alarm 0011: mixed blank and content lines before opening fence emit only ALARM-0011" {
    const blankThenContent = [21]zkcfg.parserTypes.CodePoint{
        '\n', 'p', 'r', 'e',  'f', 'a', 'c', 'e', '\n',
        '=',  '=', '=', '\n', 'k', ':', ' ', 'v', '\n',
        '=',  '=', '=',
    };
    const contentThenBlank = [21]zkcfg.parserTypes.CodePoint{
        'p', 'r', 'e', 'f',  'a', 'c', 'e', '\n', '\n',
        '=', '=', '=', '\n', 'k', ':', ' ', 'v',  '\n',
        '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const firstResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &blankThenContent);
    try std.testing.expectEqual(@as(usize, 1), firstResult.alarms0011.items.len);
    try testHelpers.expectPositionEqual(2, 0, firstResult.alarms0011.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), firstResult.alarms0012.items.len);
    const secondResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &contentThenBlank);
    try std.testing.expectEqual(@as(usize, 1), secondResult.alarms0011.items.len);
    try testHelpers.expectPositionEqual(2, 0, secondResult.alarms0011.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), secondResult.alarms0012.items.len);
    arena.deinit();
}

test "alarms 0011 and 0012: blank line followed by space line or indented opening fence" {
    const blankThenSpaceLine = [15]zkcfg.parserTypes.CodePoint{
        '\n', ' ', '\n', '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', '=', '=', '=',
    };
    const blankThenIndentedFence = [15]zkcfg.parserTypes.CodePoint{
        '\n', ' ', ' ', '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const spaceLineResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &blankThenSpaceLine);
    try std.testing.expectEqual(@as(usize, 1), spaceLineResult.leadingWhitespace.items.len);
    try testHelpers.expectPositionEqual(1, 0, spaceLineResult.leadingWhitespace.items[0].alarm0001.alarmPosition);
    const spaceLineOpening = testHelpers.findOpeningIndicator(spaceLineResult) orelse
        return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 0), spaceLineOpening.alarms0021.items.len);
    try std.testing.expectEqual(@as(usize, 0), spaceLineResult.alarms0011.items.len);
    try std.testing.expectEqual(@as(usize, 1), spaceLineResult.alarms0012.items.len);
    try testHelpers.expectPositionEqual(2, 0, spaceLineResult.alarms0012.items[0].alarmPosition);

    const indentedResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &blankThenIndentedFence);
    try std.testing.expectEqual(@as(usize, 2), indentedResult.leadingWhitespace.items.len);
    try testHelpers.expectPositionEqual(1, 0, indentedResult.leadingWhitespace.items[0].alarm0001.alarmPosition);
    try testHelpers.expectPositionEqual(1, 1, indentedResult.leadingWhitespace.items[1].alarm0001.alarmPosition);
    const indentedOpening = testHelpers.findOpeningIndicator(indentedResult) orelse
        return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 0), indentedOpening.alarms0021.items.len);
    try std.testing.expectEqual(@as(usize, 0), indentedResult.alarms0011.items.len);
    try std.testing.expectEqual(@as(usize, 1), indentedResult.alarms0012.items.len);
    try testHelpers.expectPositionEqual(1, 2, indentedResult.alarms0012.items[0].alarmPosition);
    arena.deinit();
}

test "alarms 0011 and 0012: content on line zero before opening fence emits only ALARM-0023" {
    const testCondition = [19]zkcfg.parserTypes.CodePoint{
        'p', 'r', 'e', 'f', 'a',  'c', 'e', '=', '=', '=', '\n',
        'k', ':', ' ', 'v', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0011.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0012.items.len);
    const opening = testHelpers.findOpeningIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 7), opening.alarms0023.items.len);
    try testHelpers.expectPositionEqual(0, 0, opening.alarms0023.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(0, 6, opening.alarms0023.items[6].alarmPosition);
    arena.deinit();
}

test "alarms 0011, 0012, 0024: partial opening fence on a later line is recorded as content without block alarms" {
    const afterBlank = [3]zkcfg.parserTypes.CodePoint{ '\n', '=', '\n' };
    const afterContent = [11]zkcfg.parserTypes.CodePoint{
        'p', 'r', 'e', 'f', 'a', 'c', 'e', '\n', '=', '=', '\n',
    };
    const expectedBlankContent = [1]zkcfg.parserTypes.CodePoint{'='};
    const expectedPrefaceContent = [9]zkcfg.parserTypes.CodePoint{
        'p', 'r', 'e', 'f', 'a', 'c', 'e', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const blankResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &afterBlank);
    const blankOpening = testHelpers.findOpeningIndicator(blankResult) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), blankOpening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), blankOpening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), blankOpening.openingIndicatorThird);
    try testHelpers.expectCodePointsEqual(&expectedBlankContent, blankOpening.openingIndicatorContent.items);
    try testHelpers.expectPositionEqual(1, 0, blankOpening.openingIndicatorContentPosition.items[0]);
    try std.testing.expectEqual(@as(usize, 0), blankResult.alarms0011.items.len);
    try std.testing.expectEqual(@as(usize, 0), blankResult.alarms0012.items.len);
    try std.testing.expectEqual(@as(usize, 0), blankResult.alarms0024.items.len);

    const contentResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &afterContent);
    const contentOpening = testHelpers.findOpeningIndicator(contentResult) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), contentOpening.openingIndicatorFirst);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), contentOpening.openingIndicatorSecond);
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), contentOpening.openingIndicatorThird);
    try testHelpers.expectCodePointsEqual(&expectedPrefaceContent, contentOpening.openingIndicatorContent.items);
    try testHelpers.expectPositionEqual(1, 0, contentOpening.openingIndicatorContentPosition.items[7]);
    try testHelpers.expectPositionEqual(1, 1, contentOpening.openingIndicatorContentPosition.items[8]);
    try std.testing.expectEqual(@as(usize, 0), contentResult.alarms0011.items.len);
    try std.testing.expectEqual(@as(usize, 0), contentResult.alarms0012.items.len);
    try std.testing.expectEqual(@as(usize, 0), contentResult.alarms0024.items.len);
    arena.deinit();
}

test "alarms 0016, 0017, 0024: unclosed frontmatter with blank or whitespace interior emits only ALARM-0024" {
    const blankInterior = [5]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', '\n' };
    const whitespaceInterior = [7]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', ' ', '\t', '\n' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const blankResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &blankInterior);
    try std.testing.expectEqual(@as(usize, 0), blankResult.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 0), blankResult.alarms0017.items.len);
    try std.testing.expectEqual(@as(usize, 1), blankResult.alarms0024.items.len);
    try testHelpers.expectPositionEqual(2, 0, blankResult.alarms0024.items[0].alarmPosition);

    const whitespaceResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &whitespaceInterior);
    try std.testing.expectEqual(@as(usize, 2), whitespaceResult.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 0), whitespaceResult.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 0), whitespaceResult.alarms0017.items.len);
    try std.testing.expectEqual(@as(usize, 1), whitespaceResult.alarms0024.items.len);
    try testHelpers.expectPositionEqual(2, 0, whitespaceResult.alarms0024.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0024: partial opening indicators at end of buffer are recorded as content without ALARM-0024" {
    const singleEquals = [1]zkcfg.parserTypes.CodePoint{'='};
    const doubleEquals = [2]zkcfg.parserTypes.CodePoint{ '=', '=' };
    const singleWithPair = [6]zkcfg.parserTypes.CodePoint{ '=', '\n', 'k', ':', ' ', 'v' };
    const expectedWithPairContent = [5]zkcfg.parserTypes.CodePoint{ '=', 'k', ':', ' ', 'v' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const firstResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &singleEquals);
    const firstOpening = testHelpers.findOpeningIndicator(firstResult) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), firstOpening.openingIndicatorFirst);
    try testHelpers.expectCodePointsEqual(&singleEquals, firstOpening.openingIndicatorContent.items);
    try std.testing.expectEqual(@as(usize, 0), firstResult.alarms0024.items.len);

    const secondResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &doubleEquals);
    const secondOpening = testHelpers.findOpeningIndicator(secondResult) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), secondOpening.openingIndicatorFirst);
    try testHelpers.expectCodePointsEqual(&doubleEquals, secondOpening.openingIndicatorContent.items);
    try std.testing.expectEqual(@as(usize, 0), secondResult.alarms0024.items.len);

    const thirdResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &singleWithPair);
    const thirdOpening = testHelpers.findOpeningIndicator(thirdResult) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(?zkcfg.parserTypes.CodePoint, null), thirdOpening.openingIndicatorFirst);
    try testHelpers.expectCodePointsEqual(&expectedWithPairContent, thirdOpening.openingIndicatorContent.items);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(thirdResult));
    try std.testing.expectEqual(@as(usize, 0), thirdResult.alarms0024.items.len);
    arena.deinit();
}

test "alarm 0024: unclosed frontmatter ending on whitespace-only line emits ALARM-0001 and ALARM-0024" {
    const testCondition = [11]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'k', ':', ' ', 'v', '\n', ' ', ' ',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.leadingWhitespace.items.len);
    try testHelpers.expectPositionEqual(2, 0, frontmatter.leadingWhitespace.items[0].alarm0001.alarmPosition);
    try testHelpers.expectPositionEqual(2, 1, frontmatter.leadingWhitespace.items[1].alarm0001.alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0024.items.len);
    try testHelpers.expectPositionEqual(2, 2, frontmatter.alarms0024.items[0].alarmPosition);
    arena.deinit();
}

test "alarms 0012, 0016, 0017: combined blank start with empty fence and CR/CRLF line endings" {
    const blankStartEmpty = [8]zkcfg.parserTypes.CodePoint{ '\n', '=', '=', '=', '\n', '=', '=', '=' };
    const crEmpty = [7]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\r', '=', '=', '=' };
    const crlfBlankInterior = [10]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\r', '\n', '\r', '\n', '=', '=', '=',
    };
    const crBlankInterior = [8]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\r', '\r', '=', '=', '=' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const combinedResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &blankStartEmpty);
    try std.testing.expectEqual(@as(usize, 1), combinedResult.alarms0012.items.len);
    try testHelpers.expectPositionEqual(1, 0, combinedResult.alarms0012.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), combinedResult.alarms0016.items.len);
    try testHelpers.expectPositionEqual(2, 0, combinedResult.alarms0016.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), combinedResult.alarms0017.items.len);

    const crEmptyResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &crEmpty);
    try std.testing.expectEqual(@as(usize, 1), crEmptyResult.alarms0016.items.len);
    try testHelpers.expectPositionEqual(1, 0, crEmptyResult.alarms0016.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), crEmptyResult.alarms0017.items.len);

    const crlfResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &crlfBlankInterior);
    try std.testing.expectEqual(@as(usize, 0), crlfResult.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 1), crlfResult.alarms0017.items.len);
    try testHelpers.expectLocationEqual(2, 0, 2, 0, crlfResult.alarms0017.items[0].alarmLocation);

    const crResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &crBlankInterior);
    try std.testing.expectEqual(@as(usize, 0), crResult.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 1), crResult.alarms0017.items.len);
    try testHelpers.expectLocationEqual(2, 0, 2, 0, crResult.alarms0017.items[0].alarmLocation);
    arena.deinit();
}

test "alarm 0017: key-value pair before fence without opening fence does not emit ALARM-0017" {
    const testCondition = [8]zkcfg.parserTypes.CodePoint{
        'k', ':', ' ', 'v', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 0), testHelpers.countKeyValuePairs(frontmatter));
    try std.testing.expect(testHelpers.findClosingIndicator(frontmatter) == null);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0011.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0011.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0017.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0024.items.len);
    try testHelpers.expectPositionEqual(1, 3, frontmatter.alarms0024.items[0].alarmPosition);
    arena.deinit();
}
