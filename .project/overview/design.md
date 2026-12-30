# zkcfg - Design

## System Overview

`zkcfg` is a Zig library for reading and writing `.zk` configuration files. A
valid `.zk` file contains one frontmatter block fence delimited by an opening
indicator (`===`), one or more `key: value` lines, and a closing indicator
(`===`), as defined by the `zkcfg` grammar.

The library reads `.zk` files through a lossless decode-and-parse pipeline into
structured records and writes those records back through a symmetric
serialize-and-encode pipeline in the original encoding.

## Design Goals

1. **Decoding:** Convert raw UTF-8, UTF-16, or UTF-32 bytes of unknown encoding
   into Unicode code points while preserving the byte-order mark (BOM),
   encoding faults, and trailing bytes.
2. **Parsing:** Read decoded code points using the `zkcfg` grammar into
   structured records and alarms without dropping any content.
3. **Serialization:** Write structured records back into Unicode code points
   without loss.
4. **Encoding:** Convert Unicode code points back into raw bytes in the
   original encoding, reversing decoding losslessly.

## Design Principles

- **Codepoint Buffer:** Decode a source file into a single codepoint (u21)
  buffer.
- **Sequential scanning:** Read code points strictly forward, one at a time,
  through a cursor with no lookahead and no backtracking.
- **Single cursor only:** Use one cursor to read the full buffer start to
  finish, passing it to each recognition function. Never nest cursor calls
  inside another cursor call. The cursor is the only var and index exception
  such that the cursor can contain an offset.
- **Independent recognizers:** Keep each grammar construct isolated in its own
  recognizer without cross-construct coupling.
- **Read, do not interpret:** Separate language recognition from application
  meaning. Keep recognized content as raw Unicode code points.
- **Lossless preservation:** Retain all content, whitespace, line endings,
  alarms, and encoding metadata across the entire file instead of discarding
  data or aborting early.
- **Symmetric stages:** Mirror the read path in the write path so serialization
  reverses parsing and encoding reverses decoding.
- **Simple, zero-dependency Zig:** Depend only on the Zig standard library,
  favoring only explicit, non-verbose Zig code.

## Architecture Approach

`zkcfg` uses a four-stage linear pipeline with a read path and a mirror write
path. Each stage takes an explicit value from the previous stage and hands its
output to the next.

Code is organized by responsibility:

- `src/types/` — Shared domain types, grammar syntax, rules, and alarm
  definitions.
- `src/records/` — Structured records produced by parsing and consumed by
  serialization.
- `src/decode/` — Three-stage byte-to-code-point decoder.
- `src/parser/` — Cursor primitives, independent construct recognizers,
  document scanner, and alarm collector.
- `src/utils/` — Reconciliation merging split parser lists into document order.
- `src/serialize/` — Record-to-code-point serializer.
- `src/encode/` — Three-stage code-point-to-byte encoder mirroring
  `src/decode/`.

## Major Features

### Decoding

Converts raw input bytes of unknown encoding into a single codepoint (`u21`)
buffer while recording encoding metadata and faults.

1. **Encoding identity:** Inspects the BOM to identify UTF-32 LE, UTF-32 BE,
   UTF-16 LE, UTF-16 BE, or UTF-8 (default when no BOM is present).
2. **Unit framing:** Groups raw bytes into native code units for the detected
   encoding and retains any incomplete trailing bytes.
3. **Code-point decoding:** Decodes code units into Unicode code points in a
   single buffer and records encoding faults without halting.

The detected BOM is preserved so the write path can restore the original
encoding.

### Parsing

Scans the decoded codepoint buffer sequentially from start to end using one
cursor to produce structured records and alarms.

- **Single cursor:** One cursor moves forward over the entire buffer from start
  to finish, passed directly to each recognition function with no lookahead.
- **Independent recognizers:** Leading whitespace, line endings, opening
  indicator, key-value pairs, and closing indicator are each recognized on
  their own.
- **Document scanner and alarm collection:** Coordinates the recognition
  functions in order, records document-level alarms, and gathers all alarms
  into one list.

### Reconciliation

Merges the grouped parser output into one document-ordered sequence before
serialization.

