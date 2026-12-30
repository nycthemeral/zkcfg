# AGENTS.md

## Behavior

- Read files completely before editing or answering questions.
- Inspect the code before answering correctness questions.
- Never report unverified findings or claim intended actions are done.
- Write in plain, direct English. Short sentences, no jargon, no filler.
- Never describe a proposed code change only in prose. Always include the exact
  type definition, function signature, or minimal code snippet in your first
  reply.
- Keep code strictly scoped to the specific function, struct, or lines in
  question. Do not rewrite surrounding code, refactor unrelated lines, or add
  extra scaffolding unless asked.

## Engineering Standards

**Terminology Discipline** — Use the project's established vocabulary. Define
every domain-specific term before its first normative use. Do not introduce
synonyms, implementation jargon, or terminology borrowed when the project
already has a term for the concept. Apply terminology consistently across
specifications, grammars, semantic structures, diagnostics, tests, and code.

**Definition Order** — A specification must not rely on a named concept,
hierarchy, or classification before introducing it. Move the explanation to the
owning section instead of using unexplained forward references.

**KISS** — Keep it simple. Don't over-engineer.

**YAGNI** — Don't build what you don't need right now.

**CLEAR** — Make behavior obvious from the code in front of you: keep related
logic in the same function or module, avoid hidden indirection, and cut
ceremony that doesn’t add meaning.

**PIE** — Write code that reads as a direct expression of intent: name things
for what they do, prefer plain logic over cleverness, and don’t rely on
comments to explain behavior.

## Line Length

- Maximum of 120 columns per line for zig code
- Maximum of 80 columns per line for markdown
- Not enforced by the build. `zig fmt` does not reflow long lines, so this rule
  depends on review. The `max_line_length` entry in `.editorconfig` is advisory
  — it shapes editor display and soft-wrap, it cannot fail a check.

## Row Count

- Hard limit of 500 rows per file
- Any file exceeding 500 rows must be split into multiple files

## Naming Conventions

Identifier casing — Zig's compiler enforces no casing (any case compiles), so
nothing blocks them. The single Zig-imposed constraint is the identifier
grammar: a plain identifier must match `[A-Za-z_][A-Za-z0-9_]*`, so it cannot
contain a hyphen or symbol. The `@"..."` escape exists for the rare case of
wrapping a translated C symbol that contains illegal characters.

### File Naming Convention

- Use kebab-case for all source file and directory names
- Exception: project control files use SCREAMING_SNAKE_CASE or UPPERCASE
  (`README.md`, `CLAUDE.md`, `LICENSE`, `AGENTS.md`).
