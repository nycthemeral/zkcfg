//! Tests for the three-stage encoding pipeline and full byte-for-byte round-trips.
const std = @import("std");
const zkcfg = @import("zkcfg");
const h = @import("test-helpers.zig");
const rh = @import("reconcile-helpers.zig");

fn expectByteRoundTrip(
    allocator: std.mem.Allocator,
    raw: []const u8,
) !zkcfg.encodeTypes.RebuiltSource {
    const run = try rh.decodeParseAndReconcile(allocator, raw);
    const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, run.reconciled);
    const rebuilt = try zkcfg.encode.encodeSource(allocator, serialized);

    try std.testing.expectEqualSlices(u8, raw, rebuilt.sourceBytes);
    try std.testing.expectEqualSlices(u8, rebuilt.bytes.items, rebuilt.sourceBytes);
    if (serialized.byteOrderMark) |expectedBom| {
        try std.testing.expectEqualSlices(u8, expectedBom, rebuilt.byteOrderMark.?);
    } else {
        try std.testing.expect(rebuilt.byteOrderMark == null);
    }

    return rebuilt;
}

fn buildUtf16(
    allocator: std.mem.Allocator,
    endian: std.builtin.Endian,
    words: []const u16,
    trailing: []const u8,
) ![]u8 {
    var bytes: std.ArrayList(u8) = .empty;
    const bom = if (endian == .little)
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian
    else
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian;
    try bytes.appendSlice(allocator, bom);

    for (words) |word| {
        var encoded: [2]u8 = undefined;
        std.mem.writeInt(u16, &encoded, word, endian);
        try bytes.appendSlice(allocator, &encoded);
    }
    try bytes.appendSlice(allocator, trailing);
    return bytes.items;
}

fn buildUtf32(
    allocator: std.mem.Allocator,
    endian: std.builtin.Endian,
    dwords: []const u32,
    trailing: []const u8,
) ![]u8 {
    var bytes: std.ArrayList(u8) = .empty;
    const bom = if (endian == .little)
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian
    else
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian;
    try bytes.appendSlice(allocator, bom);

    for (dwords) |dword| {
        var encoded: [4]u8 = undefined;
        std.mem.writeInt(u32, &encoded, dword, endian);
        try bytes.appendSlice(allocator, &encoded);
    }
    try bytes.appendSlice(allocator, trailing);
    return bytes.items;
}

test "encode: empty document and BOM-only documents round-trip byte-for-byte" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const empty = try expectByteRoundTrip(arena.allocator(), "");
    try std.testing.expectEqual(@as(usize, 0), empty.sourceBytes.len);
    try std.testing.expect(empty.byteOrderMark == null);

    const boms = [_][]const u8{
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
    };

    for (boms) |bom| {
        const rebuilt = try expectByteRoundTrip(arena.allocator(), bom);
        try std.testing.expectEqualSlices(u8, bom, rebuilt.sourceBytes);
        try std.testing.expectEqualSlices(u8, bom, rebuilt.byteOrderMark.?);
    }
}

test "encode: UTF-8 valid, malformed, mixed line endings, and scalar boundaries round-trip" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        "===\ntitle: zkcfg\ncount: 42\n===\n",
        "\xEF\xBB\xBF===\ntitle: zkcfg\ncount: 42\n===\n",
        " hi\n\n ===\n\tk: v\r===\r\n\n\tpost\r",
        "===\nplain\nk:v\nk:\n: val\nempty: \na: 1\na: 2\n===\n",
        "=== \tx\n=a=b=c\n\xC3\xA9: \xE2\x82\xAC\xF0\x9F\x98\x80\n===\n",
        "\xEF\xBB\xBF\xEF\xBB\xBF===\nk: A\xEF\xBB\xBFB\n===\n",
        "===\nk: " ++
            "\x00\x7F\xC2\x80\xDF\xBF\xE0\xA0\x80\xED\x9F\xBF" ++
            "\xEE\x80\x80\xEF\xBF\xBF\xF0\x90\x80\x80\xF4\x8F\xBF\xBF\n===\n",
    };

    for (cases) |raw| {
        _ = try expectByteRoundTrip(arena.allocator(), raw);
    }
}

