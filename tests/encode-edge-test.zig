//! Edge-case, fallback, cross-encoding fault, and OOM tests for `src/encode/`.
const std = @import("std");
const zkcfg = @import("zkcfg");
const rh = @import("reconcile-helpers.zig");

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

fn makeRecord(
    allocator: std.mem.Allocator,
    bom: ?[]const u8,
    codePoints: []const zkcfg.parserTypes.CodePoint,
    origins: []const zkcfg.decodeTypes.FaultReplacementOrigin,
) !zkcfg.serializeTypes.SerializedZkcfgRecord {
    var record = zkcfg.serializeTypes.SerializedZkcfgRecord.init(bom);
    for (codePoints) |cp| {
        try record.codePoints.append(allocator, cp);
    }
    record.documentBuffer = record.codePoints.items;
    for (origins) |origin| {
        try record.faultReplacementOrigins.pushBack(allocator, origin);
    }
    return record;
}

fn makeByteDeque(
    allocator: std.mem.Allocator,
    raw: []const u8,
) !zkcfg.decodeTypes.ByteDeque {
    var deque = zkcfg.decodeTypes.ByteDeque.empty;
    for (raw) |byte| {
        try deque.pushBack(allocator, byte);
    }
    return deque;
}

test "encode edge: direct encoding of scalar boundaries matches exact bytes across all 6 encodings" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const scalars = [_]zkcfg.parserTypes.CodePoint{
        0x0000,
        0x007F,
        0x0080,
        0x07FF,
        0x0800,
        0xD7FF,
        0xE000,
        0xFFFF,
        0x10000,
        0x1F600,
        0x10FFFF,
    };

    const expectedUtf8Body =
        "\x00\x7F\xC2\x80\xDF\xBF\xE0\xA0\x80\xED\x9F\xBF" ++
        "\xEE\x80\x80\xEF\xBF\xBF\xF0\x90\x80\x80\xF0\x9F\x98\x80\xF4\x8F\xBF\xBF";
    const expectedUtf16Words = [_]u16{
        0x0000, 0x007F, 0x0080, 0x07FF,
        0x0800, 0xD7FF, 0xE000, 0xFFFF,
        0xD800, 0xDC00, 0xD83D, 0xDE00,
        0xDBFF, 0xDFFF,
    };
    const expectedUtf32Dwords = [_]u32{
        0x00000000, 0x0000007F, 0x00000080, 0x000007FF,
        0x00000800, 0x0000D7FF, 0x0000E000, 0x0000FFFF,
        0x00010000, 0x0001F600, 0x0010FFFF,
    };

    const bomLess = try makeRecord(allocator, null, &scalars, &.{});
    const rebuiltUtf8 = try zkcfg.encode.encodeSource(allocator, bomLess);
    try std.testing.expect(rebuiltUtf8.byteOrderMark == null);
    try std.testing.expectEqualSlices(u8, expectedUtf8Body, rebuiltUtf8.sourceBytes);

    const utf8Bom = try makeRecord(allocator, zkcfg.decodeTypes.ByteOrderMark.utf8, &scalars, &.{});
    const rebuiltUtf8Bom = try zkcfg.encode.encodeSource(allocator, utf8Bom);
    try std.testing.expectEqualSlices(u8, zkcfg.decodeTypes.ByteOrderMark.utf8, rebuiltUtf8Bom.byteOrderMark.?);
    try std.testing.expectEqualSlices(u8, "\xEF\xBB\xBF" ++ expectedUtf8Body, rebuiltUtf8Bom.sourceBytes);

    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        const utf16Bom = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian;
        const rec16 = try makeRecord(allocator, utf16Bom, &scalars, &.{});
        const rebuilt16 = try zkcfg.encode.encodeSource(allocator, rec16);
        const expected16 = try buildUtf16(allocator, endian, &expectedUtf16Words, &.{});
        try std.testing.expectEqualSlices(u8, utf16Bom, rebuilt16.byteOrderMark.?);
        try std.testing.expectEqualSlices(u8, expected16, rebuilt16.sourceBytes);

        const utf32Bom = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian;
        const rec32 = try makeRecord(allocator, utf32Bom, &scalars, &.{});
        const rebuilt32 = try zkcfg.encode.encodeSource(allocator, rec32);
        const expected32 = try buildUtf32(allocator, endian, &expectedUtf32Dwords, &.{});
        try std.testing.expectEqualSlices(u8, utf32Bom, rebuilt32.byteOrderMark.?);
        try std.testing.expectEqualSlices(u8, expected32, rebuilt32.sourceBytes);
    }
}

