# MATCHPLAN: HOWTO v2 - Portable Note Contract

Status: proposal, not implemented
Date: 2026-11-09
Owner: Nat

## Goal

Keep the existing `mulle-sde howto` model - plain files, role/topic/member
bundles, `find`/`grep`, no database - and add a small frontmatter contract that
is also valid for the Obsidian second-brain vault. A howto bundle should then be
exportable into the vault with one normalization step, and a vault note should
be importable back into `asset/howto/...` without lossy guesswork.

This is an interoperability plan, not a rewrite.

## Non-goals

- No full YAML parser, no `yq`, no Python at runtime.
- No replacement of role/topic/member with Obsidian folders.
- No automatic two-way sync. Export and import are explicit commands.
- No moving project howtos out of their repositories.
- No Obsidian-only syntax as tool semantics. `[[wikilinks]]` are a rendering
  concern, not the storage model.
- No change to keyword canonicalization or bundle precedence rules.

## Design decisions

1. Keep `role/topic/member` as the primary layout. It is the bundle primitive
   the vault lacks, and `load` depends on its stable member order
   (`index`, `quirks`, `patterns`, then lexical).
2. Add a constrained frontmatter subset, not general YAML. Fenced `---` at line
   1, `key: value` lines, comma-separated lists, no nesting, no multiline
   scalars. Parseable with `awk`.
3. Keep `status` and `confidence`. They are already used in the vault's
   architecture notes, they make the round-trip lossless, and `status` gives
   `load` a way to skip `deprecated` bundles.
4. Add `summary` as the triage line. It is the howto equivalent of the vault's
   `## For future agent` preamble. The vault importer synthesizes the preamble
   from it; the howto tool prints it before the body.
5. Add `related` and `sources`. `related` stores howto IDs, not wikilinks. An
   ID can name a bundle (`role/topic`, which resolves to its `index` member) or
   one member (`role/topic/member`). `sources` stays a plain list of
   repo-relative paths or URLs.
6. Keep `keywords` howto-native. The vault uses `tags`; the exporter maps
   `keywords` to `tags`, the importer maps back. Do not store both in one file.
7. `type: howto` and `ai-first: true` are **export-only**. The exporter adds
   them so the result is a valid vault note; the howto tool ignores them, and
   native howto files need not carry them.
8. Allow an optional `title` frontmatter key. When present it wins and the note
   must not repeat it as an `# Heading`; when absent, the first `# Heading` is
   the title, as today; if neither exists, the member name is the title.
9. Everything is backward compatible: a file with no frontmatter behaves
   exactly as it does now, and the `<!-- keywords: ... -->` line remains a
   fallback.
10. `BRAIN.md` and `TOC.md` at the howto root are metadata, not notes. Every
    collector (`list`, `load`, `show`, `grep`, `apropos`, export, import) skips
    those two names. In the central store, only `brains/<name>/howto/` is a
    howto root; `brains/<name>/BRAIN.md`, `TOC.md`, `.fetch`, `notes/`, and
    `brains/BRAINS.*` are skipped. Bundle discovery already ignores root-level
    files; flat discovery must skip them explicitly.

## Frontmatter schema

Example for an `index.md`:

```markdown
---
date: 2026-11-09
updated: 2026-11-09
type: howto
role: debugger
topic: testing
member: index
summary: Use this when a craft or test run reports leaks or sanitizer failures.
keywords: leaks, sanitizer, valgrind, memory
status: reviewed
confidence: high
related: debugger/testing, coder/dependencies
sources: src/mulle-sde-testing.md, test/90-leaks
ai-first: true
---
# Debugging memory leaks
...
```

Field rules:

| Field | Required | Values | Notes |
|---|---|---|---|
| `date` | no | `YYYY-MM-DD` | creation; exporter falls back to first git commit or `updated` |
| `updated` | recommended | `YYYY-MM-DD` | last meaningful change, not formatting |
| `type` | export only | `howto` | added by exporter, ignored by howto |
| `title` | no | string | display title; wins over the first `# Heading`, never store both |
| `role` | no | string | path is authoritative; present for flat exports |
| `topic` | no | string | path is authoritative |
| `member` | no | string | defaults to `index` |
| `summary` | required on `index.md` | one to three sentences | used by `list`, `show`, `apropos` |
| `keywords` | recommended | comma list | same semantics as today |
| `status` | no | `draft`, `reviewed`, `deprecated` | `load` skips `deprecated` unless asked |
| `confidence` | no | `stated`, `high`, `medium`, `speculation` | same vocabulary as the vault |
| `related` | no | comma list of `role/topic` | optional member suffix `role/topic/member` |
| `sources` | no | comma list of paths or URLs | logical refs, not absolute `/home/...` paths |
| `ai-first` | export only | `true` | added by exporter |

