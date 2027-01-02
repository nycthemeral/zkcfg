//! Public contract tests for validateEncoding and listEncodingFaults.
const std = @import("std");
const zkcfg = @import("zkcfg");

fn expectByteDeque(expected: []const u8, deque: zkcfg.decodeTypes.ByteDeque) !void {
    try std.testing.expectEqual(expected.len, deque.len);
    var iter = deque.iterator();
    for (expected) |exp| {
        try std.testing.expectEqual(@as(?u8, exp), iter.next());
    }
    try std.testing.expect(iter.next() == null);
}

test "public contract: validateEncoding and listEncodingFaults accept clean documents and literal U+FFFD" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const cleanInputs = [_][]const u8{
        "",
        "===\nk: v\n===",
        "===\nk: \xEF\xBF\xBD\n===",
        "\xEF\xBB\xBF===\nk: \xC3\xA9\xEF\xBF\xBD\n===",
        "\xFF\xFE" ++
            "=\x00=\x00=\x00\n\x00" ++
            "k\x00:\x00 \x00\xFD\xFF\n\x00" ++
            "=\x00=\x00=\x00",
        "\xFE\xFF" ++
            "\x00=\x00=\x00=\x00\n" ++
            "\x00k\x00:\x00 \xFF\xFD\x00\n" ++
            "\x00=\x00=\x00=",
        "\xFF\xFE\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
            "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00\xFD\xFF\x00\x00\n\x00\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00",
        "\x00\x00\xFE\xFF" ++
            "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n" ++
            "\x00\x00\x00k\x00\x00\x00:\x00\x00\x00 \x00\x00\xFF\xFD\x00\x00\x00\n" ++
            "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=",
    };

    for (cleanInputs) |raw| {
        const validated = try zkcfg.validateEncoding(
            try zkcfg.parseSourceMem(allocator, raw),
        );
        const faults = try zkcfg.listEncodingFaults(allocator, validated);
        try std.testing.expectEqual(@as(usize, 0), faults.items.len);
        const rebuilt = try zkcfg.writeSourceMem(allocator, validated);
        try std.testing.expectEqualSlices(u8, raw, rebuilt.sourceBytes);
    }
}

test "public contract: validateEncoding returns specific errors for every fault kind" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const utf8Bad = try zkcfg.parseSourceMem(allocator, "===\nk: \xFF\n===");
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf8Fault,
        zkcfg.validateEncoding(utf8Bad),
    );

    const utf16Bad = try zkcfg.parseSourceMem(
        allocator,
        "\xFF\xFE" ++
            "=\x00=\x00=\x00\n\x00" ++
            "k\x00:\x00 \x00\x00\xD8\n\x00" ++
            "=\x00=\x00=\x00",
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf16Fault,
        zkcfg.validateEncoding(utf16Bad),
    );

    const utf32Bad = try zkcfg.parseSourceMem(
        allocator,
        "\xFF\xFE\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
            "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00\x00\x00\x11\x00\n\x00\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00",
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf32Fault,
        zkcfg.validateEncoding(utf32Bad),
    );

    const utf16Trailing = try zkcfg.parseSourceMem(
        allocator,
        "\xFF\xFE" ++
            "=\x00=\x00=\x00\n\x00" ++
            "k\x00:\x00 \x00v\x00\n\x00" ++
            "=\x00=\x00=\x00\x99",
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.TrailingBytes,
        zkcfg.validateEncoding(utf16Trailing),
    );

    const utf32Trailing = try zkcfg.parseSourceMem(
        allocator,
        "\x00\x00\xFE\xFF\xAA\xBB\xCC",
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.TrailingBytes,
        zkcfg.validateEncoding(utf32Trailing),
    );
}

