# zkcfg

`zkcfg` is a formalized configuration language, decoder and parser that uses
deliberately simple key-value format syntax, and the `.zk` file extension.

**Requirements:**

- Zig 0.17.1 or newer.
- No third-party dependencies.

## License

Licensed under the [MIT License](LICENSE).

## Features

- **Minimal syntax:** A configuration consists of an opening fence, key-value
  pairs, and a closing fence.
- **Unrestricted keys:** Key content is accepted verbatim up to the key-value
  separator.
- **Raw values:** Everything following the required separator is preserved
  exactly as written.
- **No implicit typing:** Keys and values are returned as raw Unicode text.
- **Duplicate preservation:** Duplicate keys are retained in their original
  source order.
- **Fault-tolerant parsing:** Parsing continues after structural violations,
  collecting alarms throughout the document.
- **Detailed source positions:** Recognized elements and alarms retain their
  source locations.
- **Unicode-aware decoding:** Supports UTF-8, UTF-16, and UTF-32, including BOM
  detection and encoding fault reporting.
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

The parser recognizes key content verbatim until it encounters the separator.
It does not impose character restrictions or interpret key contents.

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

Duplicate keys are permitted at the parsing level.

Every occurrence is retained in its original source order. The parser reports
duplicate-key alarms but does not discard, overwrite, or merge any entries.

This allows applications to implement their own duplicate-handling policies.

## Grammar

```ebnf
fenced block      = opening indicator, newline,
                    entry, { entry },
                    closing indicator ;

opening indicator = "===" ;
newline           = cr, lf | lf | cr ;
cr                = ? carriage return (U+000D) ? ;
lf                = ? line feed (U+000A) ? ;

entry             = key, ":", space, value, newline ;
key               = ? non-empty text without ":" or newline ? ;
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
- **After the closing fence:** Truly blank lines are ignored.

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

The file-based parsing entry point handles reading and decoding the source file.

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

The main public entry point is:

`parseSource`

It accepts:

- An allocator.
- A `std.Io` instance.
- A file path.

It returns a result containing the parsed frontmatter and decoding information.

The parsed frontmatter record includes:

- Document start and end positions.
- Leading-whitespace observations.
- An ordered collection of recognized structural elements.
- Opening and closing fence information.
- Every recognized key-value pair.
- Pair-specific validation information.
- Individual alarm collections.
- A unified collection of all alarms.

The decoder and scanner are also exposed as individual components. However,
there is currently no dedicated one-step in-memory parsing entry point.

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

A minimal example of parsing a configuration file:

```zig
const std = @import("std");
const zkcfg = @import("zkcfg");

pub fn parseConfigFile(
    allocator: std.mem.Allocator,
    io: std.Io,
    filePath: zkcfg.decodeTypes.FilePath,
) !zkcfg.frontmatterRecord.Result {
    return try zkcfg.parseSource(
        allocator,
        io,
        filePath,
    );
}
```

Not a requirement but best practice using Zig 0.17.1+
`main(init: std.process.Init)`, pass `init.arena.allocator()`
and `init.io` directly into `parseSource` or `parseConfigFile`.

The returned result provides the parsed frontmatter, recognized key-value pairs,
decoding information, and collected alarms.

Applications can then decide how to interpret the configuration data and how to
handle any reported issues.

## Valid Examples

Each example below configures the same server using a consistent key style
with zero alarms.

### Basic Config

```zk
===
name: my-app
version: 1.0
===
```

### Theme Configs

```zk
===
color.primary: #2563eb
color.secondary: #64748b
color.background: #ffffff
color.text: #171717
font.family: Inter
font.size: 16px
spacing.small: 4px
spacing.medium: 8px
spacing.large: 16px
opacity.disabled: 0.5
===
```

### Dot-Namespaced Nested Keys

```zk
===
server.port: 8080
server.debug: false
database.host: localhost
database.connection.timeout: 30
===
```

### Slash-Namespaced Keys

```zk
===
server/host: 0.0.0.0
server/port: 8443
server/workers: 4
server/timeout: 30
tls/enabled: true
tls/cert: /etc/server/cert.pem
log/level: info
===
```

### Title Case Keys

```zk
===
Server Host: 0.0.0.0
Server Port: 8443
Server Workers: 4
Server Timeout: 30
TLS Enabled: true
TLS Cert: /etc/server/cert.pem
Log Level: info
===
```

### Values With Special Characters

URLs, IPv6 addresses, Windows paths, comma-separated lists, `#` colors, quotes,
and Unicode text are preserved verbatim:

```zk
===
bind-address: ::1
public-url: https://api.example.com:8443/v1
cert-path: C:\ProgramData\server\cert.pem
allowed-ports: 80, 443, 8443
status-color: #2f80ed
server-header: "myserver/1.0"
banner: Server Ready — 本番
===
```

## Invalid Examples

### Leading Whitespace

Leading spaces or tabs emit `ALARM-0001` for each whitespace character while
still parsing both entries (`port` is indented with a tab):

```zk
===
  host: 0.0.0.0
	port: 8080
===
```

```zk
    ===
  host: 0.0.0.0
	port: 8080
 ===
``` 

### Frontmatter Not on First Line

Content before the opening indicator emits `ALARM-0011` (and `ALARM-0023` for
each preceding character):

```zk
server
===
host: 0.0.0.0
===
```

A blank line before the opening indicator emits `ALARM-0012`:

```zk

===
host: 0.0.0.0
===
```

### Multiple Frontmatter Blocks

A second fence after the closing indicator emits `ALARM-0013` (and `ALARM-0020`
for content after closing):

```zk
===
host: 0.0.0.0
===
===
```

### Empty Frontmatter Blocks

Zero interior lines emit `ALARM-0016`:

```zk
===
===
```

Only blank interior lines emit `ALARM-0017`:

```zk
===

===
```

### Trailing Characters on Fence Lines

Characters after the opening indicator emit `ALARM-0021` (space), `ALARM-0022`
(tab), or `ALARM-0023` (content):

```zk
=== server
host: 0.0.0.0
===
```

Characters after the closing indicator emit `ALARM-0018` (space), `ALARM-0019`
(tab), or `ALARM-0020` (content):

```zk
===
host: 0.0.0.0
=== end
```

### Unclosed Frontmatter Block

Reaching end of file without a closing `===` emits `ALARM-0024` while retaining
all parsed entries:

```zk
===
host: 0.0.0.0
port: 8080
```

### Malformed Key-Value Pairs

The character after `log-level:` below is a tab:

```zk
===
tls
: 0.0.0.0
port:8080
log-level:	info
host:
===
```

- `tls` — `ALARM-0025` (missing colon delimiter).
- `: 0.0.0.0` — `ALARM-0026` (empty key identifier).
- `port:8080` — `ALARM-0027` (colon missing space delimiter).
- `log-level:` followed by a tab — `ALARM-0028` (colon followed by tab).
- `host:` — `ALARM-0029` (empty value; a trailing space after `host:` emits the
  same alarm).

### Duplicate Keys

Repeating a key emits `ALARM-0030` on each repeat while retaining every entry
in source order:

```zk
===
host: 0.0.0.0
host: 127.0.0.1
===
```
