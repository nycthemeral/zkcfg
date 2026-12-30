const std = @import("std");
const decodeTypes = @import("../types/decode-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const parserTypes = @import("../types/parser-types.zig");
const decode = @import("../decode/zkcfg-decode.zig");
const recordValidation = @import("record-validation.zig");

pub fn buildKeyValuePairSource(
    allocator: std.mem.Allocator,
    key: decodeTypes.Bytes,
    value: decodeTypes.Bytes,
) !decodeTypes.DecodedSource {
    return try assembleFencedSource(
        allocator,
        try recordValidation.validateKey(
            try decode.decodeUtf8Bytes(allocator, key),
        ),
        try recordValidation.validateValue(
            try decode.decodeUtf8Bytes(allocator, value),
        ),
    );
}

fn assembleFencedSource(
    allocator: std.mem.Allocator,
    decodedKey: decodeTypes.DecodedSource,
    decodedValue: decodeTypes.DecodedSource,
) !decodeTypes.DecodedSource {
    var decodedSource: decodeTypes.DecodedSource =
        decodeTypes.DecodedSource.init(decodedKey.byteOrderMark);

    try decodedSource.codePoints.append(
        allocator,
        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.first,
    );
    try decodedSource.codePoints.append(
        allocator,
        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.second,
    );
    try decodedSource.codePoints.append(
        allocator,
        frontmatterTypes.Frontmatter.Syntax.indicator.openingIndicator.third,
    );
    try decodedSource.codePoints.append(
        allocator,
        parserTypes.LineEnding.lineFeed,
    );

    for (decodedKey.codePoints.items) |keyCodePoint| {
        try decodedSource.codePoints.append(allocator, keyCodePoint);
    }
    var keyFaultIterator: decodeTypes.ByteDeque.Iterator = decodedKey.utf8Faults.iterator();
    while (keyFaultIterator.next()) |keyUtf8Fault| {
        try decodedSource.utf8Faults.pushBack(allocator, keyUtf8Fault);
    }
    var keyOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
        decodedKey.faultReplacementOrigins.iterator();
    while (keyOriginIterator.next()) |keyFaultOrigin| {
        try decodedSource.faultReplacementOrigins.pushBack(allocator, keyFaultOrigin);
    }

    try decodedSource.codePoints.append(
        allocator,
        frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon,
    );
    try decodedSource.codePoints.append(
        allocator,
        frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space,
    );

    for (decodedValue.codePoints.items) |valueCodePoint| {
        try decodedSource.codePoints.append(allocator, valueCodePoint);
    }
    var valueFaultIterator: decodeTypes.ByteDeque.Iterator = decodedValue.utf8Faults.iterator();
    while (valueFaultIterator.next()) |valueUtf8Fault| {
        try decodedSource.utf8Faults.pushBack(allocator, valueUtf8Fault);
    }
    var valueOriginIterator: decodeTypes.FaultReplacementOriginDeque.Iterator =
        decodedValue.faultReplacementOrigins.iterator();
    while (valueOriginIterator.next()) |valueFaultOrigin| {
        try decodedSource.faultReplacementOrigins.pushBack(allocator, valueFaultOrigin);
    }

    try decodedSource.codePoints.append(
        allocator,
        parserTypes.LineEnding.lineFeed,
    );
    try decodedSource.codePoints.append(
        allocator,
        frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.first,
    );
    try decodedSource.codePoints.append(
        allocator,
        frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.second,
    );
    try decodedSource.codePoints.append(
        allocator,
        frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.third,
    );

    decodedSource.documentBuffer = decodedSource.codePoints.items;
    return decodedSource;
}
