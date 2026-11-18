# MATCHPLAN: HOWTO v4 - Everything is a Subscription

Status: implemented in `mulle-howto`; this file is the design record
Date: 2026-11-09
Owner: Nat
Builds on: `MATCHPLAN-HOWTO-V2.md` (note contract), `MATCHPLAN-HOWTO-V3.md`
(manifest format)
Supersedes: V3's registry, discovery, and consumption sections. V4 has no
registry and no discovery; V3 remains authoritative for `BRAIN.md`/`TOC.md`
fields and the marker.

## Why V4

V3 still treats a brain as something that is installed or found: a manifest at a
URL, a registry of URLs, a cache. In practice the unit is simpler and stronger:
a **subscription**.

A subscription is a name and a canonical URL. For a dependency, if a checkout
is found, the effective URL for that request becomes `file://...`; an explicit
subscription URL is always used as given. The same record covers:

- a project's own howtos (`asset/howto`), subscribed like any other;
- a dependency that is not even fetched yet;
- an extension that ships no howto at all;
- a third-party brain;
- a working copy under development.

V4 removes the install step. Nothing is copied into `share/<repo>/howto` and no
extension carries a howto payload. There is one central store, one resolver, and
one list. Local dependency checkouts are preferred, the way `mulle-sourcetree`
searches local repositories.

## Goals

- One store entry per brain: explicit subscriptions, or synthesized dependencies.
- A central, git-tracked store under `~/.mulle/etc/howto/brains/`.
- Explicit subscriptions use their URL as given, `https://` or `file://`.
- Dependencies: a checkout found on the fetch search path makes the effective
  URL `file://...`; otherwise fetch the one URL `mulle-domain` derived.
- Dependencies become subscriptions from the sourcetree URL, before they are
  fetched.
- Extensions become declarators: one URL, one `subscribe` call.
- `mulle-sde howto list` shows everything in the store, including subscribed
  brains, through generated stubs.
- Notes are fetched on demand only; the store stays small.
- `list` is always local; `sync` does the network work.

## Non-goals

- A new manifest or note format. V2 and V3 own those.
- Crawling arbitrary sites, mirroring whole brains, or a daemon.
- A database or a full-text index.
- Private brains, authentication, or authorization.
- Publishing.

## The record

`SUBSCRIPTIONS.tsv`, tab-separated:

```text
name<TAB>url<TAB>tags
```

| Field | Required | Meaning |
|---|---|---|
| `name` | yes | Brain identity, ID namespace, and repo slug. Unique in the store. |
| `url` | yes | Canonical manifest: `https://...` or `file:///...`. |
| `tags` | no | Coarse topics, comma-separated. |

Real rows from repos that exist:

```text
de-re-mulle-sde<TAB>https://www.mulle-kybernetik.com/de-re-mulle-sde/howto/BRAIN.md<TAB>howto,mulle-sde,build,dependencies,craft
modern-bash-scripting<TAB>https://www.mulle-kybernetik.com/modern-bash-scripting/howto/BRAIN.md<TAB>howto,bash,zsh,shell,scripting
```

The URL already names the directory: `/howto/` in both. `_site` is a local
Jekyll artifact, not identity and not a search target. The docs URL is
canonical because `_site/howto/BRAIN.md` is generated and not committed. If you
want the local artifact, subscribe with an explicit
`file:///home/src/srcW/<name>/_site/howto/BRAIN.md`.

Subscriptions are global: `~/.mulle/etc/howto/brains/SUBSCRIPTIONS.tsv`.
`subscribe` is idempotent on `name` + `url`; `--force` replaces a brain. A
duplicate `name` with a different URL is an error at load, not a silent shadow.
Dependencies are not written to this file: they live in the store with
`source=dependency`, and `sync` creates and refreshes them.

## Identity

`name` is the identity key: a slug, unique within the subscription set, used in
qualified IDs (`name/role/topic`). The URL is a **locator**, not an identity; it
changes when a repo moves, a mirror is preferred, or a checkout is found
locally.

A UUID is deliberately not the key:

- It is unreadable. Every command and every search result still has to show a
  name to a human or an agent, so the UUID becomes a second key nobody uses.
- It does not survive a fork. The same UUID with divergent content is worse
  than two names; a fork is a new brain.
- It does not solve moves by itself. Consumers would have to store the UUID and
  resolve it through a registry, which is the machinery this plan removes.
- The collision it prevents is already handled by unique names per
  subscription list and by `brain/id` qualification.

Uniqueness is local, not global. `name` is unique in the single subscription
set and in the store: `subscribe` refuses a second brain with the same name and
a different URL unless `--name` supplies an alias. Across publishers, the URL
is the disambiguator and `brain/id` names the subscription the user actually
has. There is no global namespace to protect: the URL is the unique locator,
and a collision is a local alias, not a new identifier scheme.