test "encode: UTF-8 restores invalid bytes interleaved with literal U+FFFD" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const cases = [_][]const u8{
        "===\nk: \xEF\xBF\xBD\xFF\n===\n",
        "\xEF\xBB\xBF===\nk: \xFF\xEF\xBF\xBD\x80\xC0\xAF\xED\xA0\x80\xF4\x90\x80\x80\n===\n",
        "\xEF\xBB\xBFA\xC3B\xE2\x82C\xF0\x9F\x98\xC3\xA9\xF0\x9F",
        "\xFF",
        "\xEF\xBB",
    };

    for (cases) |raw| {
        _ = try expectByteRoundTrip(arena.allocator(), raw);
    }
}

test "encode: UTF-16LE and UTF-16BE round-trip BMP, surrogates, faults, and trailing bytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const words = [_]u16{
        '=',    '=',    '=',    '\n',
        'k',    ':',    ' ',    0x0000,
        0xD7FF, 0xE000, 0xFFFF, 0xFFFD,
        0xD800, 0xD83D, 0xDE00, 0xD800,
        0xDC00, 0xDBFF, 0xDFFF, 0xDC00,
        0xD801, 0xFFFD, '\n',   '=',
        '=',    '=',    '\n',
    };

    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        const clean = try buildUtf16(arena.allocator(), endian, &words, &[_]u8{});
        _ = try expectByteRoundTrip(arena.allocator(), clean);

        const withTrailing = try buildUtf16(arena.allocator(), endian, &words, &[_]u8{0x99});
        _ = try expectByteRoundTrip(arena.allocator(), withTrailing);

        const eofLoneHigh = try buildUtf16(arena.allocator(), endian, &[_]u16{ 'a', 0xD800 }, &[_]u8{});
        _ = try expectByteRoundTrip(arena.allocator(), eofLoneHigh);

        const eofLoneHighTrailing = try buildUtf16(
            arena.allocator(),
            endian,
            &[_]u16{ 'a', 0xD800 },
            &[_]u8{0x77},
        );
        _ = try expectByteRoundTrip(arena.allocator(), eofLoneHighTrailing);

        const trailingOnly = try buildUtf16(arena.allocator(), endian, &[_]u16{}, &[_]u8{0xAB});
        _ = try expectByteRoundTrip(arena.allocator(), trailingOnly);
    }
}

test "encode: UTF-32LE and UTF-32BE round-trip scalars, faults with overflow, and trailing bytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();

    const dwords = [_]u32{
        '=',        '=',        '=',        '\n',
        'k',        ':',        ' ',        0x00000000,
        0x0000D7FF, 0x0000E000, 0x0000FFFF, 0x0000FFFD,
        0x00010000, 0x0001F600, 0x0010FFFF, 0x0000D800,
        0x0000DFFF, 0x00110000, 0x00200000, 0x80000000,
        0xFFFFFFFF, 0x0000FFFD, '\n',       '=',
        '=',        '=',        '\n',
    };

    const trailingCases = [_][]const u8{
        &[_]u8{},
        &[_]u8{0xAA},
        &[_]u8{ 0xAA, 0xBB },
        &[_]u8{ 0xAA, 0xBB, 0xCC },
    };

    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        for (trailingCases) |trailing| {
            const raw = try buildUtf32(arena.allocator(), endian, &dwords, trailing);
            _ = try expectByteRoundTrip(arena.allocator(), raw);
        }

        for (trailingCases[1..]) |trailing| {
            const trailingOnly = try buildUtf32(
                arena.allocator(),
                endian,
                &[_]u32{},
                trailing,
            );
            _ = try expectByteRoundTrip(arena.allocator(), trailingOnly);
        }
    }
}