test "public contract: listEncodingFaults preserves order, positions, payloads, and skips U+FFFD" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const utf8Raw =
        "\xF1\n" ++
        "===\xF2\n" ++
        "k\xF3: \xEF\xBF\xBD\xF4\n" ++
        "===\xF5\n" ++
        "\xF6";
    const utf8Record = try zkcfg.parseSourceMem(allocator, utf8Raw);
    const utf8Faults = try zkcfg.listEncodingFaults(allocator, utf8Record);
    try std.testing.expectEqual(@as(usize, 6), utf8Faults.items.len);

    try std.testing.expectEqual(@as(usize, 0), utf8Faults.items[0].position.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), utf8Faults.items[0].position.columnNumber);
    try std.testing.expectEqual(@as(?u8, 0xF1), utf8Faults.items[0].utf8);

    try std.testing.expectEqual(@as(usize, 1), utf8Faults.items[1].position.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), utf8Faults.items[1].position.columnNumber);
    try std.testing.expectEqual(@as(?u8, 0xF2), utf8Faults.items[1].utf8);

    try std.testing.expectEqual(@as(usize, 2), utf8Faults.items[2].position.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), utf8Faults.items[2].position.columnNumber);
    try std.testing.expectEqual(@as(?u8, 0xF3), utf8Faults.items[2].utf8);

    try std.testing.expectEqual(@as(usize, 2), utf8Faults.items[3].position.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), utf8Faults.items[3].position.columnNumber);
    try std.testing.expectEqual(@as(?u8, 0xF4), utf8Faults.items[3].utf8);

    try std.testing.expectEqual(@as(usize, 3), utf8Faults.items[4].position.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), utf8Faults.items[4].position.columnNumber);
    try std.testing.expectEqual(@as(?u8, 0xF5), utf8Faults.items[4].utf8);

    try std.testing.expectEqual(@as(usize, 4), utf8Faults.items[5].position.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), utf8Faults.items[5].position.columnNumber);
    try std.testing.expectEqual(@as(?u8, 0xF6), utf8Faults.items[5].utf8);

    // Repeated calls do not drain fault origins and round-trip remains lossless.
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf8Fault,
        zkcfg.validateEncoding(utf8Record),
    );
    const secondRead = try zkcfg.listEncodingFaults(allocator, utf8Record);
    try std.testing.expectEqual(@as(usize, 6), secondRead.items.len);
    const rebuilt = try zkcfg.writeSourceMem(allocator, utf8Record);
    try std.testing.expectEqualSlices(u8, utf8Raw, rebuilt.sourceBytes);
}

test "public contract: listEncodingFaults reports UTF-16 and UTF-32 faults with trailing bytes" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const utf16Raw =
        "\xFF\xFE" ++
        "=\x00=\x00=\x00\n\x00" ++
        "k\x00:\x00 \x00\xFD\xFF\x00\xD8\n\x00" ++
        "=\x00=\x00=\x00\n\x00\x99";
    const utf16Record = try zkcfg.parseSourceMem(allocator, utf16Raw);
    const utf16Faults = try zkcfg.listEncodingFaults(allocator, utf16Record);
    try std.testing.expectEqual(@as(usize, 2), utf16Faults.items.len);
    try std.testing.expectEqual(@as(usize, 1), utf16Faults.items[0].position.lineNumber);
    try std.testing.expectEqual(@as(?u16, 0xD800), utf16Faults.items[0].utf16);
    try std.testing.expect(utf16Faults.items[0].utf8 == null);
    try std.testing.expect(utf16Faults.items[0].utf32 == null);
    try std.testing.expect(utf16Faults.items[0].utf16TrailingBytes == null);
    try std.testing.expectEqual(@as(usize, 3), utf16Faults.items[1].position.lineNumber);
    try expectByteDeque(&[_]u8{0x99}, utf16Faults.items[1].utf16TrailingBytes.?);

    const utf32Raw =
        "\x00\x00\xFE\xFF" ++
        "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n" ++
        "\x00\x00\x00k\x00\x00\x00:\x00\x00\x00 \x00\x00\xFF\xFD\x00\x11\x00\x00\x00\x00\x00\n" ++
        "\x00\x00\x00=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\xAA\xBB";
    const utf32Record = try zkcfg.parseSourceMem(allocator, utf32Raw);
    const utf32Faults = try zkcfg.listEncodingFaults(allocator, utf32Record);
    try std.testing.expectEqual(@as(usize, 2), utf32Faults.items.len);
    try std.testing.expectEqual(@as(usize, 1), utf32Faults.items[0].position.lineNumber);
    try std.testing.expectEqual(
        @as(u32, 0x00110000),
        @as(u32, @bitCast(utf32Faults.items[0].utf32.?)),
    );
    try std.testing.expectEqual(@as(usize, 3), utf32Faults.items[1].position.lineNumber);
    try expectByteDeque(&[_]u8{ 0xAA, 0xBB }, utf32Faults.items[1].utf32TrailingBytes.?);
}

test "public contract: ZkcfgRecord does not expose raw fault fields" {
    try std.testing.expect(!@hasField(zkcfg.reconciled.ZkcfgRecord, "utf8Faults"));
    try std.testing.expect(!@hasField(zkcfg.reconciled.ZkcfgRecord, "utf16Faults"));
    try std.testing.expect(!@hasField(zkcfg.reconciled.ZkcfgRecord, "utf32Faults"));
    try std.testing.expect(!@hasField(zkcfg.reconciled.ZkcfgRecord, "trailingBytes"));
}