- Never use kebab-case in code identifiers — reserved exclusively for file and
  folder names. (Enforced by Zig's identifier grammar — see above.)

### camelCase for

- Variables: `generationEpoch`, `efSearch`
- Functions: `buildMinorCandidateIncremental`, `buildVamanaIndex`,
  `commitManifestFlip`
- Methods: `index.forceMinor`, `snapshot.search`
- Struct fields: `options.efSearch`, `filter.passes`
- Everything inside a top level type
- Constants: mutable `var` or immutable `const` inside a function
- Values captured in pipes: `|whitespace|`, `|item, index|`
- Module imports: `@import` handles (`std`, `parserTypes`, `cursorOps`)

### PascalCase for

- Top-level types: structs and error sets (`BufferRecord`, `Cursor`, `Snapshot`)
- Comptime type parameters: `T`, `Metric`

## Explicit Zig Requirements

### Types

- No types in code files
- No local value/error terms/definitions in a code file that are untyped.
- No enum
- No union
- No anytype
- No anyerror
- No void
- No error-void unions (ErrorSet!void, !void)
- No bool except for native Zig standard-library APIs that require internal
  settings
- No merged error sets ||
- No pointers
- No pointer qualifiers (allowzero, volatile, align(...)) in code files
- No standalone pub const identifier: []const u8 or pub const identifier: u8
  similar variant
- No memory slice definitions outside of type definitions
- No passing expressions directly as generic arguments such as
  std.arrayList([]const u8) or std.arrayList(u8)
- No inline expressions/slices in declarations or function signatures
- No initializing to an empty state in a code file
- No var in type files

### Control Flow

- No multi-sequence `for`
- No `for ... else`
- No compile-time branching (`inline for`, `inline while`, `comptime if`,
  `comptime switch`)
- No `switch`
- No `break`
- No `continue`
- No `catch`
- No `orelse`
- No `defer`
- No `errdefer`
- No `unreachable`
- No empty blocks `{}`

### Memory

- No ambient allocators (`std.heap.page_allocator`, `std.heap.c_allocator`,
  `std.heap.smp_allocator`, `std.heap.wasm_allocator`)
- No allocator instantiation (`GeneralPurposeAllocator`, `DebugAllocator`,
  `ArenaAllocator`, `FixedBufferAllocator`, `ThreadSafeAllocator`,
  `StackFallbackAllocator`) in code files
- No raw allocator methods (`alloc`, `alignedAlloc`, `create`, `free`,
  `destroy`, `realloc`, `resize`, `remap`)
- No `std.mem` type-punning or reflection-zeroing helpers (`asBytes`,
  `bytesAsValue`, `bytesAsSlice`, `sliceAsBytes`, `zeroes`, `zeroInit`)
- No `.initCapacity` or similiar
- No `std.mem` bulk-mutation or sentinel-scanning helpers (`copyBackwards`,
  `set`, `swap`, `reverse`, `rotate`, `span`, `sliceTo`)
- No untyped, multi-item, C, or sentinel-terminated pointers (`*anyopaque`,
  `[*]T`, `[*c]T`, `[*:0]T`, `[:0]T`)

### Builtins and Methods

- No builtin functions except `@import`
- No `deinit`
- No `lastPtr` or `lstptr` access
- No `dupe` or `dupeSentinel` usage within `src/`
- No `appendSlice` or similar variants
- No `allocatedSlice` or similar variants
- No `toSlice` or similar variants
- No `replaceRange` or similar variants
- No `shrinkAndFree` or similar variants
- No `std.mem.copyForwards` or similar variants
- No `std.mem.eql` or similar variants
- No `.OutOfMemory`
- No `addManyAsSlice` or similar variants
- No `fromOwnedSlice` or `toOwnedSlice`
- No `expandToCapacity` or `clearRetainingCapacity` or similar variants
- No `assumeCapacity` or `ensureUnusedCapacity` or similar variants
- No `self: T` or `self: *T` method receiver/self parameter
- No `indexOfScalar` or similar variants
- No `countScalar` or similar variants
- No `splitScalar` or similar variants

### Values and Mutation

- No var except for growable arrays and native Zig standard-library APIs that
  require mutable state
- No module-level or container-level var
- No pointer dereferencing (.*)
- No pointer mutation
- No pointer arithmetic (ptr + offset, ptr - offset)
- No `.ptr` or `.lastptr` usage
- No "address-of operator" `&` usage
- No initializing from an `undefined` state
- No anonymous values
- No discarded bindings (`_`)
- No context-inferred values
- No empty struct literals `Type{}` or `.{}`
- No inferred array lengths `[_]`
- No `.identifier[N]` numeric index reads
- No range slices `items[start..end]`
- No hardcoded values in code files
- No local copies
- No intermediate aliases
- No `const` use in code files other than imports
- No predicates
- No reflection or declaration discovery
- No counts

### Naming

- No `|err|`
- No generic naming including `|captures|`

## Markdown Standards

- **Code Fences:** Every fenced code block must specify an explicit language
  identifier (e.g. `zig`, `toml`, `bash`, `markdown`).
- **Spacing:** Blank line required before and after headings (MD022), lists
  (MD032), and fenced code blocks (MD031).
- **Links & Formatting:** Use proper markdown link syntax (`[text](url)` or
  `[file](file://...)`). No bare URLs (MD034).
- **Verification:** All markdown files must pass `rumdl check` with zero
  warnings.

## Commits

All commits MUST use conventional commit format.

**Format:** `<type>(<scope>): <description>`

**Types:** feat, fix, refactor, perf, test, chore, docs, style, ci

**Rules:**

- Subject line max 72 characters.
- Body explains WHY and WHAT.
- Breaking changes add `!` after type: `feat!(scope): description`.
- No `Co-Authored-By` trailers — never add co-author lines.