test "encode: edited record transcodes across UTF-8, UTF-16, and UTF-32" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var run = try rh.decodeParseAndReconcile(allocator, "===\ntitle: old\n===\n");
    var pair = run.reconciled.slots.items[2].keyValuePair.?;
    pair.value = .empty;
    for (try h.toCodePoints(allocator, "new-\xF0\x9F\x98\x80")) |cp| {
        try pair.value.append(allocator, cp);
    }
    run.reconciled.slots.items[2].keyValuePair = pair;

    const expectedUtf8 = "===\ntitle: new-\xF0\x9F\x98\x80\n===\n";
    const expectedUtf16Words = [_]u16{
        '=',    '=',  '=', '\n',
        't',    'i',  't', 'l',
        'e',    ':',  ' ', 'n',
        'e',    'w',  '-', 0xD83D,
        0xDE00, '\n', '=', '=',
        '=',    '\n',
    };
    const expectedUtf32Dwords = [_]u32{
        '=',  '=', '=', '\n',
        't',  'i', 't', 'l',
        'e',  ':', ' ', 'n',
        'e',  'w', '-', 0x0001F600,
        '\n', '=', '=', '=',
        '\n',
    };

    const TargetCase = struct {
        bom: ?[]const u8,
        expectedBytes: []const u8,
    };
    const targetCases = [_]TargetCase{
        .{ .bom = null, .expectedBytes = expectedUtf8 },
        .{ .bom = zkcfg.decodeTypes.ByteOrderMark.utf8, .expectedBytes = "\xEF\xBB\xBF" ++ expectedUtf8 },
        .{
            .bom = zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
            .expectedBytes = try buildUtf16(allocator, .little, &expectedUtf16Words, &[_]u8{}),
        },
        .{
            .bom = zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
            .expectedBytes = try buildUtf16(allocator, .big, &expectedUtf16Words, &[_]u8{}),
        },
        .{
            .bom = zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
            .expectedBytes = try buildUtf32(allocator, .little, &expectedUtf32Dwords, &[_]u8{}),
        },
        .{
            .bom = zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
            .expectedBytes = try buildUtf32(allocator, .big, &expectedUtf32Dwords, &[_]u8{}),
        },
    };

    for (targetCases) |targetCase| {
        run.reconciled.byteOrderMark = targetCase.bom;
        const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, run.reconciled);
        const rebuilt = try zkcfg.encode.encodeSource(allocator, serialized);
        try std.testing.expectEqualSlices(u8, targetCase.expectedBytes, rebuilt.sourceBytes);

        const owned = try allocator.dupe(u8, rebuilt.sourceBytes);
        const decoded = try zkcfg.decode.decodeSource(allocator, owned);

        try h.expectCodePoints(expectedUtf8, decoded.documentBuffer);
        if (targetCase.bom) |expectedBom| {
            try std.testing.expectEqualSlices(u8, expectedBom, decoded.byteOrderMark.?);
        } else {
            try std.testing.expect(decoded.byteOrderMark == null);
        }
    }
}

test "encode: cross-encoding fault origins, inserted U+FFFD, invalid scalars, and unknown BOM fall back cleanly" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    // Transcode a UTF-16LE document with a lone surrogate and trailing byte to UTF-8.
    const utf16Faulty = try buildUtf16(
        allocator,
        .little,
        &[_]u16{ 'a', 0xD800, 'b' },
        &[_]u8{0x99},
    );
    const run = try rh.decodeParseAndReconcile(allocator, utf16Faulty);
    var serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, run.reconciled);
    serialized.byteOrderMark = null;
    const transcoded = try zkcfg.encode.encodeSource(allocator, serialized);
    try std.testing.expectEqualSlices(u8, "a\xEF\xBF\xBDb\xEF\xBF\xBD", transcoded.sourceBytes);

    // Synthetic record with caller-inserted U+FFFD (empty origins) and an invalid surrogate u21.
    var synthetic = zkcfg.serializeTypes.SerializedZkcfgRecord.init(
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
    );
    try synthetic.codePoints.append(allocator, 0xFFFD);
    try synthetic.codePoints.append(allocator, 0xD800);
    synthetic.documentBuffer = synthetic.codePoints.items;
    const rebuiltUtf32 = try zkcfg.encode.encodeSource(allocator, synthetic);
    const expectedUtf32 = try buildUtf32(
        allocator,
        .big,
        &[_]u32{ 0x0000FFFD, 0x0000FFFD },
        &[_]u8{},
    );
    try std.testing.expectEqualSlices(u8, expectedUtf32, rebuiltUtf32.sourceBytes);

    // Unknown BOM slice falls back to BOM-less UTF-8.
    var unknownBom = zkcfg.serializeTypes.SerializedZkcfgRecord.init("\x01\x02");
    try unknownBom.codePoints.append(allocator, 'o');
    try unknownBom.codePoints.append(allocator, 'k');
    unknownBom.documentBuffer = unknownBom.codePoints.items;
    const rebuiltUnknown = try zkcfg.encode.encodeSource(allocator, unknownBom);
    try std.testing.expect(rebuiltUnknown.byteOrderMark == null);
    try std.testing.expectEqualSlices(u8, "ok", rebuiltUnknown.sourceBytes);

    // Caller-inserted U+FFFD with empty origins in UTF-16LE emits U+FFFD code unit.
    var syntheticUtf16 = zkcfg.serializeTypes.SerializedZkcfgRecord.init(
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
    );
    try syntheticUtf16.codePoints.append(allocator, 0xFFFD);
    syntheticUtf16.documentBuffer = syntheticUtf16.codePoints.items;
    const rebuiltUtf16 = try zkcfg.encode.encodeSource(allocator, syntheticUtf16);
    const expectedUtf16 = try buildUtf16(allocator, .little, &[_]u16{0xFFFD}, &[_]u8{});
    try std.testing.expectEqualSlices(u8, expectedUtf16, rebuiltUtf16.sourceBytes);

    // UTF-32 BOM + trailing-only bytes -> UTF-16 emits U+FFFD and reloads as U+FFFD.
    const utf32TrailingOnly = try buildUtf32(allocator, .little, &.{}, &[_]u8{ 0x41, 0x00 });
    const utf32TrailingOnlyRun = try rh.decodeParseAndReconcile(allocator, utf32TrailingOnly);
    var utf32TrailingOnlySerialized = try zkcfg.serialize.serializeZkcfgRecord(
        allocator,
        utf32TrailingOnlyRun.reconciled,
    );
    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        utf32TrailingOnlySerialized.byteOrderMark = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian;
        const rebuiltTrailingOnly = try zkcfg.encode.encodeSource(
            allocator,
            utf32TrailingOnlySerialized,
        );
        const expected16 = try buildUtf16(allocator, endian, &[_]u16{0xFFFD}, &.{});
        try std.testing.expectEqualSlices(u8, expected16, rebuiltTrailingOnly.sourceBytes);

        const reloaded = try zkcfg.decode.decodeSource(allocator, rebuiltTrailingOnly.sourceBytes);
        try std.testing.expectEqualSlices(u21, &[_]u21{0xFFFD}, reloaded.documentBuffer);
        try std.testing.expect(reloaded.trailingBytes == null);
    }
}