test "public contract: validateEncoding ignores grammar alarms and scans past U+FFFD" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const alarmedClean = try zkcfg.parseSourceMem(allocator, " ===\n a: 1\na: 2");
    try std.testing.expect(alarmedClean.alarms.items.len > 0);
    _ = try zkcfg.validateEncoding(alarmedClean);
    try std.testing.expectEqual(
        @as(usize, 0),
        (try zkcfg.listEncodingFaults(allocator, alarmedClean)).items.len,
    );

    const fffdThenFault = try zkcfg.parseSourceMem(
        allocator,
        "===\n  k: \xEF\xBF\xBD\xF0\x9F\x98\n===",
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf8Fault,
        zkcfg.validateEncoding(fffdThenFault),
    );
    const faults = try zkcfg.listEncodingFaults(allocator, fffdThenFault);
    try std.testing.expectEqual(@as(usize, 3), faults.items.len);
    for (faults.items) |fault| {
        try std.testing.expectEqual(@as(usize, 1), fault.position.lineNumber);
        try std.testing.expectEqual(@as(usize, 2), fault.position.columnNumber);
        try std.testing.expect(fault.utf16 == null);
        try std.testing.expect(fault.utf32 == null);
        try std.testing.expect(fault.utf16TrailingBytes == null);
        try std.testing.expect(fault.utf32TrailingBytes == null);
    }
    try std.testing.expectEqual(@as(?u8, 0xF0), faults.items[0].utf8);
    try std.testing.expectEqual(@as(?u8, 0x9F), faults.items[1].utf8);
    try std.testing.expectEqual(@as(?u8, 0x98), faults.items[2].utf8);

    const utf8BomFault = try zkcfg.parseSourceMem(allocator, "\xEF\xBB\xBF===\nk: \xFE\n===");
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf8Fault,
        zkcfg.validateEncoding(utf8BomFault),
    );
    const bomFaults = try zkcfg.listEncodingFaults(allocator, utf8BomFault);
    try std.testing.expectEqual(@as(usize, 1), bomFaults.items.len);
    try std.testing.expectEqual(@as(?u8, 0xFE), bomFaults.items[0].utf8);
}

