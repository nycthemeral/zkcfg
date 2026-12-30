const decodeTypes = @import("../types/decode-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const parserTypes = @import("../types/parser-types.zig");
const reconciled = @import("../records/reconciled.zig");

pub fn validateKey(
    decodedKey: decodeTypes.DecodedSource,
) reconciled.KeyValuePairError!decodeTypes.DecodedSource {
    var keyDeque: parserTypes.CodePointDeque =
        parserTypes.KeyDeque.fromVarCodePoints(decodedKey.codePoints.items);

    if (keyDeque.front()) |firstKey| {
        if (frontmatterTypes.Frontmatter.Rules.prohibitsLeadingWhitespace and
            (firstKey == parserTypes.Whitespace.space or
                firstKey == parserTypes.Whitespace.tab))
        {
            return reconciled.KeyValuePairError.KeyStartsWithLeadingWhitespace;
        }
        if (firstKey ==
            frontmatterTypes.Frontmatter.Syntax.indicator.closingIndicator.first)
        {
            return reconciled.KeyValuePairError.KeyStartsWithClosingIndicator;
        }
    } else if (frontmatterTypes.Frontmatter.Rules.prohibitsEmptyKey) {
        return reconciled.KeyValuePairError.EmptyKey;
    }

    while (keyDeque.popFront()) |key| {
        if (key == parserTypes.LineEnding.lineFeed or
            key == parserTypes.LineEnding.carriageReturn)
        {
            return reconciled.KeyValuePairError.KeyContainsLineEnding;
        }
        if (key == frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.colon and
            keyDeque.front() == frontmatterTypes.Frontmatter.Syntax.keyValuePair.separator.space)
        {
            return reconciled.KeyValuePairError.KeyContainsSeparator;
        }
    }

    return decodedKey;
}

pub fn validateValue(
    decodedValue: decodeTypes.DecodedSource,
) reconciled.KeyValuePairError!decodeTypes.DecodedSource {
    var valueDeque: parserTypes.CodePointDeque =
        parserTypes.KeyDeque.fromVarCodePoints(decodedValue.codePoints.items);

    if (frontmatterTypes.Frontmatter.Rules.prohibitsEmptyValue and
        valueDeque.front() == null)
    {
        return reconciled.KeyValuePairError.EmptyValue;
    }

    while (valueDeque.popFront()) |value| {
        if (value == parserTypes.LineEnding.lineFeed or
            value == parserTypes.LineEnding.carriageReturn)
        {
            return reconciled.KeyValuePairError.ValueContainsLineEnding;
        }
    }

    return decodedValue;
}
