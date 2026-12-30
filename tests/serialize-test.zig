//! Tests for serializing reconciled zkcfg records back into codepoint buffers.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");
const rh = @import("reconcile-helpers.zig");

fn expectRoundTrip(
    allocator: std.mem.Allocator,
    raw: []const u8,
) !zkcfg.serializeTypes.SerializedZkcfgRecord {
    const run = try rh.decodeParseAndReconcile(allocator, raw);
    const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, run.reconciled);

    try std.testing.expectEqualSlices(
        zkcfg.parserTypes.CodePoint,
        run.expected,
        serialized.documentBuffer,
    );
    try std.testing.expectEqualSlices(
        zkcfg.parserTypes.CodePoint,
        serialized.codePoints.items,
        serialized.documentBuffer,
    );
    if (run.reconciled.byteOrderMark) |expectedBom| {
        try std.testing.expectEqualSlices(u8, expectedBom, serialized.byteOrderMark.?);
    } else {
        try std.testing.expect(serialized.byteOrderMark == null);
    }

    return serialized;
}

test "serialize: valid frontmatter preserves codepoints and UTF-8 BOM" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const serialized = try expectRoundTrip(
        arena.allocator(),
        "\xEF\xBB\xBF===\ntitle: zkcfg\ncount: 42\n===\n",
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        serialized.byteOrderMark.?,
    );
}

test "serialize: empty document produces empty codepoint buffer and null BOM" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const serialized = try expectRoundTrip(arena.allocator(), "");
    try std.testing.expectEqual(@as(usize, 0), serialized.documentBuffer.len);
    try std.testing.expectEqual(@as(usize, 0), serialized.codePoints.items.len);
    try std.testing.expect(serialized.byteOrderMark == null);
}

test "serialize: all nine slot kinds round-trip in exact document order" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    _ = try expectRoundTrip(
        arena.allocator(),
        " hi\n\n ===\n\tk: v\r===\r\n\n\tpost\r",
    );
}

test "serialize: standalone CR, LF, and CRLF line endings round-trip across all sections" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    _ = try expectRoundTrip(
        arena.allocator(),
        "\n\r\r\n===\rk: v\n===\r\n\n\r\r\n",
    );
}

test "serialize: leading spaces and tabs round-trip across all sections" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    _ = try expectRoundTrip(
        arena.allocator(),
        " \t\n \tpre\n\t ===\n \t\n \tk: v\n\t ===\n \t\n \tpost",
    );
}

test "serialize: interrupted and partial opening and closing indicators round-trip" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        "=",
        "==",
        "===",
        "=a",
        "==b",
        "=a=b",
        "=a=b=c",
        "=== \ttrailing\n",
        "= =\tx\n===\nk: v\n= =\ty\n===\n",
        "=\n==\n=a=b\n=a=b=c\n=d\n==\n=e=f\n=g=h=i\n=j\n",
    };

    for (cases) |raw| {
        _ = try expectRoundTrip(arena.allocator(), raw);
    }
}

test "serialize: malformed and duplicate key-value pairs round-trip losslessly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    _ = try expectRoundTrip(
        arena.allocator(),
        "===\nplain\nk:v\nk:\n: val\nempty: \na:b: c: d\na: 1\na: 2\n===\n",
    );
}

test "serialize: preceding-only, unclosed, empty-fence, and multi-fence documents round-trip" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        "ab\n\nc",
        "===\nk: v",
        "===\n===\n",
        "===\n\n===\n",
        "===\na: 1\n===\n===\nb: 2\n===\n",
        "hi\r\n\r\n===\r\n\r\n===\r\n\r\npost",
    };

    for (cases) |raw| {
        _ = try expectRoundTrip(arena.allocator(), raw);
    }
}

