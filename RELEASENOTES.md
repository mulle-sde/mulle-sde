## 3.10.1

* a new shared command allows reuse of dependency build products across repositories, reducing craft times
* help AI to prevent common -D passing mistakes in vibecode mode
* in vibecoding mode `mulle-sde commands` (and `mulle-sde -v help`) no longer advertise the build directory commands (`dependency-dir`, `addiction-dir`, `kitchen-dir`, `stash-dir`, `libexec-dir`) or the `dependency-ls`/`-open`/`-tree`/`-exec`/`-eval` helpers, because AIs use them to poke around in `dependency/`, `stash/` and `kitchen/` instead of the proper tools; a stale build is diagnosed with `mulle-sde verify` (now in the main help) and dependency problems with `mulle-sde dependency doctor`
* `mulle-sde check` now targets the native platform by default (when it is enabled) and accepts `--platform <name>`, so an enabled cross platform no longer hijacks the fast syntax check
* new `mulle-sde dependency doctor` diagnoses duplicate and superfluous dependencies: it flags direct dependencies that are also inherited (embedded or header-only dependencies marked `no-actual-build`/`no-actual-link` are exempt, since declaring them directly is what embeds them), warns when different parents define the same dependency differently (a definition excluded on this platform via `only-platform-*`/`no-platform-*` is ignored, as is a clib URL whose `@version` is already selected by the branch), reports duplicate direct entries, checks the direct dependency order (`mulle-objc-tools` must be the last dependency, only `mulle-testallocator` may follow it; at most one `*-startup` library, and it must come before `mulle-objc-tools`; `mulle-testallocator` must be the very last dependency), warns when a `no-share-shirk` amalgamation does not come before a regular dependency providing the same library, and reports UUIDs that more than one nodeline uses (this uses `mulle-sourcetree`'s own configuration resolution, where `etc` supplants `share`, so the published copy of a node is not reported even when the `share` config still carries the tag of the last release; fix a collision with `mulle-sourcetree reuuid <node>`), and reports dependencies that an amalgamation squats: sourcetree never fetches those because the amalgamation provides them, but a consumer that does not alias the amalgamation will link against a standalone library that is never built; the doctor names the squatted library, the providing amalgamation and the declaring parent, and suggests `mulle-sde dependency set <name> aliases <owner>,<name>`. None of this changes the sourcetree; the doctor fetches dependencies the walk found missing (disable with `--no-fetch`, projects without dependencies and dependencies excluded on this platform are diagnosed as-is) and refuses to give a clean bill of health when it could not walk the whole tree, because the diagnosis would not be authoritative. The walk visits every nodeline, so that exact duplicate declarations are visible, but never re-enters a sourcetree, so the doctor stays about as fast as a fetch instead of visiting every node once per path (which made it take minutes on a large tree); the diagnosis itself deduplicates by node definition. `--fix-uuid` fixes duplicate UUIDs in the local sourcetree (never in a dependency's sourcetree) with `mulle-sourcetree reuuid`, reports what is left and exits non-zero when issues remain; a UUID that is only duplicated inside dependency sourcetrees is a property of those dependencies, so it is printed as a warning and does not affect the exit status. A dependency sourcetree whose whole config is a copy of nodelines seen earlier is scanned too, so a copied config cannot hide a collision
* new `mulle-sde dependency freshen <name>` updates an existing dependency from the project of the same name in `MULLE_FETCH_SEARCH_PATH`, deriving nodetype, URL, tag, branch and marks like `dependency add <name>` does, but keeping the node's position in the sourcetree, its UUID and the surrounding comments; without a name it freshens every dependency that has a local project and skips the rest, while a named dependency whose project cannot be found locally is left untouched and makes the command exit non-zero
* in vibecoding mode, `mulle-sde test` without a test directory now explains that the project is not test-driven and suggests `mulle-sde craft` or `mulle-sde run`, instead of only reporting a missing test directory
* `mulle-sde api list` now shows all dependencies by default, so agents no longer need `--all`; use `--flat` for the old top-level-only view
* new `mulle-sde freshen <file>` regenerates a single project file (e.g. `AGENTS.md`) from the installed extensions without touching other files












* dependency-dir (and other *-dir commands) now pass their options through to mulle-craft, so `--configuration` is honored instead of being dropped and silently falling back to Debug
* `mulle-sde add` reports the actual file extension in its "No matching template" error, instead of the empty `-e` option value
* `mulle-sde test` with a plain `test/` directory no longer fails with `Unknown clean target "<project>"` when automatic clean is enabled; it falls back to the `project` clean domain instead of the project name











feature: add platform support guards, syntax check, and expanded API exploration

* new `mulle-sde check` (also `craft --check`) runs a fast syntax/type check with -fsyntax-only, without linking
* `mulle-sde api` now scans crafted dependency headers and gains a `classes` command plus optional class/library arguments and `--class`/`--library` filters for symbols, functions, methods and factories
* `mulle-sde dependency add` supports `--amalgamated` and `--clibmode` (copy, deep-copy, hardlink, symlink); amalgamated clib deps default to manifest-src-only copy and land under the project source dir
* new `mulle-sde clean shared` explicitly removes the opt-in shared dependency store (kept out of tidy/gravetidy)
* projects can declare ``MULLE_SDE_SUPPORTED_PLATFORMS`` / ``MULLE_SDE_UNSUPPORTED_PLATFORMS`;` craft skips hosts that are not supported unless a platform was requested explicitly
* howto keyword matching canonicalizes dialect spellings (obj/objc, c++/cpp) and finds keyword lists on any line
* dependency renames are applied data-driven and idempotently on upgrade, with a new v3.9 -> v3.10 migration renaming CMake includes (InstallCMakeInclude -> AddSubdirectorySupport, InstallCMakePackage -> FindPackageSupport, InstallRpath -> Rpath)
* **BREAKING**: removed the `mulle-sde find` command alias


## 3.9.1

* `MULLE_SDE_REFLECT_CALLBACKS=NONE` now explicitly disables reflect callbacks (useful for fresh CI checkouts lacking the generated .mulle/share/monitor callbacks)


## 3.9.0



* new dependency comment sub-command


## 3.8.0



* new dependency comment sub-command
