# MATCHPLAN: HOWTO v3 - Brain Manifests and Discovery

Status: proposal, not implemented
Date: 2026-11-09
Owner: Nat
Builds on: `MATCHPLAN-HOWTO-V2.md`
Superseded in part by: `MATCHPLAN-HOWTO-V4.md` (subscription model, central
store, delivery). The manifest fields, marker, and TOC format here remain
authoritative.

## Why V3

V2 makes a howto corpus portable: frontmatter, summary, keywords, related
topics, export/import. It does not advertise the corpus to anyone who does not
already know where it is.

V3 defines the advertisement and discovery layer: one small manifest per brain,
a precis of what the brain offers, a pointer to its table of contents, and a
search order that works locally and on the web. The goal is that an agent can
find a brain, read a few hundred bytes, decide whether it is relevant, and fetch
only the notes the user picks.

## Goals

- One manifest per brain, at a stable URL, with a short precis and a TOC
  pointer.
- Everything is a subscription: a `name`, a canonical URL, and an optional
  local override, like `mulle-sourcetree`.
- A registry is just a published subscription list, not a separate mechanism.
- Precedence is subscription order; a local override is searched first, which
  is how project guidance shadows a dependency and how working copies are used.
- A discovery order that degrades gracefully: subscriptions, local cache,
  registry, well-known URL, code search, general web search.
- A proof of concept with one brain (the mulle-sde howto corpus), one
  subscription, and one consumer (the second-brain vault).
- No crawler, no new protocol, no live sync.

## Non-goals

- Relying on a general search engine as the primary discovery mechanism.
- Federated authentication, authorization, or private-brain access.
- Crawling arbitrary URLs or mirroring whole brains.
- Replacing Obsidian wikilinks inside a single vault.
- Auto-merging external content into existing notes.
- Building a search engine, index service, or database.

## Brain manifest

A brain is any addressable corpus of notes: a howto tree, a vault, a docs site,
a repository of markdown. It publishes one manifest.

### Location

Preferred, in order:

1. `/BRAIN.md` at the site root, or `/.well-known/brain.md`.
2. `/BRAIN.md` at the howto root, when the brain lives under a path.
3. A manifest URL, either as a direct subscription or recorded in a registry.

There is no JSON manifest. `BRAIN.md` is the only form; a JSON twin bought
nothing and doubled the maintenance.

### Marker

Every manifest carries a versioned marker so it can be found by code search and
verified after fetching:

```yaml
x-brain-manifest: 1
```

Do not use a generic key like `type: brain`; it is too common to search for.

### Fields

```markdown
---
x-brain-manifest: 1
brain: mulle-sde-howto
summary: Project-local development guidance for mulle-sde, its extensions, and crafted dependencies. Covers coder, debugger, verifier, and orchestrator roles. Out of scope: general C or Objective-C language tutorials.
updated: 2026-11-09
scope: mulle-sde projects and their dependencies
audience: agents and humans working in a mulle-sde project
toc: TOC.md
base_url: https://example.org/mulle-sde/howto/
id_scheme: role/topic[/member]
tags: [howto, mulle-sde, objc]
license: BSD-3-Clause
contact: https://example.org/contact
---
# mulle-sde howto

Short human-readable introduction. The frontmatter `summary` is the precis; do
not duplicate it as a long essay here.
```

Rules:

- `summary` says what the brain is for **and what is out of scope**. That is
  what lets an agent skip it quickly. The out-of-scope clause is a boundary
  marker against the corpora a searcher might plausibly mistake for this brain,
  not an inventory of everything excluded.
- `toc` is a pointer, not an inline dump. The TOC can be large.
- `base_url` + `id_scheme` make a note addressable without crawling. The unit is
  a bundle: `role/topic` resolves to `base_url` + `role/topic/index.md`, while
  `role/topic/member` addresses one member directly. A bundle may have several
  members; `index` is the default entry point. If `base_url` is absent, resolve
  against the manifest URL, so a GitHub raw manifest works without edits.
