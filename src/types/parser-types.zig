const std = @import("std");
const openingIndicator = @import("../records/opening-indicator.zig");
const keyValuePair = @import("../records/key-value-pair.zig");
const closingIndicator = @import("../records/closing-indicator.zig");

// CodePoint Operations
pub const CodePoint = u21;
pub const CodePoints = []const CodePoint;
pub const VarCodePoints = []CodePoint;
pub const DocumentBuffer = CodePoints;
pub const CodePointDeque = std.Deque(CodePoint);

pub const KeyDeque = struct {
    pub fn fromVarCodePoints(codePoints: VarCodePoints) CodePointDeque {
        return CodePointDeque{
            .buffer = codePoints,
            .head = 0,
            .len = codePoints.len,
        };
    }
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