test "serialize: UTF-8, UTF-16, and UTF-32 inputs preserve BOM, Unicode, and replacement characters" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const utf8Bad = try expectRoundTrip(
        arena.allocator(),
        "===\nk: \xC3\xA9\xEF\xBF\xBD\xFF\n===\n",
    );
    try std.testing.expect(utf8Bad.byteOrderMark == null);
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
        .{ .codePoint = 0xFFFD },
        .{ .utf8 = 0xFF },
    }, utf8Bad.faultReplacementOrigins);

    const utf16LeBad = try expectRoundTrip(
        arena.allocator(),
        "\xFF\xFE" ++
            "=\x00=\x00=\x00\n\x00" ++
            "k\x00:\x00 \x00\x00\xD8\n\x00" ++
            "=\x00=\x00=\x00\n\x00\x99",
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        utf16LeBad.byteOrderMark.?,
    );
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
        .{ .utf16 = 0xD800 },
        .{ .utf16TrailingBytes = &[_]u8{0x99} },
    }, utf16LeBad.faultReplacementOrigins);

    const utf16Be = try expectRoundTrip(
        arena.allocator(),
        "\xFE\xFF" ++
            "\x00=\x00=\x00=\x00\n" ++
            "\x00k\x00:\x00 \xD8\x3D\xDE\x00\x00\n" ++
            "\x00=\x00=\x00=\x00\n",
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        utf16Be.byteOrderMark.?,
    );

    const utf32Le = try expectRoundTrip(
        arena.allocator(),
        "\xFF\xFE\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
            "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00\x00\xF6\x01\x00\n\x00\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00",
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        utf32Le.byteOrderMark.?,
    );

    const utf32BeBad = try expectRoundTrip(
        arena.allocator(),
        "\x00\x00\xFE\xFF" ++
            "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n" ++
            "\x00\x00\x00k\x00\x00\x00:\x00\x00\x00 \x00\x11\x00\x00\x00\x00\x00\n" ++
            "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\xAA\xBB",
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
        utf32BeBad.byteOrderMark.?,
    );
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{
        .{ .utf32 = 0x00110000 },
        .{ .utf32TrailingBytes = &[_]u8{ 0xAA, 0xBB } },
    }, utf32BeBad.faultReplacementOrigins);
}

test "serialize: complex mixed interrupted inputs round-trip losslessly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        " === \tx\r\n\tplain\r\n: val\r\nempty: \r\n === \ty\r\n",
        "===\n=key: value\n===\n",
        "\t \r\r\n\n =a=b=c \t\r \tk: v\r\n\t =x=y=z\n\r \tpost\r",
    };

    for (cases) |raw| {
        _ = try expectRoundTrip(arena.allocator(), raw);
    }
}

test "serialize: BOM-only documents yield empty codepoints and preserve BOM" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const boms = [_][]const u8{
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
    };

    for (boms) |bom| {
        const serialized = try expectRoundTrip(arena.allocator(), bom);
        try std.testing.expectEqual(@as(usize, 0), serialized.documentBuffer.len);
        try std.testing.expectEqual(@as(usize, 0), serialized.codePoints.items.len);
        try std.testing.expectEqualSlices(u8, bom, serialized.byteOrderMark.?);
    }
}

test "serialize: Unicode and trailing whitespace round-trip across all sections" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const raw =
        "\xC3\xA9\xF0\x9F\x98\x80\n" ++
        "===\xC3\xA9\n" ++
        "\xE2\x82\xACkey: val\xF0\x9F\x98\x80 \t\n" ++
        "a=b: c=d: e  \n" ++
        "===\xF0\x9F\x98\x80\n" ++
        "post\xE2\x82\xAC\n";
    _ = try expectRoundTrip(arena.allocator(), raw);
}

test "serialize: large document reallocates codepoint buffer losslessly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var raw: std.ArrayList(u8) = .empty;
    try raw.appendSlice(allocator, "===\n");
    var index: usize = 0;
    while (index < 200) : (index += 1) {
        var lineBuf: [32]u8 = undefined;
        const line = try std.fmt.bufPrint(&lineBuf, "key{d}: value-{d}\n", .{ index, index });
        try raw.appendSlice(allocator, line);
    }
    try raw.appendSlice(allocator, "===\n");

    const serialized = try expectRoundTrip(allocator, raw.items);
    try std.testing.expectEqual(raw.items.len, serialized.documentBuffer.len);
}