- `updated` lets a consumer decide whether the brain is fresh enough.
- `tags` are coarse topics, not the full keyword list.
- Public brains should be fetchable without authentication.
- BRAIN.md and TOC.md are **derived**, not hand-maintained. They are two
  summaries for two questions, so they are not the same string:
  - the manifest `summary` answers "should I use this brain at all" and is
    `description` plus an out-of-scope boundary;
  - the TOC description answers "which note do I open" and is the note-level
    `summary`.
  One config owns both strings; neither is edited in the generated files.
- `updated` is the maximum of the notes' `updated`.

### TOC format

`TOC.md` is a markdown list or table. Each entry has an ID, a title, and a
one-line description:

```markdown
# Table of contents

| ID | Title | What it covers | Members | Updated | Tags |
|---|---|---|---|---|---|
| coder/dependencies | Dependencies | adding, updating, troubleshooting | index | 2026-11-09 | coder, deps |
| debugger/testing | Testing failures | leaks, sanitizers, crash triage | index | 2026-11-09 | debugger, tests |
| verifier/testing | Test layout | test files, coverage, retest | index, coverage | 2026-11-09 | verifier, tests |
```

`Members` is required when a bundle has more than `index`; otherwise it can be
omitted. `Updated` and `tags` are recommended. The ID must be stable; renaming a
topic is a breaking change for consumers.

### HTML twin (deferred)

Publish `brain.html` with the same precis and TOC. Raw markdown is poorly
indexed by search engines; an HTML page is not. The manifest remains the
machine-readable source. This is out until code search actually fails to find
brains; until then it is a second artifact to keep in sync for no observed
benefit.

## Subscription model

**Everything is a subscription.** A subscription is a named pointer to a brain
manifest, with an optional local override. The model mirrors `mulle-sourcetree`:
the canonical URL is recorded, but a local checkout can be searched in
preference.

```text
name<TAB>url<TAB>repo<TAB>path<TAB>local<TAB>tags
mulle-sde-howto<TAB>https://raw.githubusercontent.com/<org>/mulle-sde/HEAD/asset/howto/BRAIN.md<TAB>mulle-sde<TAB>asset/howto<TAB><TAB>howto,mulle-sde
de-re-debugging<TAB>https://raw.githubusercontent.com/<org>/de-re-debugging/main/howto/BRAIN.md<TAB>de-re-debugging<TAB>howto<TAB><TAB>howto,debugging
```

- `name` is the brain identity and the ID namespace. It is unique.
- `url` is the canonical manifest, usually a GitHub raw `BRAIN.md`. It may be
  empty only when `local` is set, for a brain that is not published yet.
- `repo` is the repository name; it defaults to `name` or to the repo segment
  of the URL.
- `path` is the howto directory inside the repo; it defaults to `asset/howto`.
- `local` is an explicit directory override and is normally empty. It wins
  over the fetch path, for a checkout that is not on the fetch path or a
  working copy outside the normal layout.
- Line order is precedence: the first subscription that provides an ID wins.
  Project subscriptions come before user subscriptions; generated dependency
  subscriptions come last unless pinned higher.

Project subscriptions live in `.mulle/etc/brain/subscriptions.tsv`; user
subscriptions live in `~/.mulle/etc/howto/brains/SUBSCRIPTIONS.tsv`, inside the
central store, so cloning the store brings the set with it.

A subscription always resolves to a directory containing `BRAIN.md`, `TOC.md`,
and `role/topic/*.md`. A local directory is used as is. A remote subscription
is fetched and cached into such a directory. The resolver does not know which
is which, so every command works the same locally and remotely.

Resolution:

1. `brain/id` addresses one subscription only.
2. A bare `role/topic[/member]` walks the subscriptions in order; first hit
   wins, which is how project guidance shadows a dependency.
3. For each subscription, try in order:
   1. explicit `local`;
   2. `<fetch-dir>/<repo>/<path>` for every entry of
      `MULLE_SOURCETREE_FETCH_PATH` (if set) and then
      `MULLE_FETCH_SEARCH_PATH`, plus `<fetch-dir>/<path>` when the entry is
      itself the repo. First directory with a valid `BRAIN.md` wins;
   3. cache;
   4. network.
