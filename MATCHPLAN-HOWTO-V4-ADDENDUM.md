# MATCHPLAN: HOWTO v4 - Addendum 1 (Revision)

Status: revision of `MATCHPLAN-HOWTO-V4.md`; authoritative where it conflicts
Date: 2026-11-10
Owner: Nat
Basis: V4, and `mulle-howto` / `mulle-sde` as of 2026-11-10
Audience: the agent working on `mulle-sde` and `mulle-howto`

> **This is an addendum, not a rewrite.** Do not edit
> `MATCHPLAN-HOWTO-V4.md`. V4 keeps its text and its history. Where this file
> and V4 disagree, this file wins from 2026-11-10 on. Everything not mentioned
> here is unchanged.

## Why this revision

V4 assumes two things that the implementation and the kits do not support:

1. That subscription order can resolve the same note ID in two brains. A global
   store under `~/.mulle/etc/howto/brains/` cannot express a per-project or
   per-language choice, so "first provider wins" is an undeclared clobber.
2. That extensions ship no howto tree. The developer kits still ship one, so the
   old install-time copy still overwrites files.

The fix is not a new mechanism. It is: **the store is a set, not a stack**, and
**keywords are the only context scheme**.

## Revision rule

| V4 text | Status |
|---|---|
| `## Resolution` step 2, "walk subscriptions in order; the first that provides the ID wins" | Withdrawn; replaced by "No shadowing" below |
| `## Resolution` step 1, `brain/prefix` narrows the search | Unchanged |
| `## Extensions`, "ships no howto tree" | Unchanged as a requirement; now it must be made true (Change 3) |
| Everything else | Unchanged |

## Change 1: No shadowing in the store

Subscriptions are an unordered set for resolution. The same
`role/topic[/member]` in two brains is **two valid notes**, not a conflict.

- `show` / `cat` with `brain/` present: resolve inside that brain only.
- `show` / `cat` without `brain/` and exactly one provider: resolve as today.
- `show` / `cat` without `brain/` and more than one provider: print each
  candidate as `brain/id` plus its summary on stderr, exit non-zero. Do not pick
  one.
- `search`: return every match, each qualified as `brain/id`, grouped or sorted
  by `brain/id`. No dedupe by ID, no ranking, no order column.
- `refresh` reports duplicate IDs as **information**, not an error. Both
  corpora are legitimate.

Implementation notes:

- `src/mulle-sde-howto.sh:871` `r_collect_bundle_entries` currently keeps the
  first root for a key (`:928`). Replace "first wins" with "collect all, then
  resolve by rule above". `:831` `r_collect_howto_roots` still yields roots in
  glob order; that order must stop being semantically meaningful.
- No order column in `SUBSCRIPTIONS.tsv`, and no `priority` field.

Worked example, C and ObjC styleguides:

```text
mulle-sde howto search "styleguide"        # both brains, qualified
mulle-sde howto search "c styleguide"      # the C brain
mulle-sde howto search "objc styleguide"   # the ObjC brain
mulle-sde howto show objc/coder/file-organization
```

## Change 2: Keywords are the only context scheme

Do not add `language`, `audience`, or `scope` to `BRAIN.md`, the subscription
record, or the catalog. V3 had those fields; this revision keeps V4's minimal
record. Context is a keyword.

The scheme already exists and is author-declared, not extracted from prose:

| Stage | Behavior | Reference |
|---|---|---|
| Source | frontmatter `keywords:` wins, `<!-- Keywords: -->` is the fallback | `src/mulle-sde-howto.sh:794` |
| TOC | bundle `index.md` keywords become the TOC `Tags` column | `:5426`, `:5585` |
| Store stub | TOC `Tags` becomes the stub `keywords:` | `src/mulle-howto-lib.sh:727`, `src/mulle-sde-howto.sh:4553` |
| Canonicalization | `obj\|objective-c\|objectivec\|objective_c` -> `objc`, `c++\|cxx\|cc\|cpp\|cplusplus` -> `cpp` | `:1588` |
| Vocabulary | `mulle-sde howto keywords` lists the aggregate set | `:2709` |
| Project query | query split into tokens, all must match, matches name/title/keywords | `:1612`, `:1764` |

Authoring rule: a bundle index declares the bundle's keywords, including its
language token (`c`, `objc`, ...). A note without frontmatter may use the HTML
comment; the comment is a fallback, not a second scheme.

Two fixes are required.

### 2a. TOC harvests the whole bundle

