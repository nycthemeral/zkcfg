# Parser AGENTS.md and Design Remediation

## Tasks

<!--
Numbering: N.0 = phase, N.M = task, N.M.K = atomic step.
Numbers are literal text (not Markdown ordered lists) so they stay stable
and never get renumbered by the renderer. Keep steps small enough to
finish in one sitting and to verify on their own.
-->

- [ ] **1.0** Signature and Type Compliance Cleanup
  - [ ] **1.1** Eliminate inline generic `std.ArrayList(...)` in parser
    signatures and locals (`AGENTS.md` Types)
    - [ ] **1.1.1** Remove `std.ArrayList(leadingWhitespace.Record)` from
      `src/parser/leading-whitespace.zig:10,16` (return recognized entries or
      use a named type from `src/records/leading-whitespace.zig`).
    - [x] **1.1.2** Remove `std.ArrayList(lineEnding.Record)` from
      `src/parser/line-ending.zig:8,18` (return a single `lineEnding.Record`
      with `cursor` so `zkcfg-parser.zig` appends directly).
  - [ ] **1.2** Remove hardcoded numeric literals and inline zero-state
    initialization from parser code files (`AGENTS.md` Types, Values and
    Mutation)
    - [ ] **1.2.1** Remove inline zero-initialized `parserTypes.Cursor{...}`
      in `src/parser/zkcfg-parser.zig:20-27` (lines 23, 24, 26 hardcode `0`).
    - [ ] **1.2.2** Audit hardcoded `0` and `1` in
      `src/parser/cursor-ops.zig:15,17,25,26` against the `design.md` cursor
      offset exception and `AGENTS.md` hardcoded-value rules.
    - [ ] **1.2.3** Remove hardcoded `columnNumber != 0` in
      `src/parser/leading-whitespace.zig:13` and `columnNumber == 0` in
      `src/parser/key-value-pair.zig:80` by comparing against
      `bufferStart.columnNumber` or a cursor/position check without standalone
      numeric `pub const`s.
- [ ] **2.0** Sequential Scanning and Recognizer Isolation
  - [ ] **2.1** Remove multi-code-point lookahead and nested cursor calls in
    `src/parser/zkcfg-parser.zig` (`design.md` Sequential scanning, Single
    cursor only)
    - [ ] **2.1.1** Remove nested `advanceCodePoint` lookahead at
      `src/parser/zkcfg-parser.zig:123-129` (empty fence `Alarm0016` check).
    - [ ] **2.1.2** Remove nested `advanceCodePoint` lookahead at
      `src/parser/zkcfg-parser.zig:140-146` (key-value-pair loop guard).
    - [ ] **2.1.3** Route frontmatter line scanning strictly forward with one
      cursor so closing indicator recognition is not duplicated in
      `zkcfg-parser.zig`, with no nested cursor calls anywhere in `src/parser/`.
  - [ ] **2.2** Decouple closing indicator from opening indicator and fix
    closing boundary behavior (`design.md` Independent recognizers)
    - [ ] **2.2.1** Remove `openingIndicator.first` check from
      `src/parser/closing-indicator.zig:162` and move multi-fence
      `Alarm0013` detection to document scanning in `zkcfg-parser.zig`.
    - [ ] **2.2.2** Reconcile `src/parser/closing-indicator.zig` line-boundary
      scanning with the 9 failing tests in
      `tests/closing-indicator-boundary-test.zig`.
    - [ ] **2.2.3** Stop emitting `Alarm0018`, `Alarm0019`, and `Alarm0020`
      when no closing indicator was recognized, and align `opening-indicator`
      alarm emission (`Alarm0021`-`0023`) with `zkcfg-grammar.md`.
  - [ ] **2.3** Complete key-value pair grammar alarm coverage (`design.md`
    Parsing, `zkcfg-grammar.md`)
    - [ ] **2.3.1** Emit `Alarm0027` in `src/parser/key-value-pair.zig` when
      a colon delimiter is followed by a non-space, non-tab character.
    - [ ] **2.3.2** Emit `Alarm0028` in `src/parser/key-value-pair.zig` when
      a colon delimiter is followed by a tab character.
    - [ ] **2.3.3** Reserve `Alarm0025` for nonblank frontmatter lines that
      contain no colon delimiter.