Unknown keys are ignored by the howto tool. The exporter should not invent
them; the importer should drop them.

## Parser

Add small helpers to `src/mulle-sde-howto.sh`:

- `sde::howto::r_howto_meta <file> <key>` - if line 1 is `---`, `awk` until the
  closing `---`, match `^key:[[:space:]]*`, strip optional surrounding quotes,
  return in `RVAL`.
- `sde::howto::r_howto_summary <file>` - frontmatter `summary`; if absent, the
  first non-heading paragraph of the body.
- `sde::howto::r_extract_keywords` - read frontmatter `keywords` first, then
  fall back to the existing `<!-- keywords: ... -->` comment.
- `sde::howto::emit_howto_file` - strip the frontmatter block and lines
  starting with `<!--`, as it already strips comments. Add `show --meta` and
  `show --raw` for the cases where the metadata or the untouched file is
  needed.

Parser constraints, enforced by `validate`:

- opening fence must be line 1;
- closing fence must exist;
- keys are `[a-z][a-z0-9-]*`;
- values are single-line; lists are comma-separated;
- no nested maps, no block scalars, no anchors.

This is deliberately less than YAML. If a file needs more, it is out of scope.

## Command changes

### `list`

Show `name`, truncated `summary`, `[keywords]`, and `updated` (or a stale
marker). Keep the current global numbering. Add `--no-summary` and `--json`.
Only `index.md` needs a summary; members without one are listed by name.

### `show`

Print the `summary` first, then the body (without frontmatter). Add:

- `--summary` - summary only;
- `--meta` - frontmatter only;
- `--raw` - file as-is;
- `--related` - list related IDs after the body.

### `load`

Keep the stable order. Add:

- `--summary` - emit the bundle summary and each member's summary, no bodies;
- `--budget <chars>` - emit summaries and bodies until the budget is reached;
- skip members/bundles with `status: deprecated`;
- `--include-deprecated` to override;
- `--follow-related` - one hop into `related` bundles, no cycles.

### `apropos`

Replace the flat `score += 1` with weighted matches:

- keyword/tag match: 5
- title match: 3
- summary match: 2
- heading match: 1
- body match: 1

No index; a few extra `grep -c` calls per candidate. Keep the current topic-level
output and dedupe behavior.

### `validate` (new)

Report, never rewrite:

- unbalanced or misplaced frontmatter fence;
- unknown keys;
- malformed `updated`/`date`;
- `status` or `confidence` outside their enums;
- `related` target missing;
- missing `summary` on `index.md`;
- duplicate `role/topic` display names;
- absolute source paths.

Exit non-zero on errors, zero with warnings otherwise. `--strict` promotes
warnings to errors.

### `doctor`

Optionally report howtos whose `updated` is older than a threshold
(`--stale-after <days>`, default off). Do not delete or rewrite anything.

### `export`

```
mulle-sde howto export --format obsidian --to <dir> [--include-deprecated]
```

One file per member. Bundle output is out of scope. For each file:

- normalize frontmatter to the portable core;
- add `type: howto` and `ai-first: true`;
- map `keywords` to `tags`;
- map `related` IDs to `[[wikilinks]]`;
- synthesize a `## For future agent` preamble from `summary`;
- emit a `## Sources` section from `sources`;
- record the origin as `source: mulle-sde-howto` and `source-path: <relative>`;
- keep the body unchanged except for frontmatter/comment stripping.

Output path: `<dir>/<role>/<topic>/<member>.md`.

### `import`

```
mulle-sde howto import --from <dir> [--force] [--dry-run]
```

Select notes with `type: howto` and at least `role` + `topic` (or infer both
from the path). Normalize in the other direction:

- `tags` to `keywords`;
- drop vault-only keys (`source`, `source-path`, `ai-first`, wikilink syntax);
- take `summary` from frontmatter or from the `## For future agent` preamble;
- write `asset/howto/<role>/<topic>/<member>.md`;
- refuse to overwrite without `--force`;
- `--dry-run` prints the planned writes and field conversions.

Imported files remain ordinary howtos. Do not keep a live link to the vault.

## Source-of-truth rule

- Project guidance lives with the code and is consumable directly from the
  repo (a GitHub raw `BRAIN.md` is enough); installing via
  `share/<repo>/howto` is one delivery path, not a requirement.
- The vault is a dated synthesis layer, not a second editable copy.
- Export snapshots; import deliberately. No scheduler, no watcher, no auto-sync.
- Vault copies carry `source-path` so drift is visible, not silently merged.