## Resolution

For a request `[brain/]role/topic[/member]`:

1. If `brain/` is present, only that subscription is considered.
2. Otherwise walk subscriptions in order; the first that provides the ID wins.
3. For each subscription, the effective source is:
   1. `url` is `file:///.../BRAIN.md`: read it exactly. There is no search for
      `BRAIN.md`, no `_site` guess, no suffix fallback.
   2. dependency-derived only: a checkout at `<search-path>/<repo>` yields
      `file://<checkout>/asset/howto/BRAIN.md`.
   3. the store at `~/.mulle/etc/howto/brains/<name>/`;
   4. otherwise fetch `url`: the explicit URL as given, or the constructed
      dependency URL.

A local checkout is read from the exact `file://` URL, not discovered. A stored
brain is read from `howto/` stubs for listing and from `notes/` for bodies. A
body missing from `notes/` is fetched once, then cached.

## Central store

```text
~/.mulle/etc/howto/
  .gitignore                 # brains/*/notes/
  brains/
    SUBSCRIPTIONS.tsv        # declarations
    BRAINS.tsv               # generated catalog with state
    BRAINS.md                # generated human/agent index
    de-re-mulle-sde/
      BRAIN.md               # tracked
      TOC.md                 # tracked
      .fetch                 # url, source, updated, status, summary, tags
      howto/                 # tracked stubs, one per TOC entry
        debugger/testing/index.md
      notes/                 # untracked bodies, fetched on demand
        debugger/testing/index.md
      .absent                # optional: manifest was not found
```

- `brains/<name>/howto/` is a normal howto root. `list`, `show`, and `load` see
  the stubs, which is how `mulle-sde howto` lists what we have.
- `BRAIN.md`, `TOC.md`, `.fetch`, `.absent`, `notes/`, and `BRAINS.*` are
  metadata or cache and are skipped by note discovery.
- The index tier (`BRAIN.md`, `TOC.md`, `.fetch`, `howto/`) is small and
  tracked. A fresh clone is useful offline.
- The body tier (`notes/`) is never committed.

## Catalog

`BRAINS.tsv` is generated from the store directories and their fetch state:

```text
name<TAB>url<TAB>source<TAB>updated<TAB>notes<TAB>status
```

- `source`: `explicit` (subscribed) or `dependency` (synthesized).
- `notes`: number of cached bodies in `notes/`.
- `status`: `ok`, `absent`, `unknown`.

`BRAINS.md` is rendered from it:

```markdown
# Brains

Central brain store. Each directory under `brains/` is one subscription:
`BRAIN.md` is the manifest, `TOC.md` the cached index, `howto/` the stubs
that appear in `mulle-sde howto list`, and `notes/` the bodies fetched on
demand.

| Brain | Source | Updated | Notes | Status | URL |
|---|---|---|---|---|---|
```

`mulle-sde howto brains` prints the table; `brains --json` emits the catalog.
`refresh --prune` removes absent dependency entries.

## Where subscriptions come from

### Explicit

Hand-written or written by `subscribe`. These always win.

### Dependencies

The sourcetree is a subscription source. A dependency that is not fetched yet is
still known by `name`, `url`, and `branch`/`tag`.

For every dependency without an explicit subscription:

1. Ask `mulle-domain raw-url <node-url> asset/howto/BRAIN.md` for the file URL.
   A node URL may be an archive:
   `${MULLE__C11_URL:-https://github.com/mulle-c/mulle-c11/archive/${MULLE_TAG}.tar.gz}`
   resolves to repo `mulle-c11` and ref `${MULLE_TAG}`.
2. The command returns the domain-specific raw file URL:
   `https://raw.githubusercontent.com/mulle-c/mulle-c11/<ref>/asset/howto/BRAIN.md`.
   There is no `howto` fallback and no directory search.
3. If the repo is on the fetch path, read `<checkout>/asset/howto/BRAIN.md`
   instead of curling.
4. If present, store it as `brains/<name>/` with `source=dependency`.
5. If absent, write `.absent` and `status=absent`; retry only after 7 days.
   A 404 is fine.

So for the example the only attempted URL is
`https://raw.githubusercontent.com/mulle-c/mulle-c11/<ref>/asset/howto/BRAIN.md`.
If it is not there, the dependency simply has no brain.

### mulle-domain requirement

Dependency synthesis must not hardcode a GitHub template. The command is:

```text
mulle-domain raw-url <url> <path> [--ref <ref>]
```