Each list inside `frontmatter.Record` is already in observed order, but
recognized content is split across seven separate lists (`leadingWhitespace`,
`lineEndings`, `precedingLineEndings`, `precedingContent`, `postLineEndings`,
`postContent`, and `slots`). Inside `openingIndicator.Record` and
`closingIndicator.Record`, `unexpectedContent` is also stored separately from
`first`, `second`, and `third`.

Reconciliation merges those lists linearly by `(lineNumber, columnNumber)` and
interleaves indicator characters by position. No sorting is needed.

#### Input Shape (After Parsing)

```text
Slot 0 — frontmatter.Result (produced by decode + scan)
├── byteOrderMark: ?decodeTypes.Bytes
├── utf8Faults: decodeTypes.ByteDeque
├── utf16Faults: decodeTypes.WordDeque
├── utf32Faults: decodeTypes.PackedDwordDeque
├── trailingBytes: ?decodeTypes.ByteDeque
├── faultReplacementOrigins: decodeTypes.FaultReplacementOriginDeque
└── frontmatter: frontmatter.Record (produced by zkSourceScan)
    ├── bufferStart: Position
    ├── bufferEnd: Position
    ├── leadingWhitespace: std.ArrayList(leadingWhitespace.Record)
    │   ├── spacePosition: ?Position
    │   ├── space: ?CodePoint
    │   ├── tabPosition: ?Position
    │   ├── tab: ?CodePoint
    │   └── alarms0001: std.ArrayList(Alarm0001)
    │       └── alarmPosition: Position
    ├── lineEndings: std.ArrayList(lineEnding.Record)
    │   ├── carriageReturnPosition: ?Position
    │   ├── carriageReturn: ?CodePoint
    │   ├── lineFeedPosition: ?Position
    │   └── lineFeed: ?CodePoint
    ├── precedingLineEndings: std.ArrayList(precedingLineEnding.Record)
    │   ├── carriageReturnPosition: ?Position
    │   ├── carriageReturn: ?CodePoint
    │   ├── lineFeedPosition: ?Position
    │   ├── lineFeed: ?CodePoint
    │   └── alarms0012: std.ArrayList(Alarm0012)
    │       └── alarmPosition: Position
    ├── precedingContent: std.ArrayList(precedingContent.Record)
    │   ├── precedingContentPosition: ?Position
    │   ├── precedingContent: ?CodePoint
    │   └── alarms0011: std.ArrayList(Alarm0011)
    │       └── alarmPosition: Position
    ├── postLineEndings: std.ArrayList(postLineEnding.Record)
    │   ├── carriageReturnPosition: ?Position
    │   ├── carriageReturn: ?CodePoint
    │   ├── lineFeedPosition: ?Position
    │   ├── lineFeed: ?CodePoint
    │   └── alarms0020: std.ArrayList(Alarm0020)
    │       └── alarmPosition: Position
    ├── postContent: std.ArrayList(postContent.Record)
    │   ├── postContentPosition: ?Position
    │   ├── postContent: ?CodePoint
    │   └── alarms0020: std.ArrayList(Alarm0020)
    │       └── alarmPosition: Position
    ├── alarms0013: std.ArrayList(Alarm0013)
    │   └── alarmPosition: Position
    ├── alarms0016: std.ArrayList(Alarm0016)
    │   └── alarmPosition: Position
    ├── alarms0017: std.ArrayList(Alarm0017)
    │   └── alarmLocation: ContentLocation
    ├── alarms0024: std.ArrayList(Alarm0024)
    │   └── alarmPosition: Position
    ├── alarms0030: std.ArrayList(Alarm0030)
    │   └── alarmPosition: Position
    ├── alarms: alarmRecord.List (std.ArrayList(alarmRecord.Record))
    │   ├── id: usize
    │   ├── location: ContentLocation
    │   ├── condition: []const u8
    │   └── cause: []const u8
    └── slots: std.ArrayList(ZkcfgRecord)
        │
        ├── Slot 0.1 — ZkcfgRecord
        │   ├── slotChain: column0Slots (slots: [0, 1])
        │   └── openingIndicator: ?openingIndicator.Record
        │       ├── openingIndicatorFirstPosition: ?Position
        │       ├── openingIndicatorFirst: ?CodePoint
        │       ├── openingIndicatorSecondPosition: ?Position
        │       ├── openingIndicatorSecond: ?CodePoint
        │       ├── openingIndicatorThirdPosition: ?Position
        │       ├── openingIndicatorThird: ?CodePoint
        │       ├── unexpectedContentPosition: std.ArrayList(...)
        │       │   └── unexpectedContentPosition: Position
        │       ├── unexpectedContent: std.ArrayList(...)
        │       │   └── unexpectedContent: CodePoint
        │       ├── alarms0021: std.ArrayList(Alarm0021)
        │       │   └── alarmPosition: Position
        │       ├── alarms0022: std.ArrayList(Alarm0022)
        │       │   └── alarmPosition: Position
        │       ├── alarms0023: std.ArrayList(Alarm0023)
        │       │   └── alarmPosition: Position
        │       └── alarms0027: std.ArrayList(Alarm0027)
        │           └── alarmPosition: Position
        │
        ├── Slot 0.2 — ZkcfgRecord
        │   ├── slotChain: column0Slots (slots: [0, 2])
        │   └── keyValuePair: ?keyValuePair.Record
        │       ├── keyValuePairLocation: ContentLocation
        │       ├── keyLocation: ContentLocation
        │       ├── key: std.ArrayList(CodePoint)
        │       ├── firstColonPosition: ?Position
        │       ├── colonPosition: Position
        │       ├── colon: ?CodePoint
        │       ├── spacePosition: Position
        │       ├── space: ?CodePoint
        │       ├── valueLocation: ContentLocation
        │       ├── value: std.ArrayList(CodePoint)
        │       ├── alarms0025: std.ArrayList(Alarm0025)
        │       │   └── alarmPosition: Position
        │       ├── alarms0026: std.ArrayList(Alarm0026)
        │       │   └── alarmPosition: Position
        │       └── alarms0029: std.ArrayList(Alarm0029)
        │           └── alarmPosition: Position
        │
        └── Slot 0.3 — ZkcfgRecord
            ├── slotChain: column0Slots (slots: [0, 3])
            └── closingIndicator: ?closingIndicator.Record
                ├── closingIndicatorFirstPosition: ?Position
                ├── closingIndicatorFirst: ?CodePoint
                ├── closingIndicatorSecondPosition: ?Position
                ├── closingIndicatorSecond: ?CodePoint
                ├── closingIndicatorThirdPosition: ?Position
                ├── closingIndicatorThird: ?CodePoint
                ├── unexpectedContentPosition: std.ArrayList(...)
                │   └── unexpectedContentPosition: Position
                ├── unexpectedContent: std.ArrayList(...)
                │   └── unexpectedContent: CodePoint
                ├── alarms0018: std.ArrayList(Alarm0018)
                │   └── alarmPosition: Position
                ├── alarms0019: std.ArrayList(Alarm0019)
                │   └── alarmPosition: Position
                ├── alarms0020: std.ArrayList(Alarm0020)
                │   └── alarmPosition: Position
                └── alarms0028: std.ArrayList(Alarm0028)
                    └── alarmPosition: Position
```

