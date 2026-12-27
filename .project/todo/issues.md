# Parser AGENTS.md and Design Remediation

## Tasks

<!--
Numbering: N.0 = phase, N.M = task, N.M.K = atomic step.
Numbers are literal text (not Markdown ordered lists) so they stay stable
and never get renumbered by the renderer. Keep steps small enough to
finish in one sitting and to verify on their own.
-->

- [ ] **1.0** Signature, Type, and Value Compliance
  - [x] **1.1** Simplify single-code-point recognizers to take only `cursor`
    and return one record without `allocator` or `std.ArrayList(...)`
    parameters
    - [x] **1.1.1** Update `src/parser/leading-whitespace.zig` and
      `src/records/leading-whitespace.zig` to return a single
      `leadingWhitespace.Record` with `cursor`, and append in
      `src/parser/zkcfg-parser.zig`.
    - [x] **1.1.2** Update `src/parser/line-ending.zig` and
      `src/records/line-ending.zig` to return a single `lineEnding.Record`
      with `cursor`, and append in `src/parser/zkcfg-parser.zig`.
  - [ ] **1.2** Remove hardcoded numeric literals and empty-state (`= null`)
    assignments from parser code files (`AGENTS.md` Types, Values and
    Mutation)
    - [ ] **1.2.1** Remove inline zero-initialized `parserTypes.Cursor{...}`
      in `src/parser/zkcfg-parser.zig:20-27` (lines 23, 24, 26 hardcode `0`).
    - [ ] **1.2.2** Remove hardcoded `columnNumber == 0` in
      `src/parser/key-value-pair.zig:80`.
    - [ ] **1.2.3** Remove `= null` empty-state assignments in
      `src/parser/opening-indicator.zig:120,122,175,278,323`,
      `src/parser/closing-indicator.zig:92,137`, and
      `src/parser/key-value-pair.zig:41,70`.
- [ ] **2.0** Sequential Scanning and Recognizer Isolation
  - [ ] **2.1** Remove multi-code-point lookahead and nested cursor calls in
    `src/parser/zkcfg-parser.zig` (`design.md` Sequential scanning, Single
    cursor only)
    - [ ] **2.1.1** Remove nested `advanceCodePoint` lookahead at
      `src/parser/zkcfg-parser.zig:127-133` (empty fence `Alarm0016` check).
    - [ ] **2.1.2** Remove nested `advanceCodePoint` lookahead at
      `src/parser/zkcfg-parser.zig:144-150` (key-value-pair loop guard).
    - [ ] **2.1.3** Route frontmatter line scanning strictly forward with one
      cursor so closing indicator recognition is not duplicated in
      `src/parser/zkcfg-parser.zig`, with no nested cursor calls anywhere in
      `src/parser/`.
  - [ ] **2.2** Decouple closing indicator from opening indicator and align
    indicator alarms (`design.md` Independent recognizers, `zkcfg-grammar.md`)
    - [ ] **2.2.1** Remove `openingIndicator.first` check from
      `src/parser/closing-indicator.zig:162` and move multi-fence
      `Alarm0013` detection to document scanning in
      `src/parser/zkcfg-parser.zig`.
    - [ ] **2.2.2** Stop emitting `Alarm0018`, `Alarm0019`, and `Alarm0020`
      in `src/parser/closing-indicator.zig` when no closing indicator was
      recognized, and align `src/parser/opening-indicator.zig` alarm emission
      (`Alarm0021`-`0023`) with `zkcfg-grammar.md`.
  - [ ] **2.3** Complete key-value pair grammar alarm coverage (`design.md`
    Parsing, `zkcfg-grammar.md`)
    - [ ] **2.3.1** Emit `Alarm0027` in `src/parser/key-value-pair.zig` when
      a colon delimiter is followed by a non-space, non-tab character.
    - [ ] **2.3.2** Emit `Alarm0028` in `src/parser/key-value-pair.zig` when
      a colon delimiter is followed by a tab character.
    - [ ] **2.3.3** Reserve `Alarm0025` for nonblank frontmatter lines that
      contain no colon delimiter.