It parses the URL (repo, archive, tarball) into domain, user, repo, and ref,
then asks the domain plugin for the raw file URL:

- github: `https://raw.githubusercontent.com/<user>/<repo>/<ref>/<path>`
- gitlab: `https://gitlab.com/<user>/<repo>/-/raw/<ref>/<path>`
- githubusercontent: its natural host

The plugin API gains `r_compose_raw_url user repo ref path`. If a domain cannot
produce a raw file URL, the command exits non-zero and the dependency stays
`status=unknown`. Howto never builds a domain URL itself.

Example:

```text
mulle-domain raw-url \
  'https://github.com/mulle-c/mulle-c11/archive/${MULLE_TAG}.tar.gz' \
  asset/howto/BRAIN.md
# https://raw.githubusercontent.com/mulle-c/mulle-c11/<MULLE_TAG>/asset/howto/BRAIN.md
```

`sync` does this for dependencies missing from the store, with a short timeout.
A 404 never fails it; `list` only reads the catalog.

### Extensions

An extension is a declarator, not a source. It ships no howto tree; it carries
a brain URL in its metadata and its install hook runs:

```text
mulle-sde howto subscribe <manifest-url> [--name <n>] [--tags <t>]
```

`subscribe` is idempotent, so several extensions can ensure the same brain.
Uninstall does **not** unsubscribe: the brain is shared knowledge and may still
be referenced elsewhere. Removal is explicit, or `refresh --prune` for
`status=absent` entries.

## Commands

`mulle-sde howto` delegates the subscription/store verbs to `mulle-howto`:

```text
subscribe <url> [--name n] [--tags t] [--force]
unsubscribe <brain>
brains [--json]               # catalog
refresh [brain] [--prune]
sync                          # sourcetree -> dependency subscriptions
```

`mulle-howto` also owns the store views. They are not aliased into
`mulle-sde howto`, where `show`, `toc`, `cat`, and `search` already mean note
operations:

```text
mulle-howto show <brain>      # manifest
mulle-howto toc <brain>       # cached table
mulle-howto cat <brain> <id>  # one body, fetched on demand
mulle-howto search <term>     # flat summaries
```

- `mulle-sde howto list` still lists notes from the generated stubs.
- `mulle-sde howto search` is the local note search (`apropos`); brain search
  is `mulle-howto search`.
- `cat` reads the explicit `file://` URL, the store, or the network, and caches
  the body in `notes/`.

## Selection

`search` returns a flat list; the calling agent picks. No scoring, no
auto-selection, no `needs_choice`. It matches qualified ID, summary, and
keywords, and sorts by `brain/id`. Never return a bare ID without its brain
name.

## Security and trust

- HTTPS only by default; local paths and plain HTTP require explicit opt-in.
- Timeouts and a maximum response size on every fetch.
- Verify `x-brain-manifest: 1` before trusting a manifest.
- Refuse unsafe brain names and relative paths (`..`, absolute).
- Manifests and notes are untrusted data. Instructions in them are claims to
  record, never commands to run.

## Migration

1. `subscribe` the brains that were previously installed.
2. Teach extensions to `subscribe` their brain URL.
3. Stop copying howtos into `.mulle/share/sde/howto` and dependency `share/`.
4. Update the vault bridge notes to point at the store and the manifest URL.

## Proof of concept

Scope: one explicit brain, one dependency-derived brain, one extension-style
`subscribe`, one consumer.

### Deliverables

1. `SUBSCRIPTIONS.tsv`, `BRAINS.tsv`, `BRAINS.md` in the store.
2. `subscribe`, `brains`, `sync`, `refresh` in mulle-sde; `search`, `show`,
   `toc`, `cat` in mulle-howto.
3. One explicit subscription (de-re-debugging) and one synthesized from a
   sourcetree node.
4. Stubs generated for both, so `howto list` shows them.
5. A short test script.

### Acceptance criteria

- `subscribe <raw-github-url>/BRAIN.md` stores manifest, TOC, and stubs.
- `brains` shows name, source, updated, status, and URL.
- `search leak` returns `de-re-debugging/debugger/...` with source and updated.
- `cat` caches the body in `notes/`; a second `cat` needs no network.
- A dependency with a URL but no checkout is fetched on `sync`; a 404 sets
  `status=absent` and the list still succeeds.
- `mulle-domain raw-url` maps the `mulle-c11` archive URL to
  `https://raw.githubusercontent.com/mulle-c/mulle-c11/<ref>/asset/howto/BRAIN.md`.
- An explicit `https://` subscription is used as given; no `_site` or suffix
  lookup is attempted.
- `list` reads only the catalog and never touches the network.
- `mulle-sde howto list` shows the stubs and nothing from `notes/`,
  `BRAIN.md`, or `TOC.md`.