test "encode edge: invalid u21 scalars and empty-origin U+FFFD fall back to U+FFFD across all 6 encodings" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    // Includes valid ASCII, caller-inserted U+FFFD, surrogates, and > U+10FFFF values.
    const codePoints = [_]zkcfg.parserTypes.CodePoint{
        'a',
        0xFFFD,
        0xD800,
        0xDFFF,
        0x110000,
        0x1FFFFF,
        'z',
    };

    const expectedUtf8Body = "a\xEF\xBF\xBD\xEF\xBF\xBD\xEF\xBF\xBD\xEF\xBF\xBD\xEF\xBF\xBDz";
    const expectedUtf16Words = [_]u16{ 'a', 0xFFFD, 0xFFFD, 0xFFFD, 0xFFFD, 0xFFFD, 'z' };
    const expectedUtf32Dwords = [_]u32{ 'a', 0xFFFD, 0xFFFD, 0xFFFD, 0xFFFD, 0xFFFD, 'z' };

    const recUtf8 = try makeRecord(allocator, null, &codePoints, &.{});
    const outUtf8 = try zkcfg.encode.encodeSource(allocator, recUtf8);
    try std.testing.expect(outUtf8.byteOrderMark == null);
    try std.testing.expectEqualSlices(u8, expectedUtf8Body, outUtf8.sourceBytes);

    const recUtf8Bom = try makeRecord(allocator, zkcfg.decodeTypes.ByteOrderMark.utf8, &codePoints, &.{});
    const outUtf8Bom = try zkcfg.encode.encodeSource(allocator, recUtf8Bom);
    try std.testing.expectEqualSlices(u8, zkcfg.decodeTypes.ByteOrderMark.utf8, outUtf8Bom.byteOrderMark.?);
    try std.testing.expectEqualSlices(u8, "\xEF\xBB\xBF" ++ expectedUtf8Body, outUtf8Bom.sourceBytes);

    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        const utf16Bom = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian;
        const rec16 = try makeRecord(allocator, utf16Bom, &codePoints, &.{});
        const out16 = try zkcfg.encode.encodeSource(allocator, rec16);
        const expected16 = try buildUtf16(allocator, endian, &expectedUtf16Words, &.{});
        try std.testing.expectEqualSlices(u8, expected16, out16.sourceBytes);

        const utf32Bom = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian;
        const rec32 = try makeRecord(allocator, utf32Bom, &codePoints, &.{});
        const out32 = try zkcfg.encode.encodeSource(allocator, rec32);
        const expected32 = try buildUtf32(allocator, endian, &expectedUtf32Dwords, &.{});
        try std.testing.expectEqualSlices(u8, expected32, out32.sourceBytes);
    }
}

test "encode edge: unknown BOM lengths and values fall back to BOM-less UTF-8" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const unknownBoms = [_][]const u8{
        "",
        "\xFF",
        "\x01\x02",
        "\x01\x02\x03",
        "\x01\x02\x03\x04",
        "\xFF\xFE\x00\x00\x00",
    };

    const codePoints = [_]zkcfg.parserTypes.CodePoint{ 'o', 'k', 0x00E9, 0x1F600 };
    const expectedUtf8 = "ok\xC3\xA9\xF0\x9F\x98\x80";

    for (unknownBoms) |bom| {
        const record = try makeRecord(allocator, bom, &codePoints, &.{});
        const rebuilt = try zkcfg.encode.encodeSource(allocator, record);
        try std.testing.expect(rebuilt.byteOrderMark == null);
        try std.testing.expectEqualSlices(u8, expectedUtf8, rebuilt.sourceBytes);
    }
}