#### Output Shape (After Reconciliation)

One ordered list (`slots`) replaces the seven split lists. Slots appear in
exact document order. In `reconciled.OpeningIndicator` and
`reconciled.ClosingIndicator`, `unexpectedContent` is placed after `first`,
`second`, or `third` by position. In `keyValuePair`, `colon` and `space` are
included only when non-null.

```text
reconciled.ZkcfgRecord (produced by parseSource / reconcileZkcfgRecord)
├── bufferStart: Position
├── bufferEnd: Position
├── byteOrderMark: ?decodeTypes.Bytes
├── utf8Faults: decodeTypes.ByteDeque
├── utf16Faults: decodeTypes.WordDeque
├── utf32Faults: decodeTypes.PackedDwordDeque
├── trailingBytes: ?decodeTypes.ByteDeque
├── faultReplacementOrigins: decodeTypes.FaultReplacementOriginDeque
├── alarms: alarmRecord.List
└── slots: std.ArrayList(reconciled.Slot)
    │
    ├── Slot — leadingWhitespace (at Position)
    │   └── leadingWhitespace.Record
    │
    ├── Slot — precedingContent (at Position)
    │   └── precedingContent.Record
    │
    ├── Slot — precedingLineEnding (at Position)
    │   └── precedingLineEnding.Record
    │
    ├── Slot — openingIndicator (Slot 0.1, reconciled.OpeningIndicator)
    │   ├── slotChain: column0Slots
    │   ├── openingIndicatorFirst: ?CodePoint
    │   ├── unexpectedContentAfterFirst: std.ArrayList(UnexpectedContent)
    │   ├── openingIndicatorSecond: ?CodePoint
    │   ├── unexpectedContentAfterSecond: std.ArrayList(UnexpectedContent)
    │   ├── openingIndicatorThird: ?CodePoint
    │   └── unexpectedContentAfterThird: std.ArrayList(UnexpectedContent)
    │
    ├── Slot — lineEnding (at Position)
    │   └── lineEnding.Record
    │
    ├── Slot — keyValuePair (Slot 0.2, keyValuePair.Record)
    │   ├── key: std.ArrayList(CodePoint)
    │   ├── colon: ?CodePoint (only when present)
    │   ├── space: ?CodePoint (only when present)
    │   └── value: std.ArrayList(CodePoint)
    │
    ├── Slot — closingIndicator (Slot 0.3, reconciled.ClosingIndicator)
    │   ├── slotChain: column0Slots
    │   ├── closingIndicatorFirst: ?CodePoint
    │   ├── unexpectedContentAfterFirst: std.ArrayList(UnexpectedContent)
    │   ├── closingIndicatorSecond: ?CodePoint
    │   ├── unexpectedContentAfterSecond: std.ArrayList(UnexpectedContent)
    │   ├── closingIndicatorThird: ?CodePoint
    │   └── unexpectedContentAfterThird: std.ArrayList(UnexpectedContent)
    │
    ├── Slot — postContent (at Position)
    │   └── postContent.Record
    │
    └── Slot — postLineEnding (at Position)
        └── postLineEnding.Record
```