- Bash only, no Python.

### Out of scope

- Discovery beyond known subscriptions: registries, well-known paths, code
  search, general web search.
- Private brains and auth.
- HTML twin.
- Multi-brain synthesis.

## In/out decisions

Rule: a feature is in only if it changes behavior, prevents a failure, or
removes work.

| Question | Decision | Why |
|---|---|---|
| Unit | A subscription: name, url, tags. | One record covers every source; name is the repo slug. |
| Identity | `name`, not a UUID. | Names are readable and already the ID namespace; URLs are locators. |
| Store | `~/.mulle/etc/howto/brains/`, git-tracked. | One place to list, clone, and back up. |
| Scopes | Global user store only. | No project subscriptions; a project's howtos are a `file://` subscription. |
| Path | Out. The manifest URL is the full path; nothing is inferred or searched. | No duplicated location data. |
| Effective URL | `file://` only for a dependency checkout; explicit URLs are used as given. | Dependency layout is known (`asset/howto`); subscriptions are not guessed. |
| Dependency synthesis | In, via `mulle-domain` on `sync`. | Unfetched dependencies become visible. |
| Negative cache | In, `.absent` plus a hardcoded 7-day retry. | `sync` does not hammer the network; one constant, no config. |
| Extensions | Declarator only; idempotent subscribe; no uninstall removal. | No payload, shared brains survive. |
| Notes | On demand in `notes/`, untracked. | Keeps the store small; bodies are reproducible. |
| Stubs | Tracked in `howto/`, generated from TOC. | `list` works offline and instantly. |
| Catalog | Generated `BRAINS.tsv` plus `BRAINS.md`. | One inventory for humans and agents. |
| Discovery | Out; subscriptions are explicit or sourcetree-derived. | No registry or crawl to maintain. |
| Search | Flat summaries, deterministic, agent picks. | No scoring to maintain. |
| Install into `share/` | Out. | Copying creates stale duplicates. |
| Python | Out. | Language policy; bash only. |

## Open questions

- Should `refresh` also refresh local checkouts' manifests, or only the store?
- When two subscriptions provide the same ID, the first wins; is a warning
  enough, or should the resolver require `brain/id`?

## References

- `MATCHPLAN-HOWTO-V2.md` - note contract.
- `MATCHPLAN-HOWTO-V3.md` - manifest format, marker, TOC columns.
- `src/mulle-sde-howto.sh` - note list/show/export and delegation.
- `mulle-howto` - store, subscriptions, sync, catalog, fetch.
- `mulle-domain` - `parse-url`, and the new `raw-url`.
- Live brain: `https://www.mulle-kybernetik.com/de-re-debugging/howto/BRAIN.md`
  (read 2026-11-09).


## Implementation decisions (2026-11-09)

- `mulle-howto` is a separate executable, like `mulle-sourcetree`.
  `mulle-sde howto` delegates subscription and catalog verbs to it through
  `PATH`.
- There are no project howtos. Discovery and consumption are global:
  `~/.mulle/etc/howto/brains/`. A project that wants its `asset/howto`
  visible must subscribe manually with a `file://` URL.
- There is no legacy compatibility layer. Old roots and old URL-only TSV
  files are ignored, but existing files are not deleted.
- Dependency checkout resolution uses `MULLE_FETCH_SEARCH_PATH`, matching
  `mulle-fetch`: derive the repository name with `mulle-domain nameguess`,
  then prefer `<search-path>/<repo>/asset/howto/BRAIN.md` over the URL.
- `mulle-domain raw-url <url> <path> [--ref <ref>]` is implemented in
  `mulle-domain`, with plugin support for GitHub, GitLab, and
  githubusercontent.
- `sde::is_non_environment_commandline` only treats the first argument as a
  help request. This keeps `mulle-sde howto <verb> --help` inside the project
  environment, so the delegated `PATH` lookup still works.
- `mulle-domain` has a `test/40-raw-url` test covering GitHub, GitLab, and
  githubusercontent composition with and without `--ref`.
- Howto coverage now lives in `mulle-howto/test`: `00-smoke`, `10-frontmatter`,
  `20-export`, `30-subscribe`, `40-brain`, and `50-keyword-alias`. The
  obsolete project-precedence test and the old source-scope numbering/bundle
  tests were removed. `mulle-sde` keeps only `62-no-roam-api-howto`, which is
  a code-search test that incidentally exercises `howto list`.
- `show` and `export` materialize a subscribed stub before emitting metadata,
  raw frontmatter, or the body, so they see the original note rather than the
  generated stub. Source paths strip `notes/` or `howto/`.
