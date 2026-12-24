const std = @import("std");
const zkcfg = @import("zkcfg");
const testHelpers = @import("test-helpers.zig");

test "alarm 0025: frontmatter line without colon emits ALARM-0025 and no ALARM-0029" {
    const testCondition = [11]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'b', 'a', 'd', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0025.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0025.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0016.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0017.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0029.items.len);
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 0), pair.alarms0026.items.len);
    try std.testing.expectEqual(@as(usize, 0), pair.alarms0027.items.len);
    try std.testing.expectEqual(@as(usize, 0), pair.alarms0028.items.len);
    arena.deinit();
}

test "alarm 0025: multiple colon-less lines each emit ALARM-0025 at their beginning" {
    const testCondition = [15]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'f', 'o', 'o', '\n',
        'b', 'a', 'r', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.alarms0025.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0025.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(2, 0, frontmatter.alarms0025.items[1].alarmPosition);
    arena.deinit();
}

test "alarm 0025: indented colon-less line records shifted ALARM-0025 column" {
    const testCondition = [13]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', ' ', ' ', 'b', 'a', 'd', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0025.items.len);
    try testHelpers.expectPositionEqual(1, 2, frontmatter.alarms0025.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0029: key with colon and space but no value emits ALARM-0029" {
    const testCondition = [13]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'k', 'e', 'y', ':', ' ', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0029.items.len);
    try testHelpers.expectPositionEqual(1, 5, frontmatter.alarms0029.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0025.items.len);
    arena.deinit();
}

test "alarm 0029: key with colon and no space or value emits ALARM-0029" {
    const testCondition = [12]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'k', 'e', 'y', ':', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0029.items.len);
    try testHelpers.expectPositionEqual(1, 4, frontmatter.alarms0029.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0029: empty key and empty value emit both ALARM-0026 and ALARM-0029" {
    const testCondition = [10]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', ':', ' ', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    const pair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), pair.alarms0026.items.len);
    try testHelpers.expectPositionEqual(1, 0, pair.alarms0026.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0029.items.len);
    try testHelpers.expectPositionEqual(1, 2, frontmatter.alarms0029.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0029: multiple empty values each emit ALARM-0029 at their value position" {
    const testCondition = [15]zkcfg.parserTypes.CodePoint{
        '=', '=', '=',  '\n', 'a', ':', ' ',  '\n',
        'b', ':', '\n', '=',  '=', '=', '\n',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), testCondition[0..14]);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.alarms0029.items.len);
    try testHelpers.expectPositionEqual(1, 3, frontmatter.alarms0029.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(2, 2, frontmatter.alarms0029.items[1].alarmPosition);
    arena.deinit();
}

test "alarm 0029: space value, missing-space value, and tab after colon do not emit ALARM-0029" {
    const testCondition = [22]zkcfg.parserTypes.CodePoint{
        '=',  '=', '=', '\n',
        'a',  ':', ' ', ' ',
        '\n', 'b', ':', 'v',
        '\n', 'c', ':', '\t',
        '\n', '=', '=', '=',
        '\n', 'x',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), testCondition[0..20]);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0029.items.len);
    const missingSpacePair = testHelpers.getKeyValuePair(frontmatter, 1) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), missingSpacePair.alarms0027.items.len);
    const tabPair = testHelpers.getKeyValuePair(frontmatter, 2) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), tabPair.alarms0028.items.len);
    arena.deinit();
}