test "encode edge: cross-encoding fault origins transcode across UTF-8, UTF-16, UTF-32, and endianness flips" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    // 1) UTF-8 faults -> UTF-16LE/BE and UTF-32LE/BE emit U+FFFD for each invalid byte.
    const utf8Run = try rh.decodeParseAndReconcile(allocator, "a\xFF\x80b");
    var utf8Serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, utf8Run.reconciled);

    const endians = [_]std.builtin.Endian{ .little, .big };
    for (endians) |endian| {
        utf8Serialized.byteOrderMark = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian;
        const asUtf16 = try zkcfg.encode.encodeSource(allocator, utf8Serialized);
        const expected16 = try buildUtf16(allocator, endian, &[_]u16{ 'a', 0xFFFD, 0xFFFD, 'b' }, &.{});
        try std.testing.expectEqualSlices(u8, expected16, asUtf16.sourceBytes);

        utf8Serialized.byteOrderMark = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian;
        const asUtf32 = try zkcfg.encode.encodeSource(allocator, utf8Serialized);
        const expected32 = try buildUtf32(allocator, endian, &[_]u32{ 'a', 0xFFFD, 0xFFFD, 'b' }, &.{});
        try std.testing.expectEqualSlices(u8, expected32, asUtf32.sourceBytes);
    }

    // 2) UTF-32LE fault (overflow dword) + 3 trailing bytes -> UTF-8 (no BOM & BOM), UTF-16LE/BE, UTF-32BE.
    const utf32Faulty = try buildUtf32(
        allocator,
        .little,
        &[_]u32{ 'a', 0x80000041, 'b' },
        &[_]u8{ 0xAA, 0xBB, 0xCC },
    );
    const utf32Run = try rh.decodeParseAndReconcile(allocator, utf32Faulty);
    var utf32Serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, utf32Run.reconciled);

    utf32Serialized.byteOrderMark = null;
    const utf32ToUtf8 = try zkcfg.encode.encodeSource(allocator, utf32Serialized);
    try std.testing.expectEqualSlices(u8, "a\xEF\xBF\xBDb\xEF\xBF\xBD", utf32ToUtf8.sourceBytes);

    utf32Serialized.byteOrderMark = zkcfg.decodeTypes.ByteOrderMark.utf8;
    const utf32ToUtf8Bom = try zkcfg.encode.encodeSource(allocator, utf32Serialized);
    try std.testing.expectEqualSlices(u8, "\xEF\xBB\xBFa\xEF\xBF\xBDb\xEF\xBF\xBD", utf32ToUtf8Bom.sourceBytes);

    // UTF-32 -> UTF-16: utf32 fault and utf32 trailing bytes both fall back to U+FFFD.
    for (endians) |endian| {
        utf32Serialized.byteOrderMark = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian;
        const utf32ToUtf16 = try zkcfg.encode.encodeSource(allocator, utf32Serialized);
        const expected16 = try buildUtf16(
            allocator,
            endian,
            &[_]u16{ 'a', 0xFFFD, 'b', 0xFFFD },
            &.{},
        );
        try std.testing.expectEqualSlices(u8, expected16, utf32ToUtf16.sourceBytes);

        const reloaded = try zkcfg.decode.decodeSource(allocator, utf32ToUtf16.sourceBytes);
        try std.testing.expectEqualSlices(u21, &[_]u21{ 'a', 0xFFFD, 'b', 0xFFFD }, reloaded.documentBuffer);
        try std.testing.expect(reloaded.trailingBytes == null);
    }

    // UTF-32LE -> UTF-32BE endianness flip preserves the exact overflow dword and raw trailing bytes.
    utf32Serialized.byteOrderMark = zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian;
    const utf32Flip = try zkcfg.encode.encodeSource(allocator, utf32Serialized);
    const expectedUtf32Flip = try buildUtf32(
        allocator,
        .big,
        &[_]u32{ 'a', 0x80000041, 'b' },
        &[_]u8{ 0xAA, 0xBB, 0xCC },
    );
    try std.testing.expectEqualSlices(u8, expectedUtf32Flip, utf32Flip.sourceBytes);

    // 3) UTF-16LE lone surrogate + trailing byte -> UTF-8 BOM, UTF-32LE/BE, and UTF-16BE endianness flip.
    const utf16Faulty = try buildUtf16(
        allocator,
        .little,
        &[_]u16{ 'x', 0xD800, 'y' },
        &[_]u8{0x99},
    );
    const utf16Run = try rh.decodeParseAndReconcile(allocator, utf16Faulty);
    var utf16Serialized = try zkcfg.serialize.serializeZkcfgRecord(allocator, utf16Run.reconciled);

    utf16Serialized.byteOrderMark = zkcfg.decodeTypes.ByteOrderMark.utf8;
    const utf16ToUtf8Bom = try zkcfg.encode.encodeSource(allocator, utf16Serialized);
    try std.testing.expectEqualSlices(u8, "\xEF\xBB\xBFx\xEF\xBF\xBDy\xEF\xBF\xBD", utf16ToUtf8Bom.sourceBytes);

    for (endians) |endian| {
        utf16Serialized.byteOrderMark = if (endian == .little)
            zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian
        else
            zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian;
        const utf16ToUtf32 = try zkcfg.encode.encodeSource(allocator, utf16Serialized);
        const expected32 = try buildUtf32(allocator, endian, &[_]u32{ 'x', 0xFFFD, 'y', 0xFFFD }, &.{});
        try std.testing.expectEqualSlices(u8, expected32, utf16ToUtf32.sourceBytes);
    }

    // UTF-16LE -> UTF-16BE endianness flip preserves lone surrogate code unit and raw trailing byte.
    utf16Serialized.byteOrderMark = zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian;
    const utf16Flip = try zkcfg.encode.encodeSource(allocator, utf16Serialized);
    const expectedUtf16Flip = try buildUtf16(allocator, .big, &[_]u16{ 'x', 0xD800, 'y' }, &[_]u8{0x99});
    try std.testing.expectEqualSlices(u8, expectedUtf16Flip, utf16Flip.sourceBytes);
}