- [ ] **3.0** Counts, Local Copies, and `var` Compliance
  - [ ] **3.1** Remove all `.items.len` count reads from
    `src/parser/zkcfg-parser.zig` (`AGENTS.md` No counts, No hardcoded values)
    - [ ] **3.1.1** Replace `alarms0011.items.len == 0`
      (`zkcfg-parser.zig:80,91`), `alarms0016.items.len == 0` (line 265), and
      `alarms0024.items.len == 0` (line 293) with deque `front() == null` or
      structural state checks.
    - [ ] **3.1.2** Replace `kvpContent.items.len == 0` and
      `value.items.len == 0` (`zkcfg-parser.zig:170-171`) with deque
      `front() == null` checks.
    - [ ] **3.1.3** Replace `slots.items.len == 1`
      (`zkcfg-parser.zig:122,264`) with structural presence checks (no key-
      value pair recorded between opening and closing indicators).
    - [ ] **3.1.4** Replace `slots.items.len` arguments passed to
      `SlotChain.column0Slots.column0Chain(...)`
      (`zkcfg-parser.zig:105,199,282`) with non-count slot chain progression
      defined in `src/types/parser-types.zig`.
    - [ ] **3.1.5** Remove `recordedKeyValuePair.key.items.len ==
      recognizedKeyValuePair.key.items.len` (`zkcfg-parser.zig:331-332`); rely
      on the deque drain loop alone (`front() == null` on both deques).
  - [ ] **3.2** Remove disallowed `var` bindings and local parameter copies
    (`AGENTS.md` Values and Mutation, `design.md` Single cursor only)
    - [x] **3.2.1** Eliminate scalar `var recognizedLineEnding` in
      `src/parser/line-ending.zig:19` by constructing `lineEnding.Record`
      directly in each return branch.
    - [ ] **3.2.2** Eliminate local parameter copies `var recognized... =
      record` / `lineEndings` / `recognizedFrontmatter.alarms` in
      `leading-whitespace.zig:16`, `line-ending.zig:18`,
      `opening-indicator.zig:17`, `closing-indicator.zig:17`, and
      `alarms.zig:11`.
    - [ ] **3.2.3** Encapsulate `scanCursor.offset == cursor.offset`
      (`src/parser/leading-whitespace.zig:38`) inside `cursor-ops.zig` or
      replace it with a recognized-entry check.
    - [ ] **3.2.4** Audit `var scanCursor = cursor` local copies across all
      five recognizers and `var` record bindings in `key-value-pair.zig:16`
      and `zkcfg-parser.zig:28,29,226` against single-cursor ownership.
- [ ] **4.0** Naming, Terminology, and Simplification
  - [ ] **4.1** Fix generic and inconsistent names (`AGENTS.md` Naming,
    Terminology Discipline)
    - [ ] **4.1.1** Rename generic `record` parameter in
      `src/parser/leading-whitespace.zig:10` (if retained after 1.1.1),
      `src/parser/opening-indicator.zig:9`, and
      `src/parser/closing-indicator.zig:9` to domain-specific names.
    - [ ] **4.1.2** Rename `|column0Slot|` in
      `src/parser/zkcfg-parser.zig:325` to `|frontmatterSlot|` to match
      `zkcfg-parser.zig:289` and `alarms.zig:145`.
    - [ ] **4.1.3** Remove unused `kvpContent` check in
      `src/parser/zkcfg-parser.zig:170` or rename to `keyValuePairContent` if
      retained for malformed line preservation.
  - [ ] **4.2** Reduce duplication (`AGENTS.md` KISS, CLEAR, PIE)
    - [ ] **4.2.1** Extract a private helper in
      `src/parser/opening-indicator.zig` for the 6 duplicated content-and-
      alarm append blocks (`Alarm0021`, `Alarm0022`, `Alarm0023`).
    - [ ] **4.2.2** Extract a private helper in
      `src/parser/closing-indicator.zig` for the 3 duplicated content-and-
      alarm append blocks (`Alarm0018`, `Alarm0019`, `Alarm0020`).
    - [ ] **4.2.3** Consolidate repeated alarm append loops in
      `src/parser/alarms.zig` using a typed helper per alarm record shape.
- [ ] **5.0** Cleanup and Regression Verification
  - [ ] **5.1** Update and expand parser tests
    - [ ] **5.1.1** Verify all 9 failing tests in
      `tests/closing-indicator-boundary-test.zig` pass with zero leaks.
    - [ ] **5.1.2** Add tests for `Alarm0027` (colon missing space),
      `Alarm0028` (colon followed by tab), and single-pass `===` detection
      without lookahead.
  - [ ] **5.2** Final compliance audit of `src/parser/`
    - [ ] **5.2.1** Confirm zero `.items.len`, zero hardcoded numeric
      literals, zero inline `std.ArrayList(...)`, and zero lookahead calls in
      `src/parser/*.zig`.
    - [ ] **5.2.2** Confirm every file in `src/parser/` stays within 120
      columns per line and 500 rows per file.

## Verification

<!-- How we prove it works. Prefer commands + expected output over prose. -->

### Automated

- [ ] `zig build test` -> all tests pass with 0 failures and 0 memory leaks.
- [ ] `grep -nE '\.items\.len|std\.ArrayList\(' src/parser/*.zig` -> empty
  output (exit code 1).
- [ ] `grep -nE 'cursorOps\.[A-Za-z]+\(cursorOps\.' src/parser/*.zig` -> empty
  output (exit code 1).
- [ ] `awk 'length > 120 {print FILENAME ":" FNR}' src/parser/*.zig` -> empty
  output.
- [ ] `wc -l src/parser/*.zig` -> every file <= 500 rows.
- [ ] `rumdl check .project/todo/issues.md` -> 0 warnings.
- [ ] Unit tests cover: `Alarm0013`, `Alarm0016`, `Alarm0017`, `Alarm0018`-
  `0023`, `Alarm0025`-`0029`, closing indicator boundaries, and duplicate keys.

### Manual

- [ ] Read each file in `src/parser/` top to bottom and verify single-pass
  forward cursor movement with no lookahead, no nested cursor calls, and no
  cross-construct coupling.
- [ ] Verify every `var` in `src/parser/` is strictly a cursor, growable
  array, or stdlib mutable API (`std.Deque`).

### Evidence

- Full `zig build test` pass log with leak count = 0.
- Compliance `grep`, `awk`, `wc -l`, and `rumdl check` outputs.

## Definition of Done

- [ ] All tasks above checked
- [ ] Acceptance criteria met
- [ ] Tests added/updated and passing
- [ ] Docs updated
- [ ] No new lint/type warnings
- [ ] PR reviewed and merged
- [ ] Task status set to `done`