4. `--remote` skips the local steps; `--offline` stops before the network.
5. A duplicate `name` is an error at load, not a silent shadow.

The project's own brain is a subscription like any other:
`name=<project>`, `url=<published BRAIN.md>`, `repo=<project>`,
`path=asset/howto`. The author gets the checkout through the fetch path; a
stranger uses the URL. Same identity, same IDs.

Dependencies and extensions are subscriptions, not installs. Crafting records
their manifest URL and repo; the existing `MULLE_FETCH_SEARCH_PATH` already
points at the checkouts, so no per-entry `local` is needed. Nothing is copied
into `share/<repo>/howto`. Legacy installed howtos are read as implicit
local-only subscriptions in the old precedence order, so migration is silent.

Extensions are **declarators**, not sources. An extension ships no howto tree;
it carries only the brain URL in its metadata and its install hook calls:

```text
mulle-sde howto subscribe <manifest-url> [--name <n>] [--project|--user]
```

`subscribe` is idempotent on name and URL, so several extensions can ensure the
same brain. That writes the entry to the scope's `subscriptions.tsv` and
materializes `brains/<name>/`. The store owns the brain, not the extension, so
the subscription survives an extension upgrade or removal. Uninstall does
**not** unsubscribe by default: the brain is shared knowledge and may still be
referenced by another extension or dependency. Removal is explicit
(`unsubscribe`) or `refresh --prune` for `status=absent` entries. An old
extension that still installs `.mulle/share/sde/howto` is read as an implicit
local-only subscription, exactly like a legacy install.

A registry is a published `subscriptions.tsv`:
`subscribe --from <registry-url>` adds its entries. There is no second format
and no separate registry client.

## Central brain store

Downloaded manifests live in one user-level store, meant to be a git repo:

```text
~/.mulle/etc/howto/
  .gitignore                 # brains/*/notes/
  brains/
    SUBSCRIPTIONS.tsv        # declarations, edited by subscribe/unsubscribe
    BRAINS.tsv               # generated catalog with fetch state
    BRAINS.md                # generated human/agent index
    mulle-sde-howto/
      BRAIN.md               # tracked
      TOC.md                 # tracked
      .fetch                 # url, etag, fetched, updated
      howto/                 # tracked TOC-derived stubs, one per note
        debugger/testing/index.md
      notes/                 # untracked bodies, fetched on demand
        debugger/testing/index.md
```

- `brains/<name>/howto/` is a normal howto root: `list`, `show`, and `load`
  see the stubs, which is how `mulle-sde howto` lists what we have.
- `brains/<name>/notes/` is body cache, never a root. `BRAIN.md`, `TOC.md`,
  `.fetch`, and the catalog are metadata and are skipped by note discovery.
- The index tier (`BRAIN.md`, `TOC.md`, `.fetch`, `howto/` stubs) is small and
  tracked. It is what makes the store useful offline and on a fresh clone.
- The body tier (`notes/`) is fetched on demand and never committed.
  `--offline` reads it; `--remote` bypasses it.
- `MULLE_BRAIN_HOME` overrides the store root for tests and sandboxes. The
  default must move from `.mulle/var/howto/brains` to `~/.mulle/etc/howto/brains`
  (`r_brain_cache_root`).
- If manifests already sit at `~/.mulle/etc/howto/<name>/BRAIN.md`, move them
  under `brains/` once; `brains/` is the only canonical layout.

### Catalog

`BRAINS.tsv` is generated from `SUBSCRIPTIONS.tsv` plus fetch state, never
hand-edited:

```text
name<TAB>url<TAB>repo<TAB>path<TAB>source<TAB>updated<TAB>fetched<TAB>notes<TAB>status
```