test "encode unit: EncodedSource.init, OrderedSource defaults, and RebuiltSource.init set empty buffers and BOM" {
    const encodedNull = zkcfg.encodeTypes.EncodedSource.init(null);
    try std.testing.expect(encodedNull.byteOrder == null);
    try std.testing.expect(encodedNull.byteOrderMark == null);
    try std.testing.expect(encodedNull.trailingBytes == null);
    try std.testing.expectEqual(@as(usize, 0), encodedNull.utf8.len);
    try std.testing.expectEqual(@as(usize, 0), encodedNull.utf16.len);
    try std.testing.expectEqual(@as(usize, 0), encodedNull.utf32.len);

    const orderedUtf16 = zkcfg.encodeTypes.OrderedSource{
        .byteOrderMark = zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
    };
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        orderedUtf16.byteOrderMark.?,
    );
    try std.testing.expectEqual(@as(usize, 0), orderedUtf16.bytes.len);

    const rebuiltUtf8 = zkcfg.encodeTypes.RebuiltSource.init(
        zkcfg.decodeTypes.ByteOrderMark.utf8,
    );
    try std.testing.expectEqualSlices(
        u8,
        zkcfg.decodeTypes.ByteOrderMark.utf8,
        rebuiltUtf8.byteOrderMark.?,
    );
    try std.testing.expectEqual(@as(usize, 0), rebuiltUtf8.sourceBytes.len);
    try std.testing.expectEqual(@as(usize, 0), rebuiltUtf8.bytes.items.len);
}