## Implementation plan

### Phase 1 - parser and display

Files: `src/mulle-sde-howto.sh`.

- add `r_howto_meta`, `r_howto_summary`;
- update `r_extract_keywords` with frontmatter-first, comment-fallback;
- update `emit_howto_file` to strip frontmatter;
- update `list` and `show` output;
- keep `keywords` output unchanged for now.

Tests: `test/56-howto-numbering`, `test/57-howto-bundles`,
`test/85-howto-keyword-alias`; add a new fixture with frontmatter, one without,
and one malformed.

### Phase 2 - export and round-trip

Files: `src/mulle-sde-howto.sh` (or a new `src/mulle-sde-howto-export.sh` if the
include grows too large).

- implement `export --format obsidian`;
- implement preamble synthesis and wikilink rendering;
- add a round-trip fixture: howto -> export -> import -> diff, ignoring
  normalization-only changes.

### Phase 3 - lifecycle and context

- `load --summary`, `--budget`, `--include-deprecated`, `--follow-related`;
- `apropos` weighting;
- `validate`;
- optional `doctor --stale-after`.

### Phase 4 - vault side

The vault is planning-only; this phase runs in the vault workspace, not here.

- add a `type: howto` schema to the vault's AI-first rules;
- add the ingest normalization (`keywords` -> `tags`, preamble from `summary`);
- ingest one bundle as a pilot (`debugger/testing`);
- verify with `obsidian-health` before importing more.

## Tests to add

- frontmatter: valid, missing closing fence, unknown key, empty value;
- fallback: no frontmatter, legacy keyword comment;
- `list` summary truncation and `--json`;
- `show --meta`, `--raw`, `--summary`;
- `load --summary` and `--budget` respect the limit;
- `deprecated` skipped by default, included with flag;
- `apropos` ranks keyword/title above body-only matches;
- `validate` catches dangling `related`;
- export/import round-trip on one bundle;
- export emits `type: howto`, `ai-first: true`, `tags`, preamble, sources.

## Migration

- Backward compatible by construction: no frontmatter means no behavior change.
- Do not bulk-convert. Start with `coder/*`, `debugger/testing`,
  `verifier/testing`.
- Run `validate` in CI once the parser exists; fix errors before adding
  summaries everywhere.
- Convert one bundle at a time and keep the legacy keyword comment until the
  bundle is stable.

## Risks

- Metadata rot: if `list` does not show `summary` and `updated` by default,
  authors will stop filling them. Make the display exercise the fields.
- Parser creep: every new YAML feature adds bash complexity. The constraints
  above are the contract; reject anything beyond them.
- Duplicate summary and preamble: keep `summary` as the only source; the vault
  importer generates the section.
- Drift: exported vault copies must be marked as snapshots and must not be
  edited as if they were the source.
- Path portability: `sources` must not contain absolute build-machine paths.
- Status misuse: `deprecated` means "do not load by default", not "delete".

## In/out decisions

Rule: a feature is **in** only if it changes behavior, prevents a failure, or
removes work. "Nice to have" is out.

| Question | Decision | Why |
|---|---|---|
| Canonical `date` | `date` optional; fall back to `updated`. No git or mtime lookup. | `updated` already covers recency; git calls add cost without changing output. |
| `keywords` vs `tags` | Keep `keywords` native; map to `tags` at export only. | Renaming is churn with no behavior change. |
| Export granularity | One note per member. Bundle mode is out. | Matches `load` and the vault; bundle files buy nothing operationally. |
| `related` target | Bundle or member ID; a bundle resolves to its `index`. | Both are needed, and resolution is a few lines. |
| `summary` scope | Required on `index.md`; optional on other members. | `list` and `show` need the bundle precis; members can be listed by name. |
| `load --summary` | One summary per member. | `load` emits members, so its summary should match. |
| Importer location | `mulle-sde howto import`. | One implementation; no vault-side duplicate. |

## References

- `src/mulle-sde-howto.sh` - current implementation, roots, bundle discovery,
  keywords, `list`, `show`, `load`, `apropos`.
- `src/mulle-sde-vibecoding-help.sh` - failure-time howto suggestion path.
- `test/56-howto-numbering`, `test/57-howto-bundles`,
  `test/62-no-roam-api-howto`, `test/85-howto-keyword-alias`.
- Vault notes: `wiki/architecture/mulle-sde-howto.md`,
  `wiki/architecture/mulle-sde-query-commands.md`.
- Vault contract: `.agents/skills/obsidian-core/references/ai-first-rules.md`.
