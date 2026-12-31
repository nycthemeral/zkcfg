# zkcfg Grammar

`zkcfg` is a Zig configuration library that uses the identical frontmatter
subset of the `zukai` deterministic markup language. `zkcfg` uses the same
identical `.zk` file extension as `zukai` and the identical frontmatter
syntax, spec, and alarms.

 A valid `zkcfg` .zk configuration file consists of exactly one frontmatter
 block fence, with no content supported outside of it.

## Block Fences

A block fence is a structural construct that delimits a multi-line region
between opening and closing indicators, giving its contents their own
independent syntax. Zukai has five block fence types: frontmatter, comment,
math, flow, and code. `zkcfg` only uses the frontmatter block fence.

Syntax           | Meaning
-----------------+------------------------------
===       : ===  | frontmatter

## Frontmatter

Frontmatter uses a unique identifier and its definition to define configuration
information. This pairing is formally known as a key-value pair, where the key
is the identifier and the value is the definition of the information associated
with it. Every nonblank frontmatter line is a key-value pair; any nonblank line
that is not a key-value pair is malformed frontmatter.

Syntax            | Meaning
------------------+-----------------------------
key:[space]value  | frontmatter per line

Values are deliberately non-empty content and the syntax does not impose types.
All values are strings at the syntax level. Interpretation belongs to the
application consuming the configuration.

## Grammar Notation

```text
=           expresses the syntax of one construct
;           ends the expression
|           alternatives
,           followed by
[ ... ]     optional: zero or one occurrence
{ ... }     repetition: zero or more occurrences
( ... )     grouping
"..."       an indicator, keyword, or symbol written exactly as shown,
            case-sensitive
? ... ?     syntax described in prose
(* ... *)   a grammar comment; not part of any form
```

## Frontmatter Block Fence Grammar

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

No key identifier repeats within one frontmatter block fence. Any nonblank
frontmatter line other than a key-value pair is malformed frontmatter.

## Frontmatter Alarms

### ALARM-0001

- **Alarm Type:** Document Lines
- **Alarm Condition:** Document line not beginning at column 0
- **Alarm Cause:** A document line begins with one or more space or tab
  characters.

### ALARM-0011

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Frontmatter block fence not beginning on the first line
  of a document
- **Alarm Cause:** Document content precedes a frontmatter block fence.

### ALARM-0012

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Frontmatter block fence preceded by blank line at start
  of document
- **Alarm Cause:** A blank line precedes a frontmatter block fence at the start
  of a document.

### ALARM-0013

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** More than one frontmatter block fence per document
- **Alarm Cause:** Multiple frontmatter block fences appear in a document.

### ALARM-0016

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Empty frontmatter block fence with zero interior lines
- **Alarm Cause:** The closing fence indicator immediately follows the opening
  fence indicator line.

### ALARM-0017

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Empty frontmatter block fence containing only blank lines
- **Alarm Cause:** A frontmatter block fence contains only blank lines between
  its fence indicators.

### ALARM-0018

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Space within or following closing frontmatter block fence
- **Alarm Cause:** One or more space characters appear within or after the
  closing fence indicator.

### ALARM-0019

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Tab within or following closing frontmatter block fence
- **Alarm Cause:** One or more tab characters appear within or after the closing
  fence indicator.

### ALARM-0020

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Content within closing frontmatter block fence, or
  content or blank line following it
- **Alarm Cause:** Characters appear within or after the closing fence
  indicator, or line endings follow it.

### ALARM-0021

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Space within or following opening frontmatter block fence
- **Alarm Cause:** One or more space characters appear within or after the
  opening fence indicator.

### ALARM-0022

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Tab within or following opening frontmatter block fence
- **Alarm Cause:** One or more tab characters appear within or after the opening
  fence indicator.

### ALARM-0023

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Content within or following opening frontmatter block
  fence
- **Alarm Cause:** Content characters appear within or after the opening fence
  indicator.

### ALARM-0024

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Unclosed frontmatter block fence at end of document
- **Alarm Cause:** The document reaches end of file before the frontmatter block
  fence is closed.

### ALARM-0025

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Frontmatter line missing separator
- **Alarm Cause:** A nonblank line inside frontmatter contains no colon followed
  by a space.

### ALARM-0026

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Frontmatter empty key identifier
- **Alarm Cause:** A colon followed by a space appears with no preceding key
  identifier content.

### ALARM-0027

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Incomplete opening frontmatter block fence indicator
- **Alarm Cause:** An opening fence indicator contains fewer than three '='
  characters.

### ALARM-0028

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Incomplete closing frontmatter block fence indicator
- **Alarm Cause:** A closing fence indicator contains fewer than three '='
  characters.

### ALARM-0029

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** Frontmatter with an empty value
- **Alarm Cause:** A frontmatter key-value pair contains no value content after
  the colon and space.

### ALARM-0030

- **Alarm Type:** Frontmatter Block Fences
- **Alarm Condition:** More than one key with the same identifier per
  frontmatter block fence
- **Alarm Cause:** More than one key shares the same identifier within the same
  frontmatter block.
