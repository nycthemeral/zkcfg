# zkcfg

`zkcfg` is a formalized configuration language, decoder, parser, serializer, and
encoder that uses a simple key-value syntax and the `.zk` file extension.

**Requirements:**

- Zig 0.17.1 or newer.
- No third-party dependencies.

## License

Licensed under the [MIT License](LICENSE).

## Features

- **Minimal syntax:** A configuration consists of an opening fence, key-value
  pairs, and a closing fence.
- **Flexible keys:** Key content can be any string up to the key-value
  separator.
- **Raw values:** Everything following the required separator is preserved
  exactly as written.
- **No implicit typing:** Keys and values are returned as raw Unicode text.
- **Duplicate reporting:** Duplicate keys are prohibited and reported as
  alarms, while every occurrence is still retained in source order.
- **Fault-tolerant parsing:** Parsing continues after structural violations,
  collecting alarms throughout the document.
- **Comprehensive alarm reporting:** Every structural violation is reported in
  a unified alarm list with its ID, source location, condition, and cause.
- **Detailed source positions:** Recognized elements and alarms retain their
  source locations.
- **Unicode-aware round-trips:** Decodes and re-encodes UTF-8, UTF-16, and
  UTF-32 losslessly, preserving BOMs, encoding faults, and trailing bytes.
- **Zero third-party dependencies.**

## Syntax

| Syntax             | Meaning                  |
| ------------------ | ------------------------ |
| `===`              | opening indicator        |
| `key:[space]value` | key value entry per line |
| `===`              | closing indicator        |

It uses a minimal frontmatter-style syntax, with no comments, quoting rules,
escape sequences, or built-in value types.

The parser focuses on accurately recognizing structure, preserving source
content, and reporting every detected issue without prematurely terminating
parsing.

### Key-Value Pairs

A key-value pair consists of:

1. A key.
2. A colon (`:`) separator.
3. Exactly one required space following the separator.
4. The value, consisting of everything remaining on that line.

The parser recognizes key content verbatim until it encounters the separator,
except that a line beginning with `=` is recognized as a closing indicator.

### Values

Values are entirely uninterpreted.

Once the separator and its required space have been recognized, everything
remaining on the line belongs to the value.

This includes:

- Additional spaces at the beginning or end.
- Additional colons.
- Equals signs.
- Hashtags.
- Tabs.
- Unicode characters and emojis.

Values are not trimmed, normalized, unquoted, or converted into other types.
All values are returned as raw text. The consuming application determines
whether and how to interpret them.

### Duplicate Keys

Duplicate keys are prohibited (`ALARM-0030`).

Because the parser is fault-tolerant, every occurrence is still retained in its
original source order without discarding, overwriting, or merging entries.

This allows applications to inspect every duplicate and decide how to handle
them.

## Grammar

```ebnf
fenced block      = opening indicator, newline,
                    { newline }, entry, { entry | newline },
                    closing indicator ;

opening indicator = "===" ;
newline           = cr, lf | lf | cr ;
cr                = ? carriage return (U+000D) ? ;
lf                = ? line feed (U+000A) ? ;

entry             = key, ":", space, value, newline ;
key               = ? non-empty text not starting with "=", space, or tab,
                      and without ": " or newline ? ;
space             = " " ;
value             = ? non-empty text without newline ? ;

closing indicator = "===" ;
```

## Parsing and Fault Tolerance

zkcfg does not stop parsing when it encounters an error.

Instead, it scans the entire available document, records detected violations,
and collects them into a unified alarm list.

This allows applications to inspect both the successfully recognized content
and every issue discovered during parsing.

### Partial Results

Parsing failures do not automatically invalidate previously recognized content.

For example, if a document reaches the end of the file without a closing fence,
zkcfg records the unclosed-fence alarm while retaining the opening fence and
every successfully parsed key-value pair.

Similarly, duplicate-key alarms do not prevent duplicate entries from being
returned.

### Blank Lines

Blank-line handling depends on their position:

- **Before the opening fence:** The parser skips blank lines while searching
  for the opening fence but reports that the frontmatter did not begin on the
  first line.
- **Inside the frontmatter:** Truly blank lines are ignored. A block containing
  only blank lines is reported as empty.
- **After the closing fence:** Any line ending or blank line emits
  `ALARM-0020` (content or line ending following the closing fence).

Whitespace-only lines containing spaces or tabs are subject to the
leading-whitespace validation rules.

## Data Preservation

zkcfg deliberately separates structural recognition from application-level
interpretation.

It does not attempt to determine whether a value represents:

- An integer or decimal.
- A boolean.
- A date or timestamp.
- A color.
- A list or collection.
- An expression.
- An arbitrary string.

Every recognized key and value is returned as raw decoded Unicode content.

No automatic type conversion, quote removal, escape processing, or value
normalization occurs.

## Encoding and Decoding

The parsing entry points handle decoding the source bytes.

Supported encodings include:

- UTF-8
- UTF-16
- UTF-32

Decoding results include information about:

- Detected byte-order marks (BOMs).
- Encoding faults encountered during decoding.
- Incomplete trailing byte sequences.

Decoding information is returned alongside the parsed frontmatter and its
diagnostics.

## API Overview

The public root module exposes file and memory entry points:

- `parseSourceFile(allocator, io, filePath)` returning
  `!zkcfg.reconciled.ZkcfgRecord` — reads, decodes, parses, and reconciles a
  `.zk` file into a document-ordered `ZkcfgRecord` containing `slots` (with
  per-slot `faultReplacementOrigins`), unified `alarms`, and BOM identity.
- `writeSourceFile(allocator, io, filePath, record)` returning
  `!zkcfg.encodeTypes.RebuiltSource` — serializes and encodes a `ZkcfgRecord`
  back into its original (or updated) encoding and writes the resulting bytes
  to `filePath`, creating the file or truncating and overwriting it if it
  exists.
- `createSourceFile(allocator, io, filePath, record)` returning
  `!zkcfg.encodeTypes.RebuiltSource` — serializes and encodes a `ZkcfgRecord`
  and writes the resulting bytes to a new file at `filePath` exclusively,
  failing with `error.PathAlreadyExists` if the file already exists.
- `parseSourceMem(allocator, sourceBytes)` returning
  `!zkcfg.reconciled.ZkcfgRecord` — decodes, parses, and reconciles in-memory
  source bytes (`zkcfg.decodeTypes.Bytes`) into a `ZkcfgRecord`.
- `writeSourceMem(allocator, record)` returning
  `!zkcfg.encodeTypes.RebuiltSource` — serializes and encodes a `ZkcfgRecord`
  into in-memory bytes without touching the filesystem.
- `createKeyValuePair(allocator, key, value)` returning
  `!zkcfg.reconciled.ZkcfgRecord` — validates `key` and `value` and builds a
  new canonical fenced `ZkcfgRecord` (`===\nkey: value\n===`) while preserving
  UTF-8 fault bytes.
- `listKeys(allocator, record)` returning `!zkcfg.parserTypes.KeyEntries` —
  returns all recognized keys in `record` in source order as UTF-8 bytes
  (preserving raw invalid UTF-8 fault bytes and emitting `U+FFFD` for UTF-16 or
  UTF-32 faults). Duplicate keys and empty keys with a colon-space separator
  are retained; lines missing a colon-space separator are skipped.
- `validateEncoding(record)` returning
  `zkcfg.reconciled.EncodingFaultError!zkcfg.reconciled.ZkcfgRecord` — returns
  `record` when it has no encoding faults, or rejects the first fault with
  `Utf8Fault`, `Utf16Fault`, `Utf32Fault`, or `TrailingBytes` (genuine `U+FFFD`
  code points pass).
- `listEncodingFaults(allocator, record)` returning
  `!zkcfg.reconciled.EncodingFaultEntries` — returns all encoding faults and
  incomplete trailing byte sequences in `record` in document order with their
  slot position and raw fault payload, skipping genuine `U+FFFD` code points.
