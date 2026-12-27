# Parser AGENTS.md and Design Remediation

## Tasks

<!--
Numbering: N.0 = phase, N.M = task, N.M.K = atomic step.
Numbers are literal text (not Markdown ordered lists) so they stay stable
and never get renumbered by the renderer. Keep steps small enough to
finish in one sitting and to verify on their own.
-->

- [x] **1.0** `src/parser/line-ending.zig`
  - [x] **1.1** Simplify `recognizeLineEnding` to take only `cursor` and
    return a single `lineEnding.Record` with `cursor` (updated
    `src/records/line-ending.zig` and `src/parser/zkcfg-parser.zig`).
  - [x] **1.2** Eliminate scalar `var recognizedLineEnding` and local
    `lineEndings` copy.
- [x] **2.0** `src/parser/leading-whitespace.zig`
  - [x] **2.1** Simplify `recognizeLeadingWhitespace` to take only `cursor`
    and return a single `leadingWhitespace.Record` with `cursor` (updated
    `src/records/leading-whitespace.zig` and `src/parser/zkcfg-parser.zig`).
- [x] **3.0** `src/parser/opening-indicator.zig`
  - [x] **3.1** Remove `record` parameter and local copy
    (`recognizeOpeningIndicator(allocator, cursor)`), and replace parallel
    `openingIndicatorContentPosition`/`openingIndicatorContent` lists in
    `src/records/opening-indicator.zig` with `OpeningIndicatorContent`.
  - [x] **3.2** Remove `= null` empty-state rollback assignments and replace
    with sequential first/second/third scanning plus trailing content loop.
  - [x] **3.3** Use `if` / `else if` / `else` for `Alarm0021`, `Alarm0022`,
    and `Alarm0023` so `Alarm0023` does not check space or tab.
  - [x] **3.4** Add `preceding-content.zig` (record + recognizer under
    `beginsDocument`) and initialize `openingIndicator.Record` directly from
    `openingIndicator.first` with no empty `init()`.
- [x] **4.0** `src/parser/closing-indicator.zig`
  - [x] **4.1** Remove `record` parameter and local copy
    (`recognizeClosingIndicator(allocator, cursor)`), and replace parallel
    `closingIndicatorContentPosition`/`closingIndicatorContent` lists in
    `src/records/closing-indicator.zig` with `ClosingIndicatorContent`.
  - [x] **4.2** Remove `= null` empty-state assignments and match the
    sequential `first`/`second`/`third`/trailing-content pattern from
    `opening-indicator.zig`.
  - [x] **4.3** Remove `openingIndicator.first` check and move `Alarm0013`
    from `src/records/closing-indicator.zig` to `src/records/frontmatter.zig`
    and `src/parser/alarms.zig` (detection moves to `zkcfg-parser.zig` in
    `6.1.3`).
  - [x] **4.4** Return `null` when not on `closingIndicator.first` and use
    `if` / `else if` / `else` for `Alarm0018`, `Alarm0019`, and `Alarm0020`.
- [ ] **5.0** `src/parser/key-value-pair.zig`
  - [ ] **5.1** Remove `= null` empty-state assignments (`lines 41, 70`).
  - [ ] **5.2** Complete grammar alarm coverage (`zkcfg-grammar.md`)
    - [ ] **5.2.1** Emit `Alarm0027` when a colon delimiter is followed by a
      non-space, non-tab character.
    - [ ] **5.2.2** Emit `Alarm0028` when a colon delimiter is followed by a
      tab character.
    - [ ] **5.2.3** Reserve `Alarm0025` for nonblank frontmatter lines that
      contain no colon delimiter.
- [ ] **6.0** `src/parser/zkcfg-parser.zig`
  - [ ] **6.1** Remove multi-code-point lookahead and nested cursor calls
    (`design.md` Sequential scanning, Single cursor only)
    - [ ] **6.1.1** Remove nested `advanceCodePoint` lookahead at
      `lines 126-132` (empty fence `Alarm0016` check).
    - [ ] **6.1.2** Remove nested `advanceCodePoint` lookahead at
      `lines 143-149` (key-value-pair loop guard).
    - [ ] **6.1.3** Route frontmatter line scanning strictly forward with one
      cursor so closing indicator recognition is not duplicated here, and
      handle multi-fence `Alarm0013` detection at the document level.
  - [ ] **6.2** Remove `.items.len` count comparisons (`AGENTS.md` No counts)
    - [ ] **6.2.1** Replace `alarms0011.items.len == 0` (`lines 82, 93`),
      `alarms0016.items.len == 0` (`line 274`), and
      `alarms0024.items.len == 0` (`line 302`) with non-count presence checks.
    - [ ] **6.2.2** Replace `kvpContent.items.len == 0` and
      `value.items.len == 0` (`lines 173-174`) with `KeyDeque` `front() ==
      null` checks (or remove unused `kvpContent`).
    - [ ] **6.2.3** Replace `slots.items.len == 1` (`lines 125, 273`) with
      structural presence checks (no key-value pair recorded between opening
      and closing indicators).
    - [ ] **6.2.4** Remove `recordedKeyValuePair.key.items.len ==
      recognizedKeyValuePair.key.items.len` (`lines 340-341`); rely on the
      deque drain loop alone (`front() == null` on both deques).
  - [ ] **6.3** Fix naming and unused field checks
    - [ ] **6.3.1** Rename `|column0Slot|` (`line 334`) to `|frontmatterSlot|`
      to match `line 298` and `src/parser/alarms.zig:145`.
    - [ ] **6.3.2** Remove unused `kvpContent` check (`line 173`) or rename
      `kvpContent` to `keyValuePairContent` if retained.
- [ ] **7.0** Cleanup and Verification
  - [ ] **7.1** Final compliance audit of `src/parser/`
    - [ ] **7.1.1** Confirm zero `.items.len ==`, zero `std.ArrayList(...)`,
      zero `= null`, and zero nested `cursorOps` calls in `src/parser/*.zig`.
    - [ ] **7.1.2** Confirm `zig build` succeeds and every file in
      `src/parser/` stays within 120 columns per line and 500 rows per file.
  - [ ] **7.2** Replace obsolete parser tests with tests matching the updated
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