test "alarm 0030: indented duplicate key records shifted column in ALARM-0030" {
    const testCondition = [24]zkcfg.parserTypes.CodePoint{
        '=', '=', '=',  '\n',
        'k', 'e', 'y',  ':',
        ' ', '1', '\n', ' ',
        ' ', 'k', 'e',  'y',
        ':', ' ', '2',  '\n',
        '=', '=', '=',  '\n',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), testCondition[0..23]);
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0030.items.len);
    try testHelpers.expectPositionEqual(2, 2, frontmatter.alarms0030.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0030: non-adjacent duplicate keys and Unicode duplicate keys emit ALARM-0030" {
    const testCondition = [33]zkcfg.parserTypes.CodePoint{
        '=',  '=',    '=',  '\n',
        'a',  ':',    ' ',  '1',
        '\n', 0x03BB, ':',  ' ',
        '2',  '\n',   'a',  ':',
        ' ',  '3',    '\n', 0x03BB,
        ':',  ' ',    '4',  '\n',
        '=',  '=',    '=',  '\n',
        ' ',  ' ',    ' ',  ' ',
        ' ',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), testCondition[0..27]);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.alarms0030.items.len);
    try testHelpers.expectPositionEqual(3, 0, frontmatter.alarms0030.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(4, 0, frontmatter.alarms0030.items[1].alarmPosition);
    arena.deinit();
}

test "alarm 0030: colon-less lines matching a key name do not emit ALARM-0030" {
    const testCondition = [22]zkcfg.parserTypes.CodePoint{
        '=', '=', '=',  '\n',
        'k', 'e', 'y',  '\n',
        'k', 'e', 'y',  ':',
        ' ', '1', '\n', 'k',
        'e', 'y', '\n', '=',
        '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.alarms0025.items.len);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0030.items.len);
    arena.deinit();
}

test "frontmatter record: alarm init helpers store the given position" {
    const position = zkcfg.parserTypes.Position{ .lineNumber = 4, .columnNumber = 7 };
    const alarm0011 = zkcfg.frontmatterRecord.Record.Alarm0011.init(position);
    const alarm0012 = zkcfg.frontmatterRecord.Record.Alarm0012.init(position);
    const alarm0016 = zkcfg.frontmatterRecord.Record.Alarm0016.init(position);
    const alarm0017 = zkcfg.frontmatterRecord.Record.Alarm0017.init(position);
    const alarm0024 = zkcfg.frontmatterRecord.Record.Alarm0024.init(position);
    const alarm0025 = zkcfg.frontmatterRecord.Record.Alarm0025.init(position);
    const alarm0029 = zkcfg.frontmatterRecord.Record.Alarm0029.init(position);
    const alarm0030 = zkcfg.frontmatterRecord.Record.Alarm0030.init(position);
    try testHelpers.expectPositionEqual(4, 7, alarm0011.alarmPosition);
    try testHelpers.expectPositionEqual(4, 7, alarm0012.alarmPosition);
    try testHelpers.expectPositionEqual(4, 7, alarm0016.alarmPosition);
    try testHelpers.expectLocationEqual(4, 7, 4, 7, alarm0017.alarmLocation);
    try testHelpers.expectPositionEqual(4, 7, alarm0024.alarmPosition);
    try testHelpers.expectPositionEqual(4, 7, alarm0025.alarmPosition);
    try testHelpers.expectPositionEqual(4, 7, alarm0029.alarmPosition);
    try testHelpers.expectPositionEqual(4, 7, alarm0030.alarmPosition);
}

test "alarm 0025: colon-less line between valid pairs keeps surrounding pairs intact" {
    const testCondition = [21]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=', '\n',
        'a',  ':',  ' ', '1',
        '\n', 'b',  'a', 'd',
        '\n', 'b',  ':', ' ',
        '2',  '\n', '=', '=',
        '=',
    };
    const expectedFirstValue = [1]zkcfg.parserTypes.CodePoint{'1'};
    const expectedSecondValue = [1]zkcfg.parserTypes.CodePoint{'2'};
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 3), testHelpers.countKeyValuePairs(frontmatter));
    try std.testing.expectEqual(@as(usize, 1), frontmatter.alarms0025.items.len);
    try testHelpers.expectPositionEqual(2, 0, frontmatter.alarms0025.items[0].alarmPosition);
    const firstPair = testHelpers.getKeyValuePair(frontmatter, 0) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedFirstValue, firstPair.value.items);
    const badPair = testHelpers.getKeyValuePair(frontmatter, 1) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 0), badPair.alarms0026.items.len);
    try std.testing.expectEqual(@as(usize, 0), badPair.alarms0027.items.len);
    try std.testing.expectEqual(@as(usize, 0), badPair.alarms0028.items.len);
    const secondPair = testHelpers.getKeyValuePair(frontmatter, 2) orelse return error.TestUnexpectedResult;
    try testHelpers.expectCodePointsEqual(&expectedSecondValue, secondPair.value.items);
    arena.deinit();
}