test "encode edge: fault-origin partial exhaustion, surplus origins, and non-final trailingBytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    // Partial exhaustion: 2 U+FFFD code points, 1 origin -> first restores fault, second emits U+FFFD.
    const twoReplacements = [_]zkcfg.parserTypes.CodePoint{ 0xFFFD, 0xFFFD };

    const utf8Partial = try makeRecord(
        allocator,
        null,
        &twoReplacements,
        &[_]zkcfg.decodeTypes.FaultReplacementOrigin{.{ .utf8 = 0xFE }},
    );
    const outUtf8Partial = try zkcfg.encode.encodeSource(allocator, utf8Partial);
    try std.testing.expectEqualSlices(u8, "\xFE\xEF\xBF\xBD", outUtf8Partial.sourceBytes);

    const utf16Partial = try makeRecord(
        allocator,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        &twoReplacements,
        &[_]zkcfg.decodeTypes.FaultReplacementOrigin{.{ .utf16 = 0xD800 }},
    );
    const outUtf16Partial = try zkcfg.encode.encodeSource(allocator, utf16Partial);
    const expectedUtf16Partial = try buildUtf16(allocator, .little, &[_]u16{ 0xD800, 0xFFFD }, &.{});
    try std.testing.expectEqualSlices(u8, expectedUtf16Partial, outUtf16Partial.sourceBytes);

    const utf32Partial = try makeRecord(
        allocator,
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        &twoReplacements,
        &[_]zkcfg.decodeTypes.FaultReplacementOrigin{.{ .utf32 = @bitCast(@as(u32, 0xFFFFFFFF)) }},
    );
    const outUtf32Partial = try zkcfg.encode.encodeSource(allocator, utf32Partial);
    const expectedUtf32Partial = try buildUtf32(allocator, .little, &[_]u32{ 0xFFFFFFFF, 0xFFFD }, &.{});
    try std.testing.expectEqualSlices(u8, expectedUtf32Partial, outUtf32Partial.sourceBytes);

    // Surplus origins: 0 U+FFFD code points, 2 origins -> extra origins are ignored cleanly.
    const cleanText = [_]zkcfg.parserTypes.CodePoint{ 'o', 'k' };
    const surplusOrigins = [_]zkcfg.decodeTypes.FaultReplacementOrigin{
        .{ .utf8 = 0xFF },
        .{ .utf16 = 0xD800 },
    };

    const utf8Surplus = try makeRecord(allocator, null, &cleanText, &surplusOrigins);
    try std.testing.expectEqualSlices(u8, "ok", (try zkcfg.encode.encodeSource(allocator, utf8Surplus)).sourceBytes);

    const utf16Surplus = try makeRecord(
        allocator,
        zkcfg.decodeTypes.ByteOrderMark.utf16BigEndian,
        &cleanText,
        &surplusOrigins,
    );
    const expectedUtf16Surplus = try buildUtf16(allocator, .big, &[_]u16{ 'o', 'k' }, &.{});
    try std.testing.expectEqualSlices(
        u8,
        expectedUtf16Surplus,
        (try zkcfg.encode.encodeSource(allocator, utf16Surplus)).sourceBytes,
    );

    const utf32Surplus = try makeRecord(
        allocator,
        zkcfg.decodeTypes.ByteOrderMark.utf32BigEndian,
        &cleanText,
        &surplusOrigins,
    );
    const expectedUtf32Surplus = try buildUtf32(allocator, .big, &[_]u32{ 'o', 'k' }, &.{});
    try std.testing.expectEqualSlices(
        u8,
        expectedUtf32Surplus,
        (try zkcfg.encode.encodeSource(allocator, utf32Surplus)).sourceBytes,
    );

    // Non-final trailingBytes + second trailingBytes: stage2 emits all code units first, then last trailingBytes.
    const trailing1 = try makeByteDeque(allocator, &[_]u8{0x11});
    const trailing2 = try makeByteDeque(allocator, &[_]u8{ 0x22, 0x33 });
    const midTrailingCps = [_]zkcfg.parserTypes.CodePoint{ 'a', 0xFFFD, 'b', 0xFFFD, 'c' };
    const utf16MidTrailingOrigins = [_]zkcfg.decodeTypes.FaultReplacementOrigin{
        .{ .utf16TrailingBytes = trailing1 },
        .{ .utf16TrailingBytes = trailing2 },
    };
    const utf32MidTrailingOrigins = [_]zkcfg.decodeTypes.FaultReplacementOrigin{
        .{ .utf32TrailingBytes = trailing1 },
        .{ .utf32TrailingBytes = trailing2 },
    };

    const utf16MidTrailing = try makeRecord(
        allocator,
        zkcfg.decodeTypes.ByteOrderMark.utf16LittleEndian,
        &midTrailingCps,
        &utf16MidTrailingOrigins,
    );
    const expectedUtf16Mid = try buildUtf16(allocator, .little, &[_]u16{ 'a', 'b', 'c' }, &[_]u8{ 0x22, 0x33 });
    try std.testing.expectEqualSlices(
        u8,
        expectedUtf16Mid,
        (try zkcfg.encode.encodeSource(allocator, utf16MidTrailing)).sourceBytes,
    );

    const utf32MidTrailing = try makeRecord(
        allocator,
        zkcfg.decodeTypes.ByteOrderMark.utf32LittleEndian,
        &midTrailingCps,
        &utf32MidTrailingOrigins,
    );
    const expectedUtf32Mid = try buildUtf32(allocator, .little, &[_]u32{ 'a', 'b', 'c' }, &[_]u8{ 0x22, 0x33 });
    try std.testing.expectEqualSlices(
        u8,
        expectedUtf32Mid,
        (try zkcfg.encode.encodeSource(allocator, utf32MidTrailing)).sourceBytes,
    );
}