- `getKeyValuePair(allocator, record, key)` returning
  `!?zkcfg.decodeTypes.Bytes` — looks up the first matching `key` in `record`
  and returns its value as UTF-8 bytes (preserving raw invalid UTF-8 fault
  bytes and emitting `U+FFFD` for UTF-16 or UTF-32 faults), or `null` when
  missing.
- `replaceKeyValuePair(allocator, record, key, value)` returning
  `!zkcfg.reconciled.ZkcfgRecord` — validates `value`, replaces every matching
  key's value, and re-parses the rebuilt document so alarms, positions,
  `bufferEnd`, and fault origins are refreshed while preserving encoding
  metadata and other slots.
- `appendKeyValuePair(allocator, record, key, value)` returning
  `!zkcfg.reconciled.ZkcfgRecord` — validates `key` and `value`, replaces every
  matching occurrence of `key` if present, inserts before the closing indicator
  (or its leading whitespace), appends at EOF on an unclosed block, or creates
  a fenced block when none exists, then re-parses the rebuilt document to
  refresh alarms, positions, `bufferEnd`, and fault origins.

`createKeyValuePair`, `replaceKeyValuePair`, and `appendKeyValuePair` validate
inputs and return `zkcfg.reconciled.KeyValuePairError` when rejected:

- `EmptyKey` — key is empty.
- `KeyStartsWithLeadingWhitespace` — key begins with a space or tab.
- `KeyStartsWithClosingIndicator` — key begins with `=`.
- `KeyContainsSeparator` — key contains `: `.
- `KeyContainsLineEnding` — key contains CR or LF.
- `EmptyValue` — value is empty.
- `ValueContainsLineEnding` — value contains CR or LF.

`replaceKeyValuePair` validates only `value`; `createKeyValuePair` and
`appendKeyValuePair` validate both `key` and `value`.

`validateEncoding` returns `zkcfg.reconciled.EncodingFaultError` when rejected:

- `Utf8Fault` — an invalid UTF-8 byte sequence was decoded.
- `Utf16Fault` — an unpaired UTF-16 surrogate code unit was decoded.
- `Utf32Fault` — an out-of-range or surrogate UTF-32 code unit was decoded.
- `TrailingBytes` — incomplete trailing UTF-16 or UTF-32 bytes appeared at EOF.

## Installation

zkcfg is a Zig library module intended to be consumed by other Zig projects.
It does not provide a standalone executable.

1. Fetch `zkcfg` into your `build.zig.zon`:

   ```bash
   zig fetch --save git+https://github.com/nycthemeral/zkcfg.git
   ```

2. Wire the `zkcfg` module into your `build.zig`:

   ```zig
   const zkcfg = b.dependency("zkcfg", .{
       .target = target,
       .optimize = optimize,
   });
   exe.root_module.addImport("zkcfg", zkcfg.module("zkcfg"));
   ```

## Usage

A minimal example of reading and writing a configuration file:

```zig
const std = @import("std");
const zkcfg = @import("zkcfg");

pub fn roundTripConfigFile(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: zkcfg.decodeTypes.FilePath,
) !zkcfg.encodeTypes.RebuiltSource {
    return try zkcfg.writeSourceFile(
        allocator,
        io,
        filePath,
        try zkcfg.parseSourceFile(allocator, io, filePath),
    );
}
```

Or working directly with in-memory bytes:

```zig
const std = @import("std");
const zkcfg = @import("zkcfg");

pub fn roundTripConfigBytes(
    allocator: std.mem.Allocator,
    sourceBytes: zkcfg.decodeTypes.Bytes,
) !zkcfg.encodeTypes.RebuiltSource {
    return try zkcfg.writeSourceMem(
        allocator,
        try zkcfg.parseSourceMem(allocator, sourceBytes),
    );
}
```

Listing all keys in a configuration file:

```zig
const std = @import("std");
const zkcfg = @import("zkcfg");

pub fn readConfigKeys(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: zkcfg.decodeTypes.FilePath,
) !zkcfg.parserTypes.KeyEntries {
    return try zkcfg.listKeys(
        allocator,
        try zkcfg.parseSourceFile(allocator, io, filePath),
    );
}
```

