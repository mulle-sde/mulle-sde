# FEATURE REQUEST: Consolidate `mulle-sde dependency find` with `mulle-inspect code find`

## Summary

`mulle-sde dependency find` is a read-only lookup command with three types
(`api`, `library`, `symbol`), but its behavior has drifted from the newer
`mulle-inspect`-backed `mulle-sde code find`.

The old command requires an exact filename. As a result,
`mulle-sde dependency find library foo` reports `Nothing found` even when the
dependency is installed as `libfoo.a` and the link line correctly contains
`-lfoo`. `mulle-sde code find library foo` already resolves the platform
library prefix/suffix and returns `libfoo.a`.

There should be one find implementation, or `dependency find` should be a
compatibility shim to the `mulle-inspect` path.

## Motivation / real case

In a custom-build dependency test, the dependency was `fakefoo`, installing
`libfoo.a` and `foo.h`, with:

```bash
mulle-sde dependency set fakefoo aliases foo
mulle-sde dependency set fakefoo include foo.h
```

`mulle-sde link-args` correctly showed `-lfoo`, but:

```text
$ mulle-sde dependency find library foo
Nothing found

$ mulle-sde dependency find library libfoo.a
.../dependency/Debug/lib/libfoo.a

$ mulle-sde code find library foo
.../dependency/Debug/lib/libfoo.a

$ mulle-sde code find library libfoo.a
.../dependency/Debug/lib/libfoo.a
```

This is exactly the debugging path a user or agent follows when a header,
symbol, or library is missing. The old command gives a false negative at the
moment the user needs the mapping from link name to installed artifact.

`mulle-sde code find -h` also fails with `Missing name argument` instead of
printing usage, so the newer path currently has no discoverable help.

`dependency find symbol` is documented as "just a quick hack, and does not work
well". `mulle-inspect` now provides `code search`, `code symbol`, and `api` as
better readers.

## Proposed behaviour

1. **Single implementation.** Make `mulle-sde dependency find` delegate to
   `mulle-sde code find` / `mulle-inspect code find`, or move the improved
   implementation into `dependency find` and make `code find` the same code
   path. Keep `api`/`h`/`l`/`s` as compatibility aliases.

2. **Alias-aware lookup.** `dependency find library <alias>` should consult the
   dependency's `aliases` setting; `dependency find api <include>` should
   consult `include`. At minimum, accept both the actual filename and the
   alias/include name, and report the dependency that provides the file.

3. **Useful output.** Include the dependency name/address, path, type, and
   configuration/platform. Add `--json`, `--all` (all matches instead of the
   first), `--dependency <name>`, `--configuration`, and `--platform` filters.
   For symbols, return `file:line`, declaration kind, and provider, not just
   the first header that contains the word.

4. **Real symbol search.** Replace the header-grep "quick hack" with
   `mulle-inspect code search` / `code symbol` (roam/ctags), or `nm` for
   libraries. Avoid matching a symbol name inside comments. If the richer
   tools are unavailable, fall back to the current heuristic with a warning.

5. **Do not auto-craft.** `dependency find` currently runs `mulle-sde craft`
   when the dependency directory is missing. A read-only find should not
   mutate or craft by default. Return a clear "dependencies not crafted; run
   `mulle-sde craft`" error, or add an explicit `--craft` opt-in. This matches
   `mulle-inspect`'s "never crafts, fetches, or modifies" contract.

6. **Help and overlap.** Add `-h`/`--help` handling to `mulle-inspect code find`
   and `mulle-sde code find`. Document that `mulle-sde code find` is the
   preferred surface and `dependency find` is a compatibility alias. If the
   old command is retained, emit a deprecation warning pointing at
   `mulle-sde code find`.

7. **Tests.** Cover alias/include resolution, actual filenames, no-match, `-h`,
   no-craft behavior, JSON output, and equivalence between
   `mulle-sde dependency find` and `mulle-sde code find`.

## Notes

- `mulle-inspect` is the low-level reader used by `mulle-sde api`,
  `mulle-sde code`, and `mulle-sde symbol`. It never crafts, fetches, or
  modifies a project; build orchestration stays in `mulle-sde`.
- The current `mulle-sde dependency find` implementation lives in
  `src/mulle-sde-dependency.sh` (`find_main`, `r_find_symbol`).
- The `mulle-inspect` implementation lives in
  `mulle-inspect/src/mulle-inspect-code.sh` (`inspect::code::find`). It already
  tries `lib<name>.a`, `lib<name>.so*`, and glob fallbacks for libraries.
- `dependency find symbol` and `mulle-inspect code find symbol` both currently
  return a header path, not a symbol location. Prefer `mulle-sde code search
  <symbol>` or `mulle-sde code symbol` for symbols; the find command should
  make that distinction explicit.