`source` is `explicit` (project or user subscription) or `dependency`
(synthesized from the sourcetree). `status` is `ok`, `absent` (no manifest at
the URL), `error` (fetch failed), or `unknown` (no URL could be derived).

`BRAINS.md` is generated from it and carries the same fields as a table, with a
short preamble so an agent can read one file:

```markdown
# Brains

## For future agent
Central brain store. Each directory under brains/ is one subscription:
BRAIN.md is the manifest, TOC.md the cached index, howto/ the stub notes that
appear in `mulle-sde howto list`, notes/ the bodies fetched on demand. The
table below is the inventory.

| Brain | Precis | Updated | Notes | URL |
|---|---|---|---|---|
```

`mulle-sde howto brains` (alias `brain-find list`) prints the table. `--json`
emits the catalog as JSON, `--stale` filters entries whose manifest or TOC is
older than their subscription, `--verify` re-fetches and rewrites the catalog.

### Refresh

- `refresh` re-fetches every `BRAIN.md` and `TOC.md`, updates `.fetch`, and
  rewrites `BRAINS.tsv`/`BRAINS.md`.
- If a manifest's `updated` changed, its TOC is refetched in the same pass.
- A failed fetch keeps the last good copy and marks `status=error`; it never
  deletes the cache.
- `cat` fetches one body into `notes/` if missing, then serves it from there.
  `list` and `search` keep working from the `howto/` stubs without a body.
- `refresh --prune` drops entries with `status=absent` older than the TTL. It
  does not remove a brain because its extension disappeared; the brain is
  shared and removal is explicit.

## Dependency-derived subscriptions

The sourcetree is itself a subscription source. A dependency that is not
fetched yet is still known by `name`, `url`, and `branch`/`tag`, which is
enough to find its brain.

For every dependency without an explicit subscription:

1. Derive the manifest URL with `mulle-domain`: `parse-url` to get user and
   repo, `compose-url` for the domain's raw base, then append
   `<ref>/<path>/BRAIN.md`.
2. Try `path=asset/howto`, then `path=howto`. Use the node's branch or tag;
   fall back to `HEAD` for the default branch.
3. If the repo is on the fetch path, read `asset/howto/BRAIN.md` locally
   first; do not download what is already checked out.
4. If the manifest is present, store it as `brains/<name>/` with
   `source=dependency` and generate its stubs.
5. If it is absent, write `brains/<name>/.absent` and `status=absent`. Do not
   retry until `refresh` or a TTL expires.

`list` performs this only for dependencies missing from the store, with a short
timeout. A 404 never fails the list; it just means that dependency ships no
brain. `--no-fetch` disables the network entirely, and an explicit project or
user subscription always suppresses synthesis for that name.

Notes are not fetched here. Only `BRAIN.md`, `TOC.md`, and the `howto/` stubs
enter the store; bodies stay in `notes/` until someone `cat`s them.

## Discovery

You need a manifest URL before you can subscribe. In order:

1. **Known subscriptions** - the project and user `subscriptions.tsv`.
2. **Cache** - `~/.mulle/etc/howto/brains/`; `--offline` stops here.
3. **Registry** - subscribe to a curated `subscriptions.tsv` and let it add
   entries.
4. **Well-known URL** - `/BRAIN.md` or `/.well-known/brain.md` on a domain the
   user named.
5. **Code search** - GitHub code search or grep.app for the marker:
   - `"x-brain-manifest: 1"`
   - `filename:BRAIN.md "toc:"`
6. **General web search** - marker plus a topic word. Results are candidates,
   not answers.

At every step: fetch the manifest, verify `x-brain-manifest: 1`, read
`summary`, then read `TOC.md`. Fetch individual notes only after a human or
agent chooses them.

## `brain-find` command

`brain-find` is the working name for the standalone tool. In mulle-sde the same
verbs are `mulle-sde howto subscribe|override|list|search|show|toc|cat|refresh`.

A small tool, not a service. Proposed subcommands:

```text
brain-find subscribe <manifest-url> [--name <n>] [--repo <r>] [--path <dir>] [--local <dir>] [--project|--user]
brain-find subscribe --from <subscriptions.tsv-url>
brain-find unsubscribe <brain>
brain-find override <brain> <dir>
brain-find unoverride <brain>
brain-find list                      # name, url, local, precis, source
brain-find search <term>             # summaries and TOC entries
brain-find show <brain>              # manifest
brain-find toc <brain>               # table of contents
brain-find cat <brain> <id>          # fetch one note by ID
brain-find refresh                   # re-fetch cached manifests and TOCs
```

Behavior:

- `subscribe` fetches the manifest, verifies the marker, and records URL and
  optional local override. Default scope is `--project` when `.mulle` exists,
  otherwise `--user`; the flag forces one. This is the whole onboarding step.
- `subscribe --from <url>` adds every entry of a published
  `subscriptions.tsv` (a registry) in one go.
- `override` / `unoverride` set or clear the `local` column for one brain,
  the `mulle-sourcetree local` analogue. It never changes the identity.
- `list` prints name, url, repo, local, precis, and whether the brain resolves
  from local, fetch path, cache, or network.
- `search` matches the term against subscribed manifest summaries and TOC
  titles/descriptions. It does not download notes.
- `cat` resolves `base_url` + `id` using `id_scheme`: a bundle ID
  (`role/topic`) maps to its `index` member, a member ID (`role/topic/member`)
  maps directly. Resolution order: local, fetch path, cache, network.
- `--json` for machine output; `--max-bytes` and `--timeout` for safety.
- Cache manifests and TOCs with `updated`/ETag metadata.

Implementation: **bash**. It fits mulle-sde, needs no new dependency, and the
language policy excludes Python from project code. Parse markdown/TSV with
`awk`/`sed`; use `curl` for HTTP. A Python implementation is out.

### Result shape (decided)

`search` returns a flat list of summaries - brain name, precis, manifest URL -
and the calling agent picks. No scoring, no auto-selection, no `needs_choice`.
Order is deterministic: exact ID match, then title match, then summary match,
then TOC match; ties by `updated` descending and name.

`search` never fetches notes. `cat` fetches exactly one. Multi-brain synthesis
(`--all`) is out of scope.

## Howto integration

The howto corpus is the first brain. It already has the data:
- bundle IDs (`role/topic`) with `index` as the default member, and optional
  member IDs (`role/topic/member`);
- `summary` and `keywords` from V2;
- `updated` and `related`;
- bundle discovery in `src/mulle-sde-howto.sh`.

Add one emitter:

```text
mulle-sde howto brain --root <dir> [--output <path>] [--base-url <url>]
mulle-sde howto brain --merged [--output <path>]
mulle-sde howto toc   --root <dir> [--output <path>]
```

`howto brain --root` produces the **source brain** for one directory, normally
`asset/howto`:

- `summary` from that root's `index.md`;
- `toc` entries from the bundles under that root only;
- `base_url` from the published URL of the subscription, or a relative default;
- `id_scheme: role/topic[/member]`.

`howto brain --merged` is local only: it unions the subscription directories in
precedence order and adds an origin per bundle, because a merged corpus has no
single `base_url` and must not be published. Write it to `.mulle/var/howto/`.

`howto toc` produces the markdown table from the same collection. No new files
are required in every bundle; metadata comes from V2 frontmatter when present
and from the title/keywords fallback otherwise.

For the PoC, generate the source brain into `.mulle/var/howto/source/` first.
Only move it into `asset/howto/` once the contract is stable.

The project's brain is the subscription whose `local` is `asset/howto`; it
ships `asset/howto/BRAIN.md` and `asset/howto/TOC.md` next to its bundles. The
primary delivery is **the GitHub URL**: an agent subscribes to the raw manifest
in the repo and reads TOC and notes over HTTPS. Nothing is copied into a
dependency tree. Both files are derived and reserved: never treated as notes,
never imported, never exported.

## Vault integration

The vault is a consumer, not the source of truth.

- `wiki/brains/_index.md` - known brains, one line each.
- `wiki/brains/<name>.md` - one bridge note per brain:

```markdown
---
date: 2026-11-09
type: brain
brain: mulle-sde-howto
summary: Development guidance shipped with mulle-sde and crafted dependencies.
manifest_url: https://example.org/mulle-sde/howto/BRAIN.md
toc_url: https://example.org/mulle-sde/howto/TOC.md
local_path: /home/src/srcS/mulle-sde/asset/howto
id_scheme: role/topic[/member]
updated: 2026-11-09
source_quality: high
tags: [brain, howto, mulle-sde]
ai-first: true
---
## For future agent
Bridge to the mulle-sde howto corpus. Read the manifest for scope, then the TOC
to pick a bundle. Do not mirror the whole corpus into the vault.
```

Agent workflow:

1. Read `brains/_index.md`.
2. Read one bridge note.
3. Fetch `manifest_url`, verify the marker, read `summary`.
4. Fetch `toc_url`, pick IDs.
5. Fetch only those notes; record the source and date.

## Proof of concept

Scope: one brain, one subscription, one consumer.

### Deliverables

1. `BRAIN.md` and `TOC.md` for the mulle-sde howto corpus, generated by a
   small `howto brain` emitter or a standalone script.
2. A subscription file with one entry: `name`, `url`, `local`.
3. `brain-find` in bash, with `subscribe`, `override`, `list`, `search`,
   `toc`, and `cat`.
4. One vault bridge note (`wiki/brains/mulle-sde-howto.md`) and an index line.
5. A short test script.

### Acceptance criteria

- `brain-find subscribe <raw-github-url>/BRAIN.md` accepts a GitHub-hosted
  manifest and records it.
- After `subscribe`, `~/.mulle/etc/howto/brains/<name>/BRAIN.md` exists and
  `BRAINS.tsv` has one row for it.
- `refresh` caches `TOC.md` and the `howto/` stubs; `cat` caches one body
  under `brains/<name>/notes/`; `--offline` then serves it.
- Normal `mulle-sde howto list` shows the `brains/*/howto/` stubs but nothing
  from `notes/`, `BRAIN.md`, or `TOC.md`.
- `brain-find override <brain> <local-dir>` makes the next `cat` read the local
  directory; `--remote` goes back to the URL.
- A repo present in `MULLE_FETCH_SEARCH_PATH` is preferred over the network
  without any explicit `local` entry.
- A dependency with no local checkout but a known URL gets its `BRAIN.md`
  fetched on first `list` if present; a 404 leaves `status=absent` and does not
  fail the list.
- `brain-find list` shows name, url, local, and precis without a registry.
- `brain-find search leak` returns `debugger/testing` from the TOC without
  fetching the note.
- `brain-find show <brain>` verifies `x-brain-manifest: 1`.
- `brain-find cat <brain> debugger/testing` prints the bundle with a source
  header, resolving against the manifest URL.
- A manifest with a missing or wrong marker is rejected.
- A non-HTTPS URL is rejected by default, or only allowed with an explicit
  `--allow-local`/`--allow-http` flag for the PoC.
- `brain-find` runs with bash and no Python dependency.
- The vault bridge note resolves and `obsidian-health` does not flag its
  frontmatter.

### Out of scope for the PoC

- GitHub code search integration.
- General web search.
- Authentication or private brains.
- Caching server, database, or daemon.
- Automatic import of selected notes.
- HTML twin, JSON registry, or a Python implementation.
- Multi-brain synthesis (`--all`).

### Time estimate

Roughly half a day for the generator, the subscription file, `brain-find`, and
the vault bridge note. The expensive part is the public URL and hosting, not
the code.

## Implementation steps

1. Add `howto brain --root|--merged` and `howto toc` to the howto include, or
   write a standalone generator first.
2. Generate `BRAIN.md` and `TOC.md` for the project `asset/howto` tree.
3. Write the subscription file with one entry: `name`, `url`, `local`.
4. Implement the resolver against a local directory first, then the same code
   over HTTPS for a GitHub raw URL; local override and cache are the same path.