test "alarm 0025: interior single or double equals lines emit ALARM-0025 instead of closing" {
    const testCondition = [12]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=', '\n',
        '=',  '\n', '=', '=',
        '\n', '=',  '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const frontmatter = try zkcfg.parser.zkSourceScan(arena.allocator(), &testCondition);
    try std.testing.expectEqual(@as(usize, 2), frontmatter.alarms0025.items.len);
    try testHelpers.expectPositionEqual(1, 0, frontmatter.alarms0025.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(2, 0, frontmatter.alarms0025.items[1].alarmPosition);
    try std.testing.expectEqual(@as(usize, 0), frontmatter.alarms0024.items.len);
    const closing = testHelpers.findClosingIndicator(frontmatter) orelse return error.TestUnexpectedResult;
    try testHelpers.expectPositionEqual(3, 0, closing.closingIndicatorFirstPosition);
    arena.deinit();
}

test "alarm 0029: empty value at end of unclosed block emits ALARM-0029 and ALARM-0024" {
    const withSpace = [9]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', 'k', 'e', 'y', ':', ' ' };
    const withoutSpace = [8]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', 'k', 'e', 'y', ':' };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const firstResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &withSpace);
    try std.testing.expectEqual(@as(usize, 1), firstResult.alarms0029.items.len);
    try testHelpers.expectPositionEqual(1, 5, firstResult.alarms0029.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), firstResult.alarms0024.items.len);
    try testHelpers.expectPositionEqual(1, 5, firstResult.alarms0024.items[0].alarmPosition);

    const secondResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &withoutSpace);
    try std.testing.expectEqual(@as(usize, 1), secondResult.alarms0029.items.len);
    try testHelpers.expectPositionEqual(1, 4, secondResult.alarms0029.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), secondResult.alarms0024.items.len);
    try testHelpers.expectPositionEqual(1, 4, secondResult.alarms0024.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0029: indented empty value, colon-only line, and CRLF/CR endings emit ALARM-0029" {
    const indentedEmpty = [15]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', ' ', ' ', 'k', 'e', 'y', ':', ' ', '\n', '=', '=', '=',
    };
    const colonOnly = [9]zkcfg.parserTypes.CodePoint{ '=', '=', '=', '\n', ':', '\n', '=', '=', '=' };
    const crlfAndCr = [16]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'k', 'e', 'y', ':', ' ', '\r', '\n', 'k', ':', '\r', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const indentedResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &indentedEmpty);
    try std.testing.expectEqual(@as(usize, 2), indentedResult.leadingWhitespace.items.len);
    try std.testing.expectEqual(@as(usize, 1), indentedResult.alarms0029.items.len);
    try testHelpers.expectPositionEqual(1, 7, indentedResult.alarms0029.items[0].alarmPosition);

    const colonOnlyResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &colonOnly);
    const colonPair = testHelpers.getKeyValuePair(colonOnlyResult, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), colonPair.alarms0026.items.len);
    try testHelpers.expectPositionEqual(1, 0, colonPair.alarms0026.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), colonOnlyResult.alarms0029.items.len);
    try testHelpers.expectPositionEqual(1, 1, colonOnlyResult.alarms0029.items[0].alarmPosition);

    const crlfCrResult = try zkcfg.parser.zkSourceScan(arena.allocator(), crlfAndCr[0..14]);
    try std.testing.expectEqual(@as(usize, 2), crlfCrResult.alarms0029.items.len);
    try testHelpers.expectPositionEqual(1, 5, crlfCrResult.alarms0029.items[0].alarmPosition);
    try testHelpers.expectPositionEqual(2, 2, crlfCrResult.alarms0029.items[1].alarmPosition);
    arena.deinit();
}