### Serialization

Reverses parsing losslessly by converting `reconciled.ZkcfgRecord` into a
single codepoint (`u21`) buffer.

- Walks `slots` in order across valid and malformed documents.
- Emits leading whitespace, indicators, keys, separators, values, extra
  content, and line endings without loss.

### Encoding

Reverses decoding by converting a codepoint (`u21`) buffer back into raw bytes.

1. **Code-point encoding:** Encodes each code point into native code units for
   the target encoding.
2. **Byte ordering:** Writes code units as bytes in the target endianness.
3. **BOM emission:** Prepends the original BOM when one was present or
   requested.

Using the BOM identity saved during decoding restores the file's original
encoding on write.

## Data Flow

```text
Read Path (parseSource)
  File Bytes
    -> [Decoding: BOM Detection -> Unit Framing -> Code-Point Decoding]
    -> Codepoint Buffer (+ BOM, faults, trailing bytes, faultReplacementOrigins)
    -> [Parsing: Single Cursor + Independent Recognizers + Alarm Collector]
    -> Parsed Records (+ alarms, BOM, faults, trailing bytes, origins)
    -> [Reconciliation: Merge 7 Lists + Group Indicator Unexpected Content]
    -> Reconciled ZkcfgRecord

Write Path (writeSource)
  Reconciled ZkcfgRecord (+ original BOM / target encoding, origins)
    -> [Serialization: Emit Code Points in Order]
    -> Codepoint Buffer (+ BOM, faultReplacementOrigins)
    -> [Encoding: Code-Point Encoding -> Byte Ordering -> BOM Emission]
    -> Raw Bytes -> File on Disk
```

1. `parseSource` reads a file and runs decoding, scanning, and reconciliation,
   returning a document-ordered `reconciled.ZkcfgRecord` with unified alarms,
   BOM identity, encoding faults, trailing bytes, and fault replacement origins.
2. `writeSource` serializes a `reconciled.ZkcfgRecord` back into a codepoint
   buffer, encodes it into raw bytes in the original (or updated) encoding using
   the saved BOM and fault origins, and writes the bytes to disk.