test "encode edge: propagates allocation failures at every allocation point across all 6 encodings" {
    var setupArena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer setupArena.deinit();
    const setupAlloc = setupArena.allocator();

    const inputs = [_][]const u8{
        "===\nk: \xC3\xA9\xFF\xF0\x9F\x98\x80\n===\n",
        "\xEF\xBB\xBF===\nk: \xC3\xA9\xFF\xF0\x9F\x98\x80\n===\n",
        try buildUtf16(setupAlloc, .little, &[_]u16{ 'k', ':', ' ', 0xD800, 0xD83D, 0xDE00 }, &[_]u8{0x99}),
        try buildUtf16(setupAlloc, .big, &[_]u16{ 'k', ':', ' ', 0xD800, 0xD83D, 0xDE00 }, &[_]u8{0x99}),
        try buildUtf32(setupAlloc, .little, &[_]u32{ 'k', ':', ' ', 0x80000000, 0x0001F600 }, &[_]u8{ 0xAA, 0xBB }),
        try buildUtf32(setupAlloc, .big, &[_]u32{ 'k', ':', ' ', 0x80000000, 0x0001F600 }, &[_]u8{ 0xAA, 0xBB }),
    };

    for (inputs) |raw| {
        const run = try rh.decodeParseAndReconcile(setupAlloc, raw);
        const serialized = try zkcfg.serialize.serializeZkcfgRecord(setupAlloc, run.reconciled);

        var sawOutOfMemory = false;
        var sawWriteFailed = false;
        var failIndex: usize = 0;
        while (true) : (failIndex += 1) {
            var iterArena = std.heap.ArenaAllocator.init(std.testing.allocator);
            defer iterArena.deinit();

            var failing = std.testing.FailingAllocator.init(
                iterArena.allocator(),
                .{ .fail_index = failIndex },
            );
            const result = zkcfg.encode.encodeSource(failing.allocator(), serialized);
            if (result) |rebuilt| {
                try std.testing.expectEqualSlices(u8, raw, rebuilt.sourceBytes);
                try std.testing.expect(sawOutOfMemory);
                try std.testing.expect(sawWriteFailed);
                break;
            } else |err| {
                if (err == error.OutOfMemory) {
                    sawOutOfMemory = true;
                } else if (err == error.WriteFailed) {
                    sawWriteFailed = true;
                } else {
                    return err;
                }
            }
        }
    }
}
