const std = @import("std");
const decodeTypes = @import("decode-types.zig");
const frontmatter = @import("../records/frontmatter.zig");
const reconciled = @import("../records/reconciled.zig");
const leadingWhitespace = @import("../records/leading-whitespace.zig");
const lineEnding = @import("../records/line-ending.zig");
const precedingLineEnding = @import("../records/preceding-line-ending.zig");
const precedingContent = @import("../records/preceding-content.zig");
const postLineEnding = @import("../records/post-line-ending.zig");
const postContent = @import("../records/post-content.zig");
const openingIndicator = @import("../records/opening-indicator.zig");
const keyValuePair = @import("../records/key-value-pair.zig");
const closingIndicator = @import("../records/closing-indicator.zig");

// CodePoint Operations
pub const CodePoint = u21;
pub const CodePoints = []const CodePoint;
pub const VarCodePoints = []CodePoint;
pub const DocumentBuffer = CodePoints;
pub const CodePointDeque = std.Deque(CodePoint);
pub const KeyHash = u64;
pub const SeenKeyMap = std.AutoHashMapUnmanaged(KeyHash, VarCodePoints);

pub const KeyHashParameters = struct {
    pub const offsetBasis: KeyHash = 0xcbf29ce484222325;
    pub const prime: KeyHash = 0x100000001b3;
};

pub const Whitespace = struct {
    pub const space: CodePoint = ' ';
    pub const tab: CodePoint = '\t';
};

pub const LineEnding = struct {
    pub const lineFeed: CodePoint = '\n';
    pub const carriageReturn: CodePoint = '\r';
};

pub const Position = struct {
    lineNumber: usize,
    columnNumber: usize,
};

pub const ContentLocation = struct {
    beginning: Position,
    end: Position,
};

pub const Cursor = struct {
    buffer: DocumentBuffer,
    position: Position,
    offset: usize,
};

pub const ZkcfgRecord = struct {
    slotChain: SlotChain.column0Slots,
    openingIndicator: ?openingIndicator.Record = null,
    keyValuePair: ?keyValuePair.Record = null,
    closingIndicator: ?closingIndicator.Record = null,

    pub fn init(currentLen: usize) ZkcfgRecord {
        return ZkcfgRecord{
            .slotChain = SlotChain.column0Slots.column0Chain(currentLen),
            .openingIndicator = null,
            .keyValuePair = null,
            .closingIndicator = null,
        };
    }
};

pub const SlotChain = struct {
    pub const document = [1]usize{0};

    pub const column0Slots = struct {
        slots: [2]usize,

        pub fn column0Chain(currentLen: usize) column0Slots {
            return column0Slots{
                .slots = SlotChain.document ++ [1]usize{currentLen + 1},
            };
        }
    };
};

pub const KeyDeque = struct {
    pub fn fromVarCodePoints(codePoints: VarCodePoints) CodePointDeque {
        return CodePointDeque{
            .buffer = codePoints,
            .head = 0,
            .len = codePoints.len,
        };
    }
};

pub const KeyEntries = std.ArrayList(decodeTypes.Bytes);

pub const KeyList = struct {
    slots: std.ArrayList(reconciled.Slot),
    entries: KeyEntries,

    pub fn init(record: reconciled.ZkcfgRecord) KeyList {
        return KeyList{
            .slots = record.slots,
            .entries = KeyEntries.empty,
        };
    }
};

pub const LeadingWhitespaceRecordDeque = std.Deque(leadingWhitespace.Record);

pub const LeadingWhitespaceDeque = struct {
    pub fn fromFrontmatter(
        recognizedFrontmatter: frontmatter.Record,
    ) LeadingWhitespaceRecordDeque {
        return LeadingWhitespaceRecordDeque{
            .buffer = recognizedFrontmatter.leadingWhitespace.items,
            .head = 0,
            .len = recognizedFrontmatter.leadingWhitespace.items.len,
        };
    }
};

pub const LineEndingRecordDeque = std.Deque(lineEnding.Record);

pub const LineEndingDeque = struct {
    pub fn fromFrontmatter(
        recognizedFrontmatter: frontmatter.Record,
    ) LineEndingRecordDeque {
        return LineEndingRecordDeque{
            .buffer = recognizedFrontmatter.lineEndings.items,
            .head = 0,
            .len = recognizedFrontmatter.lineEndings.items.len,
        };
    }
};

pub const PrecedingLineEndingRecordDeque = std.Deque(precedingLineEnding.Record);