test "serialize unit: SerializedZkcfgRecord.init sets empty buffer and BOM" {
    const emptyNull = zkcfg.serializeTypes.SerializedZkcfgRecord.init(null);
    try std.testing.expectEqual(@as(usize, 0), emptyNull.documentBuffer.len);
    try std.testing.expectEqual(@as(usize, 0), emptyNull.codePoints.items.len);
    try std.testing.expect(emptyNull.byteOrderMark == null);
    try h.expectFaultReplacementOrigins(&[_]h.ExpectedFaultOrigin{}, emptyNull.faultReplacementOrigins);

    const emptyUtf8 = zkcfg.serializeTypes.SerializedZkcfgRecord.init(
        zkcfg.decodeTypes.ByteOrderMark.utf8,
    );
    try std.testing.expectEqual(@as(usize, 0), emptyUtf8.documentBuffer.len);
    try std.testing.expectEqual(@as(usize, 0), emptyUtf8.codePoints.items.len);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        emptyUtf8.byteOrderMark.?,
    );
}

test "serialize unit: synthetic empty slot, null fields, and combined fields" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const pos = zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 };
    const fm = zkcfg.frontmatter.Record.init(pos);
    var rec = zkcfg.reconciled.ZkcfgRecord.init(rh.emptyParseResult(fm));

    // Empty slot and populated slots whose optional inner fields are all null.
    try rec.slots.append(allocator, zkcfg.reconciled.Slot.init(pos));
    try rec.slots.append(allocator, .{
        .position = pos,
        .leadingWhitespace = .{ .alarms0001 = .empty },
        .faultReplacementOrigins = .empty,
    });
    try rec.slots.append(allocator, .{
        .position = pos,
        .precedingContent = .{ .alarms0011 = .empty },
        .faultReplacementOrigins = .empty,
    });
    try rec.slots.append(allocator, .{
        .position = pos,
        .precedingLineEnding = .{ .alarms0012 = .empty },
        .faultReplacementOrigins = .empty,
    });
    try rec.slots.append(allocator, .{
        .position = pos,
        .lineEnding = .{},
        .faultReplacementOrigins = .empty,
    });
    try rec.slots.append(allocator, .{
        .position = pos,
        .postContent = .{ .alarms0020 = .empty },
        .faultReplacementOrigins = .empty,
    });
    try rec.slots.append(allocator, .{
        .position = pos,
        .postLineEnding = .{ .alarms0020 = .empty },
        .faultReplacementOrigins = .empty,
    });

    // Leading whitespace with both space and tab set emits space then tab.
    try rec.slots.append(allocator, .{
        .position = pos,
        .leadingWhitespace = .{
            .spacePosition = pos,
            .space = ' ',
            .tabPosition = pos,
            .tab = '\t',
            .alarms0001 = .empty,
        },
        .faultReplacementOrigins = .empty,
    });

    // Key-value pairs with colon-only, space-only, and completely empty fields.
    const chain = zkcfg.parserTypes.SlotChain.column0Slots.column0Chain(0);
    var colonOnly = zkcfg.reconciled.KeyValuePair.init(chain);
    colonOnly.colon = ':';
    try rec.slots.append(allocator, .{ .position = pos, .keyValuePair = colonOnly, .faultReplacementOrigins = .empty });

    var spaceOnly = zkcfg.reconciled.KeyValuePair.init(chain);
    spaceOnly.space = ' ';
    try rec.slots.append(allocator, .{ .position = pos, .keyValuePair = spaceOnly, .faultReplacementOrigins = .empty });

    try rec.slots.append(allocator, .{
        .position = pos,
        .keyValuePair = zkcfg.reconciled.KeyValuePair.init(chain),
        .faultReplacementOrigins = .empty,
    });

    const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, rec);
    try h.expectCodePoints(" \t: ", serialized.documentBuffer);
}