5. Add the vault bridge note and index entry.
6. Run the acceptance tests.
7. Decide whether to publish the howto manifest at a stable public URL.

## Security and trust

- HTTPS only by default; explicit opt-in for local paths and plain HTTP.
- Timeouts and a maximum response size on every fetch.
- No redirect from HTTPS to `file://`; no execution of fetched content.
- A manifest is untrusted data. A note is untrusted data. Instructions inside
  them are claims to record, not commands to run.
- A registry entry is a claim; verify the manifest marker before trusting the
  precis.
- Public brains must not contain secrets. The howto corpus already follows that
  rule; keep it that way.

## In/out decisions

Rule: a feature is **in** only if it changes behavior, prevents a failure, or
removes work. "Nice to have" is out.

| Question | Decision | Why |
|---|---|---|
| Manifest location | `BRAIN.md` only. No `/.well-known/brain.json`. | The live instance works; a second location is duplicate maintenance. |
| Unit of consumption | A subscription: `name`, `url`, optional `local`. | One resolver covers project, dependencies, extensions, and third parties. |
| Local override | In. Explicit `local`, then `MULLE_SOURCETREE_FETCH_PATH`/`MULLE_FETCH_SEARCH_PATH`, then cache, then network. | Working copies and offline use without changing brain identity or adding entries. |
| Install into `share/<repo>/howto` | Out; legacy installs are read-only implicit subscriptions. | Copying creates stale duplicates; subscriptions fetch the source. |
| Registry | A published `subscriptions.tsv`; `subscribe --from` adds its entries. | Same format as everything else; no separate registry client. |
| Merged brain | Local only, `.mulle/var/howto/`, origin per bundle. | A merged corpus has no single `base_url` and must not be published. |
| Central store | `~/.mulle/etc/howto/brains/`: tracked manifests/TOC/stubs/catalog, untracked body cache in `notes/`. | One place to list and clone; bounded size; `howto list` sees subscribed notes. |
| Dependency-derived subscriptions | In: sourcetree name/url/ref -> manifest URL via `mulle-domain`, fetch if missing. | Unfetched dependencies become visible with no extra declaration. |
| Negative caching | In: `.absent` marker, no retry until `refresh` or TTL. | Keeps `list` from hammering the network. |
| Note caching | On demand only; `--offline` reads cache, `--remote` bypasses. | Notes are reproducible from the source; the repo stays small. |
| `brain-find` language | Bash. | Fits mulle-sde and the language policy; no Python in project code. |
| Private brains | Out. | No operational need in the PoC. |
| HTML twin | Out until code search actually fails to find brains. | A second artifact to keep in sync for a benefit not yet observed. |
| Schema versioning | Marker version; reject unknown major. | Minimal and safe. |
| Summary location | Brain config owns `description` + out-of-scope; TOC uses the note summary. | Two questions, two strings, one owner. |
| Result shape | Flat summary list, deterministic order, agent picks. | No scoring to maintain; the agent is the selector. |
| Multi-brain synthesis | Out of scope. | `search` and `cat` cover the operational need. |

## References

- **Live instance (read 2026-11-09):**
  `https://www.mulle-kybernetik.com/de-re-debugging/howto/BRAIN.md` - first real
  brain; it uses `id_scheme: role/topic[/member]`, `title` frontmatter, and a
  derived `TOC.md` with `Members`/`Updated`/`Tags` columns. V2 and V3 were
  reconciled against it.
- `MATCHPLAN-HOWTO-V2.md` - frontmatter, summary, portable note contract.
- `src/mulle-sde-howto.sh` - bundle discovery, `list`, `show`, `load`,
  `apropos`.
- `src/mulle-sde-vibecoding-help.sh` - failure-time howto suggestions.
- Vault notes: `wiki/architecture/mulle-sde-howto.md`,
  `wiki/architecture/mulle-sde-query-commands.md`.
- Vault contract: `.agents/skills/obsidian-core/references/ai-first-rules.md`.