pub const PrecedingLineEndingDeque = struct {
    pub fn fromFrontmatter(
        recognizedFrontmatter: frontmatter.Record,
    ) PrecedingLineEndingRecordDeque {
        return PrecedingLineEndingRecordDeque{
            .buffer = recognizedFrontmatter.precedingLineEndings.items,
            .head = 0,
            .len = recognizedFrontmatter.precedingLineEndings.items.len,
        };
    }
};

pub const PrecedingContentRecordDeque = std.Deque(precedingContent.Record);

pub const PrecedingContentDeque = struct {
    pub fn fromFrontmatter(
        recognizedFrontmatter: frontmatter.Record,
    ) PrecedingContentRecordDeque {
        return PrecedingContentRecordDeque{
            .buffer = recognizedFrontmatter.precedingContent.items,
            .head = 0,
            .len = recognizedFrontmatter.precedingContent.items.len,
        };
    }
};

pub const PostLineEndingRecordDeque = std.Deque(postLineEnding.Record);

pub const PostLineEndingDeque = struct {
    pub fn fromFrontmatter(
        recognizedFrontmatter: frontmatter.Record,
    ) PostLineEndingRecordDeque {
        return PostLineEndingRecordDeque{
            .buffer = recognizedFrontmatter.postLineEndings.items,
            .head = 0,
            .len = recognizedFrontmatter.postLineEndings.items.len,
        };
    }
};

pub const PostContentRecordDeque = std.Deque(postContent.Record);

pub const PostContentDeque = struct {
    pub fn fromFrontmatter(
        recognizedFrontmatter: frontmatter.Record,
    ) PostContentRecordDeque {
        return PostContentRecordDeque{
            .buffer = recognizedFrontmatter.postContent.items,
            .head = 0,
            .len = recognizedFrontmatter.postContent.items.len,
        };
    }
};

pub const ZkcfgRecordDeque = std.Deque(ZkcfgRecord);

pub const SlotDeque = struct {
    pub fn fromFrontmatter(
        recognizedFrontmatter: frontmatter.Record,
    ) ZkcfgRecordDeque {
        return ZkcfgRecordDeque{
            .buffer = recognizedFrontmatter.slots.items,
            .head = 0,
            .len = recognizedFrontmatter.slots.items.len,
        };
    }
};

pub const OpeningUnexpectedContentDeque = std.Deque(openingIndicator.Record.UnexpectedContent);

pub const OpeningIndicatorUnexpectedContentDeque = struct {
    pub fn fromOpeningIndicator(
        openingIndicatorRecord: openingIndicator.Record,
    ) OpeningUnexpectedContentDeque {
        return OpeningUnexpectedContentDeque{
            .buffer = openingIndicatorRecord.unexpectedContent.items,
            .head = 0,
            .len = openingIndicatorRecord.unexpectedContent.items.len,
        };
    }
};

pub const OpeningUnexpectedContentPositionDeque = std.Deque(openingIndicator.Record.UnexpectedContentPosition);

pub const OpeningIndicatorUnexpectedContentPositionDeque = struct {
    pub fn fromOpeningIndicator(
        openingIndicatorRecord: openingIndicator.Record,
    ) OpeningUnexpectedContentPositionDeque {
        return OpeningUnexpectedContentPositionDeque{
            .buffer = openingIndicatorRecord.unexpectedContentPosition.items,
            .head = 0,
            .len = openingIndicatorRecord.unexpectedContentPosition.items.len,
        };
    }
};

pub const ClosingUnexpectedContentDeque = std.Deque(closingIndicator.Record.UnexpectedContent);

pub const ClosingIndicatorUnexpectedContentDeque = struct {
    pub fn fromClosingIndicator(
        closingIndicatorRecord: closingIndicator.Record,
    ) ClosingUnexpectedContentDeque {
        return ClosingUnexpectedContentDeque{
            .buffer = closingIndicatorRecord.unexpectedContent.items,
            .head = 0,
            .len = closingIndicatorRecord.unexpectedContent.items.len,
        };
    }
};

pub const ClosingUnexpectedContentPositionDeque = std.Deque(closingIndicator.Record.UnexpectedContentPosition);

pub const ClosingIndicatorUnexpectedContentPositionDeque = struct {
    pub fn fromClosingIndicator(
        closingIndicatorRecord: closingIndicator.Record,
    ) ClosingUnexpectedContentPositionDeque {
        return ClosingUnexpectedContentPositionDeque{
            .buffer = closingIndicatorRecord.unexpectedContentPosition.items,
            .head = 0,
            .len = closingIndicatorRecord.unexpectedContentPosition.items.len,
        };
    }
};
