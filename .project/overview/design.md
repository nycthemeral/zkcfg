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
- `src/serialize/` (planned) — Record-to-code-point serializer.
- `src/encode/` (planned) — Three-stage code-point-to-byte encoder mirroring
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

### Serialization

Reverses parsing losslessly by converting structured records back into a single
codepoint (`u21`) buffer.

- Walks the recorded structure in order across valid and malformed documents.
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
Read Path
  Raw Bytes
    -> [Decoding: BOM Detection -> Unit Framing -> Code-Point Decoding]
    -> Codepoint Buffer (+ BOM, encoding faults, trailing bytes)
    -> [Parsing: Single Cursor + Independent Recognizers + Alarm Collector]
    -> Parsed Records (+ alarms, BOM, encoding faults, trailing bytes)

Write Path
  Parsed Records (+ original BOM / target encoding)
    -> [Serialization: Lossless Record Reconstruction]
    -> Codepoint Buffer
    -> [Encoding: Code-Point Encoding -> Byte Ordering -> BOM Emission]
    -> Raw Bytes
```

1. On read, raw bytes pass through the three-stage decoder to produce a single
   codepoint buffer along with the detected BOM, encoding faults, and trailing
   bytes.
2. The sequential scanner reads the codepoint buffer from start to finish with
   a single cursor, passing it to each independent recognition function to
   build structured records and collect alarms.
3. On write, the serializer converts the structured records back into a single
   codepoint buffer without loss.
4. The encoder reverses decoding using the saved BOM identity to produce raw
   bytes in the original encoding.