- [ ] **3.0** Counts and Local-Copy Compliance
  - [ ] **3.1** Remove `.items.len` count comparisons from
    `src/parser/zkcfg-parser.zig` (`AGENTS.md` No counts, No hardcoded values)
    - [ ] **3.1.1** Replace `alarms0011.items.len == 0`
      (`zkcfg-parser.zig:83,94`), `alarms0016.items.len == 0` (line 275), and
      `alarms0024.items.len == 0` (line 303) with non-count presence checks.
    - [ ] **3.1.2** Replace `kvpContent.items.len == 0` and
      `value.items.len == 0` (`zkcfg-parser.zig:174-175`) with `KeyDeque`
      `front() == null` checks (or remove unused `kvpContent`).
    - [ ] **3.1.3** Replace `slots.items.len == 1`
      (`zkcfg-parser.zig:126,274`) with structural presence checks (no key-
      value pair recorded between opening and closing indicators).
    - [ ] **3.1.4** Remove `recordedKeyValuePair.key.items.len ==
      recognizedKeyValuePair.key.items.len` (`zkcfg-parser.zig:341-342`); rely
      on the deque drain loop alone (`front() == null` on both deques).
  - [ ] **3.2** Remove local parameter copies in recognizers (`AGENTS.md` No
    local copies)
    - [x] **3.2.1** Eliminate scalar `var recognizedLineEnding` in
      `src/parser/line-ending.zig`.
    - [ ] **3.2.2** Eliminate local parameter copies
      `var recognizedOpeningIndicator = record`
      (`src/parser/opening-indicator.zig:17`) and
      `var recognizedClosingIndicator = record`
      (`src/parser/closing-indicator.zig:17`).
- [ ] **4.0** Naming and Terminology Cleanup
  - [ ] **4.1** Fix generic and inconsistent names (`AGENTS.md` Naming,
    Terminology Discipline)
    - [ ] **4.1.1** Rename generic `record` parameter in
      `src/parser/opening-indicator.zig:9` and
      `src/parser/closing-indicator.zig:9` to domain-specific names (if
      retained after `3.2.2`).
    - [ ] **4.1.2** Rename `|column0Slot|` in
      `src/parser/zkcfg-parser.zig:335` to `|frontmatterSlot|` to match
      `zkcfg-parser.zig:299` and `alarms.zig:145`.
    - [ ] **4.1.3** Remove unused `kvpContent` check in
      `src/parser/zkcfg-parser.zig:174` or rename `kvpContent` to
      `keyValuePairContent` if retained.
- [ ] **5.0** Cleanup and Verification
  - [ ] **5.1** Final compliance audit of `src/parser/`
    - [ ] **5.1.1** Confirm zero `.items.len ==`, zero `std.ArrayList(...)`,
      zero `= null`, and zero nested `cursorOps` calls in `src/parser/*.zig`.
    - [ ] **5.1.2** Confirm `zig build` succeeds and every file in
      `src/parser/` stays within 120 columns per line and 500 rows per file.
  - [ ] **5.2** Replace obsolete parser tests with tests matching the updated
    sequential recognizers and grammar alarms.

## Verification

<!-- How we prove it works. Prefer commands + expected output over prose. -->

### Automated

- [ ] `zig build` -> compiles cleanly with exit code 0.
- [ ] `zig fmt --check src/parser/*.zig src/records/*.zig` -> exit code 0.
- [ ] `grep -nE '\.items\.len ==|std\.ArrayList\(|= null' src/parser/*.zig`
  -> empty output (exit code 1).
- [ ] `grep -nE 'cursorOps\.[A-Za-z]+\(cursorOps\.' src/parser/*.zig` -> empty
  output (exit code 1).
- [ ] `awk 'length > 120 {print FILENAME ":" FNR}' src/parser/*.zig` -> empty
  output.
- [ ] `wc -l src/parser/*.zig` -> every file <= 500 rows.
- [ ] `rumdl check .project/todo/issues.md` -> 0 warnings.
- [ ] Replacement tests pass via `zig build test` with 0 failures and 0 leaks.

### Manual

- [ ] Read each file in `src/parser/` top to bottom and verify single-pass
  forward cursor movement with no lookahead, no nested cursor calls, and no
  cross-construct coupling.

### Evidence

- `zig build`, `zig fmt --check`, `grep`, `awk`, `wc -l`, and `rumdl check`
  outputs.
- Full `zig build test` pass log with leak count = 0 after tests are replaced.

## Definition of Done

- [ ] All tasks above checked
- [ ] Acceptance criteria met
- [ ] Tests added/updated and passing
- [ ] Docs updated
- [ ] No new lint/type warnings
- [ ] PR reviewed and merged
- [ ] Task status set to `done`