test "encode: editing, removing, inserting U+FFFD, or reordering slots preserves faults in untouched slots" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    // 1) Replacing a faulty value with clean text preserves faults in later slots.
    {
        var run = try rh.decodeParseAndReconcile(allocator, "===\na: \xF1\nb: \xF2\n===\n");
        var firstPair = run.reconciled.slots.items[2].keyValuePair.?;
        firstPair.value = .empty;
        for (try h.toCodePoints(allocator, "ok")) |cp| {
            try firstPair.value.append(allocator, cp);
        }
        run.reconciled.slots.items[2].keyValuePair = firstPair;

        const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, run.reconciled);
        const rebuilt = try zkcfg.encode.encodeSource(allocator, serialized);
        try std.testing.expectEqualSlices(u8, "===\na: ok\nb: \xF2\n===\n", rebuilt.sourceBytes);
    }

    // 2) Inserting a literal U+FFFD into an earlier clean slot preserves faults in later slots.
    {
        var run = try rh.decodeParseAndReconcile(allocator, "===\na: ok\nb: \xF2\n===\n");
        var firstPair = run.reconciled.slots.items[2].keyValuePair.?;
        firstPair.value = .empty;
        try firstPair.value.append(allocator, std.unicode.replacement_character);
        run.reconciled.slots.items[2].keyValuePair = firstPair;

        const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, run.reconciled);
        const rebuilt = try zkcfg.encode.encodeSource(allocator, serialized);
        try std.testing.expectEqualSlices(
            u8,
            "===\na: \xEF\xBF\xBD\nb: \xF2\n===\n",
            rebuilt.sourceBytes,
        );
    }

    // 3) Deleting an earlier faulty slot preserves faults in later slots.
    {
        var run = try rh.decodeParseAndReconcile(allocator, "===\na: \xF1\nb: \xF2\n===\n");
        _ = run.reconciled.slots.orderedRemove(2);
        _ = run.reconciled.slots.orderedRemove(2);

        const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, run.reconciled);
        const rebuilt = try zkcfg.encode.encodeSource(allocator, serialized);
        try std.testing.expectEqualSlices(u8, "===\nb: \xF2\n===\n", rebuilt.sourceBytes);
    }

    // 4) Swapping two faulty slots moves each slot's fault origins with it.
    {
        var run = try rh.decodeParseAndReconcile(allocator, "===\na: \xF1\nb: \xF2\n===\n");
        const firstSlot = run.reconciled.slots.items[2];
        run.reconciled.slots.items[2] = run.reconciled.slots.items[4];
        run.reconciled.slots.items[4] = firstSlot;

        const serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, run.reconciled);
        const rebuilt = try zkcfg.encode.encodeSource(allocator, serialized);
        try std.testing.expectEqualSlices(u8, "===\nb: \xF2\na: \xF1\n===\n", rebuilt.sourceBytes);
    }
}

test "encode: non-final trailingBytes emits U+FFFD while final trailingBytes emits raw EOF bytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var midTrailing = zkcfg.decodeTypes.ByteDeque.empty;
    try midTrailing.pushBack(allocator, 0x11);
    var eofTrailing = zkcfg.decodeTypes.ByteDeque.empty;
    try eofTrailing.pushBack(allocator, 0x22);
    try eofTrailing.pushBack(allocator, 0x33);

    var utf16Rec = zkcfg.serializeTypes.SerializedZkcfgRecord.init(
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
    );
    for ([_]zkcfg.parserTypes.CodePoint{ 'a', 0xFFFD, 'b', 0xFFFD }) |cp| {
        try utf16Rec.codePoints.append(allocator, cp);
    }
    utf16Rec.documentBuffer = utf16Rec.codePoints.items;
    try utf16Rec.faultReplacementOrigins.pushBack(allocator, .{ .utf16TrailingBytes = midTrailing });
    try utf16Rec.faultReplacementOrigins.pushBack(allocator, .{ .utf16TrailingBytes = eofTrailing });
    const expected16 = try buildUtf16(allocator, .little, &[_]u16{ 'a', 0xFFFD, 'b' }, &[_]u8{ 0x22, 0x33 });
    try std.testing.expectEqualSlices(
        u8,
        expected16,
        (try zkcfg.encode.encodeSource(allocator, utf16Rec)).sourceBytes,
    );

    var utf32Rec = zkcfg.serializeTypes.SerializedZkcfgRecord.init(
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
    );
    for ([_]zkcfg.parserTypes.CodePoint{ 'a', 0xFFFD, 'b', 0xFFFD }) |cp| {
        try utf32Rec.codePoints.append(allocator, cp);
    }
    utf32Rec.documentBuffer = utf32Rec.codePoints.items;
    try utf32Rec.faultReplacementOrigins.pushBack(allocator, .{ .utf32TrailingBytes = midTrailing });
    try utf32Rec.faultReplacementOrigins.pushBack(allocator, .{ .utf32TrailingBytes = eofTrailing });
    const expected32 = try buildUtf32(allocator, .little, &[_]u32{ 'a', 0xFFFD, 'b' }, &[_]u8{ 0x22, 0x33 });
    try std.testing.expectEqualSlices(
        u8,
        expected32,
        (try zkcfg.encode.encodeSource(allocator, utf32Rec)).sourceBytes,
    );
}