Today only `index.md` is harvested, so member keywords are invisible
(`coder/dependencies/advanced.md` has `tarball`, `archive`, but every stub
inherits the index keywords). Change `src/mulle-sde-howto.sh:5426` to:

1. collect `r_extract_keywords` for `index.md` and every member of the bundle;
2. canonicalize each token (`:1588`);
3. lowercase, dedupe, and sort;
4. write the union into the TOC `Tags` cell (`:5464`, `:5585`).

Regenerating a brain is the publisher's job; existing TOCs do not change until
their publisher regenerates them. Do not post-process stubs in the consumer.

### 2b. Store search matches project search

`mulle-howto search` is currently one term, case-sensitive, raw substring over
`id:summary:keywords` (`src/mulle-howto-search.sh:91`). That makes `c` match
everything and `objective-c` miss `objc`. Change it to:

- accept one query argument, split on whitespace and commas (same tokens as
  `mulle-sde howto search`);
- lowercase and canonicalize each token;
- require all tokens (AND), matching a token exactly against the stub
  `keywords` list and case-insensitively with word boundaries against the
  qualified ID and summary;
- emit `brain/id`, updated, and summary, sorted by `brain/id`.

The store-side and project-side searches must agree on tokenization,
canonicalization, and AND semantics. A single-term query stays a valid special
case.

The project side already ANDs tokens (`r_matches_keyword`, `:1612`), but it
matches the display name and title by case-insensitive substring
(`grep -q -i`). Apply the same word-boundary rule there: a token matches a
keyword token exactly, and matches the ID/summary/title only at word
boundaries. Without that, `c` still matches every title containing a `c`.

## Change 3: Kits publish a brain, payload install is a goal

V4 already says an extension ships no howto tree (`:253`). That is now a
required outcome, not an assumption about current kits.

- `mulle-objc-developer`, `mulle-c-developer`, and `mulle-sde-developer`
  generate `BRAIN.md` + `TOC.md` from their `share/sde/howto` trees at release
  time (the `mulle-sde howto brain` publisher, `:5182`), then publish the
  manifest. The extension declares the manifest URL; the install hook only
  subscribes it.
- Install, upgrade, and `extension freshen` must not copy howto payloads into
  `.mulle/share/sde/howto`. No howto files are rewritten, so the old
  last-writer-wins clobber disappears by construction.
- `mulle-sde howto` reads the store only (`r_collect_howto_roots`, `:831`).
  Stale project howto roots are legacy and must not be re-added.

Consequence: C and ObjC styleguides coexist as two brains. They do not replace
each other; the agent selects with a keyword (Change 2).

## Change 4: Catalog and reporting

- `BRAINS.tsv` columns are unchanged: `name,url,source,updated,notes,status`.
- `refresh` reports duplicate IDs across brains as information (stderr or a
  report section), exit 0.
- Do not add `tags` to the catalog as a requirement. `.fetch` already carries
  them; the stub keywords are what search uses.

## Acceptance criteria

1. Two brains provide `coder/file-organization`:
   - `search "styleguide"` lists both, each as `brain/id`;
   - `search "c styleguide"` returns only the C brain;
   - `search "objc styleguide"` returns only the ObjC brain;
   - `show coder/file-organization` lists both candidates and exits non-zero;
   - `show objc/coder/file-organization` resolves.
2. `search "c"` does not match unrelated notes; `search "objective-c"` matches
   `objc`.
3. A member-only keyword (`tarball` from `advanced.md`) is findable in the store
   after TOC regeneration.
4. Installing an extension leaves no files under `.mulle/share/sde/howto`;
   upgrade/freshen rewrite nothing; the brain is subscribed.
5. `refresh` on a store with duplicate IDs reports them and exits 0.

## Out of scope

- Editing `MATCHPLAN-HOWTO-V4.md`.
- New manifest or subscription fields (`language`, `audience`, `scope`,
  `priority`).
- Registry, discovery, per-project scopes, or a daemon.
- Changing the `role/topic[/member]` ID scheme.

## Decision table

| Question | Decision | Why |
|---|---|---|
| Resolution order | None; subscriptions are a set | A global store cannot express per-project precedence |
| Same ID in two brains | Two valid notes, `brain/id` or candidates | Both scopes are legitimate; qualification is the answer |
| Context | Keyword tokens | Flexible, already implemented, no schema growth |
| TOC keywords | Union of all bundle members | Member keywords must be searchable |
| Store search | Same tokenizer as project search | One behavior, not two |
| Kits | Publish a brain, declare the URL | Removes payload copies and the clobber |
| Payload install | Removed | Goal, not a legacy path |
| Duplicate report | Informational | Both corpora are valid |