test "alarm 0030: duplicate keys combined with ALARM-0027, ALARM-0028, and ALARM-0029" {
    const withEmptyValue = [16]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'a', ':', ' ', '\n', 'a', ':', ' ', '1', '\n', '=', '=', '=',
    };
    const withMissingSpace = [16]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'a', ':', '1', '\n', 'a', ':', ' ', '2', '\n', '=', '=', '=',
    };
    const withTabAfterColon = [17]zkcfg.parserTypes.CodePoint{
        '=', '=', '=', '\n', 'a', ':', '\t', '1', '\n', 'a', ':', ' ', '2', '\n', '=', '=', '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const emptyValResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &withEmptyValue);
    try std.testing.expectEqual(@as(usize, 1), emptyValResult.alarms0029.items.len);
    try testHelpers.expectPositionEqual(1, 3, emptyValResult.alarms0029.items[0].alarmPosition);
    try std.testing.expectEqual(@as(usize, 1), emptyValResult.alarms0030.items.len);
    try testHelpers.expectPositionEqual(2, 0, emptyValResult.alarms0030.items[0].alarmPosition);

    const missingSpaceResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &withMissingSpace);
    const firstMissingPair = testHelpers.getKeyValuePair(missingSpaceResult, 0) orelse
        return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), firstMissingPair.alarms0027.items.len);
    try std.testing.expectEqual(@as(usize, 1), missingSpaceResult.alarms0030.items.len);
    try testHelpers.expectPositionEqual(2, 0, missingSpaceResult.alarms0030.items[0].alarmPosition);

    const tabResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &withTabAfterColon);
    const firstTabPair = testHelpers.getKeyValuePair(tabResult, 0) orelse return error.TestUnexpectedResult;
    try std.testing.expectEqual(@as(usize, 1), firstTabPair.alarms0028.items.len);
    try std.testing.expectEqual(@as(usize, 1), tabResult.alarms0030.items.len);
    try testHelpers.expectPositionEqual(2, 0, tabResult.alarms0030.items[0].alarmPosition);
    arena.deinit();
}

test "alarm 0030: internal whitespace keys and single-character differences" {
    const duplicateInternalSpace = [21]zkcfg.parserTypes.CodePoint{
        '=', '=',  '=',  '\n',
        'a', ' ',  'b',  ':',
        ' ', '1',  '\n', 'a',
        ' ', 'b',  ':',  ' ',
        '2', '\n', '=',  '=',
        '=',
    };
    const distinctWhitespace = [33]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=',  '\n',
        'a',  ' ',  'b',  ':',
        ' ',  '1',  '\n', 'a',
        '\t', 'b',  ':',  ' ',
        '2',  '\n', 'a',  ' ',
        ':',  ' ',  '1',  '\n',
        'a',  ':',  ' ',  '2',
        '\n', '=',  '=',  '=',
        '\n',
    };
    const singleCharDiffs = [35]zkcfg.parserTypes.CodePoint{
        '=',  '=',  '=',  '\n',
        'a',  'b',  'c',  ':',
        ' ',  '1',  '\n', 'x',
        'b',  'c',  ':',  ' ',
        '2',  '\n', 'a',  'x',
        'c',  ':',  ' ',  '3',
        '\n', 'a',  'b',  'x',
        ':',  ' ',  '4',  '\n',
        '=',  '=',  '=',
    };
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const dupResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &duplicateInternalSpace);
    try std.testing.expectEqual(@as(usize, 1), dupResult.alarms0030.items.len);
    try testHelpers.expectPositionEqual(2, 0, dupResult.alarms0030.items[0].alarmPosition);

    const distinctResult = try zkcfg.parser.zkSourceScan(arena.allocator(), distinctWhitespace[0..32]);
    try std.testing.expectEqual(@as(usize, 0), distinctResult.alarms0030.items.len);

    const diffResult = try zkcfg.parser.zkSourceScan(arena.allocator(), &singleCharDiffs);
    try std.testing.expectEqual(@as(usize, 0), diffResult.alarms0030.items.len);
    arena.deinit();
}
