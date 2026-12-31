# zkcfg - Examples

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

Content before the opening indicator emits `ALARM-0011` for each preceding
character:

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
for the line ending following the closing indicator):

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

### Unexpected Characters on Fence Lines

Characters within or after the opening indicator emit `ALARM-0021` (space),
`ALARM-0022` (tab), or `ALARM-0023` (content):

```zk
=== server
host: 0.0.0.0
===
```

Characters within or after the closing indicator emit `ALARM-0018` (space),
`ALARM-0019` (tab), or `ALARM-0020` (content):

```zk
===
host: 0.0.0.0
=== end
```

### Unclosed Frontmatter Block

Reaching end of file without a closing `===` emits `ALARM-0024` while retaining
all parsed entries. Incomplete indicators (`=` or `==`) emit `ALARM-0027`
(opening) or `ALARM-0028` (closing):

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
log-level:	info
host:
===
```

- `tls` — `ALARM-0025` (missing separator: no colon followed by a space).
- `: 0.0.0.0` — `ALARM-0026` (empty key identifier).
- `log-level:` followed by a tab — `ALARM-0025` (missing separator).
- `host:` without a trailing space — `ALARM-0025` (missing separator).
- `host:` followed by a single space with no value — `ALARM-0029` (empty
  value).

### Duplicate Keys

Repeating a key emits `ALARM-0030` on each repeat while retaining every entry
in source order:

```zk
===
host: 0.0.0.0
host: 127.0.0.1
===
```
