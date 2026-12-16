### 3.10.1


* `mulle-sde craft` (and the `test craft` step) now accept a cross compiler root configured with `mulle-sde platform set `<platform>` root `<dir>`` as a valid toolchain, instead of only looking for `/opt/mulle-clang-project-`<platform>``
* cross-platform builds such as Emscripten no longer abort with a "no toolchain" diagnostic when such a root is set
















* mulle-objc-tools (the ObjC compiler, crafted last) must be the last
  dependency; only mulle-testallocator may follow it
* at most one *-startup library, and it must come before mulle-objc-tools
* mulle-testallocator (which overrides malloc) must be dead last









feature: let dependency freshen refresh all local dependencies



feature: add dependency freshen and close a duplicate UUID blind spot

  the project of the same name in `MULLE_FETCH_SEARCH_PATH,` deriving nodetype,
  URL, tag, branch and marks like `dependency add `<name>``, but applying them
  with `mulle-sourcetree set` so the node keeps its position, UUID and the
  surrounding comments. A node whose project cannot be found locally is left
  untouched and the command exits non-zero.
  sourcetree whose whole config consists of nodelines that the walk
  deduplicated away is still scanned for duplicate UUIDs. The UUID report
  also lists all occurrences, not just the first two.



feature: add mulle-sde dependency doctor --fix-uuid



feature: point duplicate UUID fixes at mulle-sourcetree reuuid


feature: extend `mulle-sde dependency doctor` with new diagnostics and a faster walk

* report UUIDs that identify more than one nodeline, since commands like `mulle-sourcetree remove` and the share/etc config merge would otherwise act on the wrong node
* report dependencies that a `no-share-shirk` amalgamation squats, naming the squatted library, the providing amalgamation and the declaring parent, and suggest `mulle-sde dependency set `<name>` aliases `<owner>`,`<name>``
* no longer mistake a squatted dependency for an unfetched one, since fetching it could never change anything
* walk now deduplicates by nodeline, so large sourcetrees are diagnosed in about fetch time instead of minutes
* announce the sourcetree walk before it starts, instead of staying silent for a long time




* test projects created before `TEST_PROJECT_URL/NODETYPE/TAG` were persisted now upgrade without writing literal `<||...|>` template tokens that leave the sourcetree unexpandable
* `TEST_PROJECT_URL` is now derived from the project under test when missing, preferring the public GitHub remote so the committed test config keeps working on CI
* once a sourcetree has been restored from the previous configuration, the remaining templates are no longer regenerated, which previously failed when re-adding nodes that already existed



* mulle-sde upgrade no longer writes literal `<|...|>` template tokens into the sourcetree config, which previously left the project unable to fetch its dependencies
* test project settings `(TEST_PROJECT_URL,` `TEST_PROJECT_NODETYPE,` `TEST_PROJECT_TAG)` are now persisted, so the test project's sourcetree template expands correctly on a later upgrade
* when a template still cannot be expanded, the previous sourcetree config is kept and a warning is shown, instead of writing a broken config


feature: make dependency doctor authoritative and extend product and search

* `mulle-sde dependency doctor` now fetches dependencies the walk finds missing and walks again, so its diagnosis is authoritative; `--no-fetch` opts out
* the doctor no longer flags embedded or header-only dependencies (`no-actual-build`/`no-actual-link`) as superfluous, ignores definitions excluded on this platform, reports self-referential nodes, and refuses a clean bill of health while dependencies remain unfetched
* `mulle-sde recheck` now recrafts dependencies before the syntax check, and `check --clean` cleans only the default domains
* `mulle-sde product` lists all products (newest built first), finds every executable a project built, accepts `--configuration`, and supports framework products
* `mulle-sde search add` accepts `api:`/`howto:`/`docs:` path prefixes, and each search subcommand now has its own usage
* `apropos` is deprecated in favour of `mulle-sde search --api` / `--howto`
* `mulle-sde dependency add` pins the compatibility channel tag (e.g. `latest-0.42`) derived from the repository's latest release instead of plain `latest`


feature: add search command for the shared documentation index

* new `mulle-sde search` command queries project and dependency howtos, API docs, and self-added documents through a persistent index
* vector (embedding) search with automatic fallback to textual search when the backend or embeddings are unavailable
* subcommands: add, create, deps, doctor, global, index, list, show/cat, status and update/refresh
* query syntax supports howto:/api:/docs: kind prefixes, +required / -excluded terms and "exact phrases"
* options for scope control (--project/--no-project, --deps/--no-deps, --repo, --all, --global) and output (--json, --plain, --explain)


feature: dependency doctor, freshen, inspect backend and howto v4

## 3.9.1

* `MULLE_SDE_REFLECT_CALLBACKS=NONE` now explicitly disables reflect callbacks (useful for fresh CI checkouts lacking the generated .mulle/share/monitor callbacks)


## 3.9.0



* new dependency comment sub-command


## 3.8.0



* new dependency comment sub-command