test "public contract: UTF-16BE low surrogate, BOM-only trailing, and UTF-32 overflow faults" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const utf16BeLow = try zkcfg.parseSourceMem(
        allocator,
        "\xFE\xFF" ++
            "\x00=\x00=\x00=\x00\n" ++
            "\x00 \x00k\x00:\x00 \xFF\xFD\xDC\x00\x00\n" ++
            "\x00=\x00=\x00=",
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf16Fault,
        zkcfg.validateEncoding(utf16BeLow),
    );
    const utf16BeFaults = try zkcfg.listEncodingFaults(allocator, utf16BeLow);
    try std.testing.expectEqual(@as(usize, 1), utf16BeFaults.items.len);
    try std.testing.expectEqual(@as(usize, 1), utf16BeFaults.items[0].position.lineNumber);
    try std.testing.expectEqual(@as(usize, 1), utf16BeFaults.items[0].position.columnNumber);
    try std.testing.expectEqual(@as(?u16, 0xDC00), utf16BeFaults.items[0].utf16);

    const utf16LeBomTrailing = try zkcfg.parseSourceMem(allocator, "\xFF\xFE\x99");
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.TrailingBytes,
        zkcfg.validateEncoding(utf16LeBomTrailing),
    );
    const utf16LeBomFaults = try zkcfg.listEncodingFaults(allocator, utf16LeBomTrailing);
    try std.testing.expectEqual(@as(usize, 1), utf16LeBomFaults.items.len);
    try std.testing.expectEqual(@as(usize, 0), utf16LeBomFaults.items[0].position.lineNumber);
    try std.testing.expectEqual(@as(usize, 0), utf16LeBomFaults.items[0].position.columnNumber);
    try std.testing.expect(utf16LeBomFaults.items[0].utf8 == null);
    try std.testing.expect(utf16LeBomFaults.items[0].utf16 == null);
    try std.testing.expect(utf16LeBomFaults.items[0].utf32 == null);
    try std.testing.expect(utf16LeBomFaults.items[0].utf32TrailingBytes == null);
    try expectByteDeque(&[_]u8{0x99}, utf16LeBomFaults.items[0].utf16TrailingBytes.?);

    const utf16BeBomTrailing = try zkcfg.parseSourceMem(allocator, "\xFE\xFF\x7F");
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.TrailingBytes,
        zkcfg.validateEncoding(utf16BeBomTrailing),
    );
    const utf16BeBomFaults = try zkcfg.listEncodingFaults(allocator, utf16BeBomTrailing);
    try std.testing.expectEqual(@as(usize, 1), utf16BeBomFaults.items.len);
    try expectByteDeque(&[_]u8{0x7F}, utf16BeBomFaults.items[0].utf16TrailingBytes.?);

    const utf32Mixed = try zkcfg.parseSourceMem(
        allocator,
        "\xFF\xFE\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
            "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00" ++
            "\x00\xD8\x00\x00\x00\x00\x00\x80\n\x00\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\x5A",
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf32Fault,
        zkcfg.validateEncoding(utf32Mixed),
    );
    const utf32MixedFaults = try zkcfg.listEncodingFaults(allocator, utf32Mixed);
    try std.testing.expectEqual(@as(usize, 3), utf32MixedFaults.items.len);
    try std.testing.expectEqual(@as(u21, 0xD800), utf32MixedFaults.items[0].utf32.?.codePoint);
    try std.testing.expectEqual(@as(u11, 0), utf32MixedFaults.items[0].utf32.?.overflow);
    try std.testing.expectEqual(@as(u21, 0), utf32MixedFaults.items[1].utf32.?.codePoint);
    try std.testing.expectEqual(@as(u11, 0x400), utf32MixedFaults.items[1].utf32.?.overflow);
    try std.testing.expect(utf32MixedFaults.items[2].utf32 == null);
    try expectByteDeque(&[_]u8{0x5A}, utf32MixedFaults.items[2].utf32TrailingBytes.?);

    const utf32TrailingOnly = try zkcfg.parseSourceMem(
        allocator,
        "\xFF\xFE\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\n\x00\x00\x00" ++
            "k\x00\x00\x00:\x00\x00\x00 \x00\x00\x00v\x00\x00\x00\n\x00\x00\x00" ++
            "=\x00\x00\x00=\x00\x00\x00=\x00\x00\x00\xAA\xBB",
    );
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.TrailingBytes,
        zkcfg.validateEncoding(utf32TrailingOnly),
    );
    const utf32TrailingFaults = try zkcfg.listEncodingFaults(allocator, utf32TrailingOnly);
    try std.testing.expectEqual(@as(usize, 1), utf32TrailingFaults.items.len);
    try expectByteDeque(&[_]u8{ 0xAA, 0xBB }, utf32TrailingFaults.items[0].utf32TrailingBytes.?);
}

test "public contract: appendKeyValuePair and replaceKeyValuePair keep encoding faults accurate" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const clean = try zkcfg.validateEncoding(
        try zkcfg.createKeyValuePair(allocator, "title", "app"),
    );
    try std.testing.expectEqual(
        @as(usize, 0),
        (try zkcfg.listEncodingFaults(allocator, clean)).items.len,
    );

    const appended = try zkcfg.appendKeyValuePair(allocator, clean, "k\xFA", "v\xFB");
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf8Fault,
        zkcfg.validateEncoding(appended),
    );
    const appendedFaults = try zkcfg.listEncodingFaults(allocator, appended);
    try std.testing.expectEqual(@as(usize, 2), appendedFaults.items.len);
    try std.testing.expectEqual(@as(usize, 2), appendedFaults.items[0].position.lineNumber);
    try std.testing.expectEqual(@as(?u8, 0xFA), appendedFaults.items[0].utf8);
    try std.testing.expectEqual(@as(usize, 2), appendedFaults.items[1].position.lineNumber);
    try std.testing.expectEqual(@as(?u8, 0xFB), appendedFaults.items[1].utf8);

    const valueCleaned = try zkcfg.replaceKeyValuePair(allocator, appended, "k\xFA", "ok");
    try std.testing.expectError(
        zkcfg.reconciled.EncodingFaultError.Utf8Fault,
        zkcfg.validateEncoding(valueCleaned),
    );
    const remainingFaults = try zkcfg.listEncodingFaults(allocator, valueCleaned);
    try std.testing.expectEqual(@as(usize, 1), remainingFaults.items.len);
    try std.testing.expectEqual(@as(?u8, 0xFA), remainingFaults.items[0].utf8);
}