Reading a value by key:

```zig
const std = @import("std");
const zkcfg = @import("zkcfg");

pub fn readConfigValue(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: zkcfg.decodeTypes.FilePath,
    key: zkcfg.decodeTypes.Bytes,
) !?zkcfg.decodeTypes.Bytes {
    return try zkcfg.getKeyValuePair(
        allocator,
        try zkcfg.parseSourceFile(allocator, io, filePath),
        key,
    );
}
```

Replacing an existing key's value:

```zig
const std = @import("std");
const zkcfg = @import("zkcfg");

pub fn updateConfigValue(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: zkcfg.decodeTypes.FilePath,
    key: zkcfg.decodeTypes.Bytes,
    value: zkcfg.decodeTypes.Bytes,
) !zkcfg.encodeTypes.RebuiltSource {
    return try zkcfg.writeSourceFile(
        allocator,
        io,
        filePath,
        try zkcfg.replaceKeyValuePair(
            allocator,
            try zkcfg.parseSourceFile(allocator, io, filePath),
            key,
            value,
        ),
    );
}
```

Appending a key-value pair (or replacing it if the key already exists):

```zig
const std = @import("std");
const zkcfg = @import("zkcfg");

pub fn setConfigValue(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: zkcfg.decodeTypes.FilePath,
    key: zkcfg.decodeTypes.Bytes,
    value: zkcfg.decodeTypes.Bytes,
) !zkcfg.encodeTypes.RebuiltSource {
    return try zkcfg.writeSourceFile(
        allocator,
        io,
        filePath,
        try zkcfg.appendKeyValuePair(
            allocator,
            try zkcfg.parseSourceFile(allocator, io, filePath),
            key,
            value,
        ),
    );
}
```

Creating a new configuration file from scratch (fails if `filePath` exists):

```zig
const std = @import("std");
const zkcfg = @import("zkcfg");

pub fn createConfigFile(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: zkcfg.decodeTypes.FilePath,
    key: zkcfg.decodeTypes.Bytes,
    value: zkcfg.decodeTypes.Bytes,
) !zkcfg.encodeTypes.RebuiltSource {
    return try zkcfg.createSourceFile(
        allocator,
        io,
        filePath,
        try zkcfg.createKeyValuePair(allocator, key, value),
    );
}
```

Validating that a parsed file has no encoding faults:

```zig
const std = @import("std");
const zkcfg = @import("zkcfg");

pub fn loadCleanConfigFile(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: zkcfg.decodeTypes.FilePath,
) !zkcfg.reconciled.ZkcfgRecord {
    return try zkcfg.validateEncoding(
        try zkcfg.parseSourceFile(allocator, io, filePath),
    );
}
```

Inspecting all encoding faults in a parsed file:

```zig
const std = @import("std");
const zkcfg = @import("zkcfg");

pub fn readEncodingFaults(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: zkcfg.decodeTypes.FilePath,
) !zkcfg.reconciled.EncodingFaultEntries {
    return try zkcfg.listEncodingFaults(
        allocator,
        try zkcfg.parseSourceFile(allocator, io, filePath),
    );
}
```

An arena allocator is the preferred way to use `zkcfg`, since returned records
do not expose `deinit` methods and all allocations are freed with the arena.
With Zig 0.17.1+ `main(init: std.process.Init)`, pass `init.arena.allocator()`
and `init.io` directly into the entry points.

The returned `ZkcfgRecord` provides document-ordered slots (including all
key-value pairs), encoding metadata, and collected alarms. Applications can
inspect or update the record and pass it to `writeSourceFile`,
`createSourceFile`, or `writeSourceMem`. When editing a slot that contains
decoding faults, replace the slot via `reconciled.Slot.init` so stale origins
are not reused.

## Examples

See [examples.md](.project/overview/examples.md) for valid and invalid `.zk`
configuration examples and their corresponding alarms.