test "serialize unit: synthetic partial indicators with null first position" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const pos = zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 };
    const fm = zkcfg.frontmatter.Record.init(pos);
    var rec = zkcfg.reconciled.ZkcfgRecord.init(rh.emptyParseResult(fm));
    const chain = zkcfg.parserTypes.SlotChain.column0Slots.column0Chain(0);

    var openSecond = zkcfg.reconciled.OpeningIndicator.init(chain);
    openSecond.openingIndicatorSecond = '=';
    try openSecond.unexpectedContentAfterFirst.append(allocator, .{ .unexpectedContent = 'a' });
    try openSecond.unexpectedContentAfterSecond.append(allocator, .{ .unexpectedContent = 'b' });

    var openThird = zkcfg.reconciled.OpeningIndicator.init(chain);
    openThird.openingIndicatorThird = '=';
    try openThird.unexpectedContentAfterSecond.append(allocator, .{ .unexpectedContent = 'c' });
    try openThird.unexpectedContentAfterThird.append(allocator, .{ .unexpectedContent = 'd' });

    var openOnlyUnexpected = zkcfg.reconciled.OpeningIndicator.init(chain);
    try openOnlyUnexpected.unexpectedContentAfterFirst.append(
        allocator,
        .{ .unexpectedContent = 'u' },
    );

    var closeSecond = zkcfg.reconciled.ClosingIndicator.init(chain);
    closeSecond.closingIndicatorSecond = '=';
    try closeSecond.unexpectedContentAfterFirst.append(allocator, .{ .unexpectedContent = 'e' });
    try closeSecond.unexpectedContentAfterSecond.append(allocator, .{ .unexpectedContent = 'f' });

    var closeThird = zkcfg.reconciled.ClosingIndicator.init(chain);
    closeThird.closingIndicatorThird = '=';
    try closeThird.unexpectedContentAfterSecond.append(allocator, .{ .unexpectedContent = 'g' });
    try closeThird.unexpectedContentAfterThird.append(allocator, .{ .unexpectedContent = 'h' });

    var closeOnlyUnexpected = zkcfg.reconciled.ClosingIndicator.init(chain);
    try closeOnlyUnexpected.unexpectedContentAfterFirst.append(
        allocator,
        .{ .unexpectedContent = 'w' },
    );

    for ([_]zkcfg.reconciled.OpeningIndicator{ openSecond, openThird, openOnlyUnexpected }) |ind| {
        var slot = zkcfg.reconciled.Slot.init(pos);
        slot.openingIndicator = ind;
        try rec.slots.append(allocator, slot);
    }
    for ([_]zkcfg.reconciled.ClosingIndicator{ closeSecond, closeThird, closeOnlyUnexpected }) |ind| {
        var slot = zkcfg.reconciled.Slot.init(pos);
        slot.closingIndicator = ind;
        try rec.slots.append(allocator, slot);
    }

    const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, rec);
    try h.expectCodePoints("a=bc=due=fg=hw", serialized.documentBuffer);
}

test "serialize unit: edited reconciled record serializes updated value and BOM" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var run = try rh.decodeParseAndReconcile(allocator, "\xEF\xBB\xBF===\ntitle: old\n===\n");
    var pair = run.reconciled.slots.items[2].keyValuePair.?;
    pair.value = .empty;
    for (try h.toCodePoints(allocator, "new-value")) |cp| {
        try pair.value.append(allocator, cp);
    }
    run.reconciled.slots.items[2].keyValuePair = pair;

    const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, run.reconciled);
    try h.expectCodePoints("===\ntitle: new-value\n===\n", serialized.documentBuffer);
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        serialized.byteOrderMark.?,
    );
}

test "serialize unit: multi-field slot follows branch priority and emits first match" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const pos = zkcfg.parserTypes.Position{ .lineNumber = 0, .columnNumber = 0 };
    const fm = zkcfg.frontmatter.Record.init(pos);
    var rec = zkcfg.reconciled.ZkcfgRecord.init(rh.emptyParseResult(fm));

    try rec.slots.append(allocator, .{
        .position = pos,
        .leadingWhitespace = zkcfg.leadingWhitespaceRecord.Record.initSpace(pos, ' '),
        .lineEnding = .{ .lineFeedPosition = pos, .lineFeed = '\n' },
        .faultReplacementOrigins = .empty,
    });

    const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, rec);
    try h.expectCodePoints(" ", serialized.documentBuffer);
}

test "serialize unit: propagates OutOfMemory on codepoint buffer growth" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const run = try rh.decodeParseAndReconcile(arena.allocator(), "===\nk: v\n===\n");
    var failing = std.testing.FailingAllocator.init(arena.allocator(), .{ .fail_index = 0 });

    try std.testing.expectError(
        error.OutOfMemory,
        zkcfg.serialize.serializeZkcfgRecord(failing.allocator(), run.reconciled),
    );
}
