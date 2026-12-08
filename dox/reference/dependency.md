# mulle-sde dependency - Complete Reference

## Quick Start
Manage project dependencies including third-party libraries, frameworks, and remote source files. Handles fetching, building, and integrating dependencies into your C/C++/Objective-C project.

## All Available Options

### Basic Options (in usage)
- `add`: Add a dependency to the sourcetree
- `binaries`: List all binaries in the built dependencies folder
- `doctor`: Diagnose duplicate and superfluous dependencies
- `duplicate`: Duplicate a dependency for OS-specific settings
- `craftinfo`: Change build options for a dependency
- `etcs`: List all etc files in the built dependencies folder
- `export`: Export dependency as script command
- `fetch`: Fetch dependencies (same as `mulle-sde fetch`)
- `freshen`: Update a dependency from its local project
- `get`: Retrieve dependency settings from the sourcetree
- `headers`: List all headers in the built dependencies folder
- `libraries`: List all libraries in the built dependencies folder
- `list`: List dependencies in the sourcetree (default)
- `mark`: Add marks to a dependency in the sourcetree
- `move`: Reorder dependencies in the sourcetree
- `rcopy`: Copy dependency from another project with sourcetree
- `remove`: Remove a dependency from the sourcetree
- `set`: Change dependency settings in the sourcetree
- `shares`: List all share files in the built dependencies folder
- `stashes`: List downloaded dependencies
- `source-dir`: Find the source location of a dependency
- `unmark`: Remove marks from a dependency in the sourcetree

### Advanced Options (hidden)

#### Dependency Type Detection
- **Automatic dialect detection**: When no `--c` or `--objc` flag is provided, the system automatically detects the dependency type based on naming conventions:
  - Names starting with uppercase letters → Objective-C
  - Names with underscores or lowercase → C
  - Names containing "StartUp" or "-Startup" → Startup libraries

#### URL Enhancement System
- **Environment variable substitution**: URLs are automatically enhanced with environment variables for flexible versioning:
  - `${PROJECTNAME_URL}`: Base URL override
  - `${PROJECTNAME_TAG}`: Version/tag override  
  - `${PROJECTNAME_BRANCH}`: Branch override
  - `${PROJECTNAME_NODETYPE}`: SCM type override

#### Hidden Mark Categories
**C-specific marks** (auto-applied with `--c`):
- `no-import`: Uses `#include` instead of `#import`
- `no-all-load`: Enables cherry-picked symbol loading
- `no-cmake-loader`: Disables ObjC loader for C code
- `no-cmake-searchpath`: Prevents header flattening
- `singlephase`: Assumes old-fashioned C build process

**Objective-C-specific marks** (auto-applied with `--objc`):
- `no-singlephase`: Assumes mulle-objc compatibility

**Framework-specific marks** (auto-applied with `--framework`):
- `singlephase`: Frameworks can't do multiphase builds
- `no-cmake-add`: No framework info needed
- `no-cmake-all-load`: Can't force-load frameworks
- `no-cmake-inherit`: Framework linking isolation
- `only-framework`: Marks as macOS framework

**Embedded dependency marks** (auto-applied with `--embedded`):
- `no-build`: Skip building
- `no-header`: No header processing
- `no-link`: No library linking
- `no-share`: No shared resources
- `cmake-inherit`: CMake configuration inheritance
- `cmake-searchpath`: CMake search path setup

#### Special URL Patterns
- **Local project detection**: Single argument without URL assumes local project in `MULLE_FETCH_SEARCH_PATH`
- **GitHub shorthand**: `--github user/repo` expands to full GitHub URL
- **clib projects**: `clib:user/repo` automatically sets embedded mode
- **Version templating**: URLs with `${MULLE_TAG}` get automatic substitution

### Environment Control

#### Core Environment Variables
- `MULLE_FETCH_SEARCH_PATH`: Colon-separated paths for local project discovery
  - **Default**: Current directory and parent directories
  - **Set with**: `export MULLE_FETCH_SEARCH_PATH="/path1:/path2"`
  - **Use case**: Local development with sister projects

- `MULLE_USERNAME`: Default username for GitHub/GitLab shorthand URLs
  - **Default**: System username
  - **Set with**: `export MULLE_USERNAME="mygithubuser"`
  - **Use case**: Consistent GitHub project references

- `MULLE_SOURCETREE_TO_C_INCLUDE_FILE`: Controls automatic header inclusion
  - **Default**: ON
  - **Set with**: `export MULLE_SOURCETREE_TO_C_INCLUDE_FILE=OFF`
  - **Use case**: Disable automatic header generation

- `MULLE_SOURCETREE_TO_C_PRIVATEINCLUDE_FILE`: Controls private header inclusion
  - **Default**: ON
  - **Set with**: `export MULLE_SOURCETREE_TO_C_PRIVATEINCLUDE_FILE=OFF`
  - **Use case**: Prevent private headers from being exposed

#### Project-specific Variables
- `${PROJECTNAME}_URL`: Override dependency URL
- `${PROJECTNAME}_TAG`: Override dependency tag/version
- `${PROJECTNAME}_BRANCH`: Override dependency branch
- `${PROJECTNAME}_NODETYPE`: Override SCM type (git/tar/zip)

#### Amalgamated clib dependencies
```bash
# Add an embedded clib dependency using manifest-src-only copying.
mulle-sde dependency add --amalgamated \
   clib:owner/repository

# Select recursive clib installation explicitly when needed.
mulle-sde dependency add --amalgamated \
   --clibmode deep-copy \
   clib:owner/repository
```

`--amalgamated` applies the embedded/amalgamated marks and defaults clib
fetching to `clibmode=copy`. If no `--address` is supplied, the dependency
is added below the expanded `${PROJECT_SOURCE_DIR:-src}/` directory while
its environment identifiers remain based on the dependency name. This copies
only the files listed in the package's `clib.json` `src` array. Use
`--clibmode deep-copy` to invoke recursive `clib install` behavior instead.
The generated clib URL wraps the `*` default as `@${MULLE_BRANCH:-*}`; the
separate per-dependency branch variable can override it without carrying a
redundant `:-*` fallback.

## Hidden Behaviors Explained

### Automatic URL Construction

#### GitHub Projects
```bash
# Automatic expansion
mulle-sde dependency add zlib
# Becomes: https://github.com/${MULLE_USERNAME}/zlib/archive/latest.tar.gz

# With specific user
mulle-sde dependency add --github madler zlib
# Becomes: https://github.com/madler/zlib/archive/latest.tar.gz
```

#### Domain Shorthand System
```bash
# GitLab shorthand
mulle-sde dependency add --gitlab user/repo
# Bitbucket shorthand  
mulle-sde dependency add --bitbucket user/repo

# Generic domain handling
mulle-sde dependency add --domain gitlab --user myuser --repo myproject
```

### Mark Inheritance System

#### Automatic Mark Application
When adding dependencies, marks are automatically applied based on:
1. **Dialect detection** (C vs Objective-C)
2. **Naming patterns** (startup libraries)
3. **URL type** (framework vs library)
4. **Build configuration** (embedded vs external)

#### Mark Composition Rules
```bash
# Startup library detection
mulle-sde dependency add MyStartup
# Automatically adds: all-load,singlephase,no-intermediate-link,no-dynamic-link,no-header,no-cmake-inherit

# Embedded source
mulle-sde dependency add --embedded --address src/vendor \
  --marks "no-clobber,no-share-shirk" \
  clib:user/project
```

### Version Flexibility System

#### Environment-based Versioning
```bash
# Flexible version control
export ZLIB_TAG=1.2.11
mulle-sde dependency add 'https://zlib.net/zlib-${ZLIB_TAG}.tar.gz'

# Branch switching
export OPENSSL_BRANCH=OpenSSL_1_1_1-stable
mulle-sde dependency add --branch ${OPENSSL_BRANCH} openssl
```

#### Latest Version Detection
```bash
# Automatic latest version detection
mulle-sde dependency add --latest openssl
# Queries remote repository for latest tag
```

### Local Project Integration

#### Sister Project Discovery
```bash
# With MULLE_FETCH_SEARCH_PATH="/home/user/projects"
cd /home/user/projects/myproject
mulle-sde dependency add sisterproject
# Discovers ../sisterproject and creates symlink dependency
```

#### File-based Dependencies
```bash
# Local file dependencies
mulle-sde dependency add file:///path/to/local/project
# Creates symlink-based dependency without fetching
```

## Practical Examples

### Common Hidden Usage Patterns

#### Advanced Dependency Configuration
```bash
# Add with specific build flags
mulle-sde dependency add --marks "singlephase,no-cmake-loader" \
  --fetchoptions "--depth=1" \
  https://github.com/user/project.git

# Add embedded clib with custom address
mulle-sde dependency add --embedded --address src/vendor \
  --marks "no-clobber,no-share-shirk" \
  clib:user/project
```

#### Platform-specific Dependencies
```bash
# Add dependency excluding specific platforms
mulle-sde dependency add --marks "platform-excludes:windows" \
  https://github.com/unix-only/project.git

# Set platform exclusions after adding
mulle-sde dependency set libfoo platform-excludes "windows,android"
```

#### Private Dependencies
```bash
# Add private dependency (headers not exposed)
mulle-sde dependency add --private internal-lib
# Equivalent to: --marks "no-public"

# Check private status
mulle-sde dependency get internal-lib marks | grep -q "no-public"
```

### Environment Variable Overrides

#### Development Overrides
```bash
# Override all GitHub URLs for local development
export GITHUB_USERNAME=myfork
export GITHUB_DOMAIN=github.enterprise.com

# Version pinning across project
export ZLIB_TAG=1.2.11
export OPENSSL_TAG=1.1.1w

# Branch-based development
export FEATURE_BRANCH=experimental
mulle-sde dependency add --branch ${FEATURE_BRANCH} myproject
```

#### Cross-compilation Setup
```bash
# Target-specific dependencies
export MULLE_FETCH_SEARCH_PATH="/opt/cross-deps/arm64:/opt/cross-deps/x86_64"

# Platform-specific URLs
export MULLE_PLATFORM=ios
mulle-sde dependency add --domain ios-framework UIKit
```

### Complex URL Patterns

#### Archive with Version Substitution
```bash
# PostgreSQL with flexible versioning
mulle-sde dependency add \
  --c \
  --address postgres \
  --tag 11.2 \
  --marks singlephase \
  'https://ftp.postgresql.org/pub/source/v${POSTGRES_TAG}/postgresql-${POSTGRES_TAG}.tar.bz2'

# Override version via environment
export POSTGRES_TAG=12.1
```

#### Git with Custom Configuration
```bash
# Shallow clone with specific branch
mulle-sde dependency add \
  --branch develop \
  --fetchoptions "--depth 1 --single-branch" \
  https://github.com/user/project.git
```

## Troubleshooting

### Dependency Doctor

`mulle-sde dependency doctor` walks the complete sourcetree, including the
sourcetrees of the dependencies, and reports structural problems. When the
walk finds dependencies that are not fetched yet, it fetches them and walks
again (see `--no-fetch`), so that the diagnosis is authoritative. The walk
visits every nodeline, so that a duplicate declaration is visible even when
two nodelines are identical, but never re-enters a sourcetree it has already
entered. That keeps the doctor as fast as a fetch even on a large tree. The
diagnosis itself deduplicates by node definition, so a dependency that
different parents define differently is still visited once per definition,
which is what the conflict check needs:

- **Superfluous direct dependencies**: a dependency is listed directly in the
  project, but is also inherited from another dependency. The direct entry is
  usually redundant. If the direct entry differs from the inherited one, the
  doctor reminds you that dependency order matters: a direct entry that comes
  after its parent may not have its marks applied. An embedded or header-only
  dependency (marked `no-actual-build` or `no-actual-link`) is exempt, because
  declaring it directly is what embeds it.
- **Conflicting inherited dependencies**: two parents request different
  definitions (nodetype, URL, tag, branch or fetchoptions) for the same
  dependency. This is a definite warning. If the parents agree, the shared
  dependency is normal and is not reported. A definition that is excluded on
  this platform (`only-platform-*` / `no-platform-*`, for example the `tar`
  `dlfcn-win32` on Linux) is not part of the diagnosis at all, and a clib URL
  whose `@version` is already selected by the branch (`clib:user/repo@mulle`
  with branch `mulle` vs. `clib:user/repo` with branch `mulle`) fetches the
  same source, so neither is reported as a conflict.
- **Duplicate direct dependencies**: the same dependency is listed more than
  once in the project sourcetree.
- **Duplicate UUIDs**: a UUID identifies exactly one nodeline and must be
  unique, otherwise `mulle-sourcetree remove` and the merge of the `etc` and
  `share` configurations act on the wrong node. The doctor reports a UUID that
  is used by more than one nodeline, naming both declarations and the
  sourcetrees they come from. It uses `mulle-sourcetree`'s own configuration
  resolution, where `.mulle/etc/sourcetree/config` supplants
  `.mulle/share/sourcetree/config`, so the published copy of a node is seen
  only once and is not reported, even when the `share` config still carries
  the tag of the last release. Fix one of the nodes with
  `mulle-sourcetree reuuid <node>` in the sourcetree that the report names,
  then reset the database. A UUID that is only duplicated inside the
  sourcetrees of dependencies is a property of those dependencies: it is
  reported as a warning, not as an issue of this project, and the exit status
  is not affected, because this project cannot fix it.
- **Amalgamation ordering**: two nodes provide the same library (same
  basename), and one of them is marked `no-share-shirk` (an amalgamation).
  The `no-share-shirk` entry must come first, so that it can squat the shared
  space before the other entry is fetched. If the regular entry comes first,
  the wrong library may be fetched and linked. This is the same kind of
  duplicate-name check as the star test, just for amalgamations.
- **Dependency order**: mulle-sde builds the direct dependencies from top to
  bottom, which gives a few rules that a config cannot express. The doctor
  reports them:
  - `mulle-objc-tools` is the ObjC compiler and must be the last dependency.
    Only `mulle-testallocator` may follow it.
  - A project uses at most one `*-startup` library. If there is one, it must
    come before `mulle-objc-tools`.
  - `mulle-testallocator` overrides memory allocation and must be the very
    last dependency.

  Only nodes that are actually built take part: a `none` (system library),
  `local` (craftinfo) or `file` node is not a dependency, and neither is a
  node marked `no-dependency`. Reorder with
  `mulle-sde dependency move <name> to bottom`.
- **Unfetched dependencies**: a dependency could not be fetched, so its
  subtree could not be walked. The doctor says so and does not claim a clean
  bill of health, because the diagnosis would be incomplete. A dependency that
  is excluded on this platform (for example `dlfcn-win32`, which carries
  `only-platform-mingw,only-platform-windows`, on Linux) is never fetched, so
  it is not reported as unfetched and does not trigger a fetch.
- **Squatted dependencies**: a `no-share-shirk` amalgamation (for example
  `MulleWebFoundation` embedding `src/MulleZlib`) squats the share space of a
  library that another dependency lists on its own (`MulleCurl` listing
  `MulleZlib`). Sourcetree therefore never fetches or builds the standalone
  library and it is not a missing dependency either. But the generated build
  of the consumer only knows what to link from its own sourcetree, so unless
  the consumer aliases the amalgamation it searches for a standalone library
  that will never exist: the craft fails at link time. The doctor names the
  squatted library, the amalgamation that provides it and the declaring
  parent, and suggests
  `mulle-sde dependency set <name> aliases <owner>,<name>`. Once the alias is
  in place the diagnosis is silent.

A project without dependencies (or without a sourcetree at all) has nothing
to fetch and is diagnosed as-is.

The doctor is read-only with respect to the sourcetree, unless a fix option
is given. A fix option only ever changes the local sourcetree, never the
sourcetree of a dependency, and it reports what is left afterwards.

```bash
# Human readable report
mulle-sde dependency doctor

# Fail in CI when an issue is found
mulle-sde dependency doctor --strict

# Give duplicate UUIDs in the local sourcetree a fresh UUID
mulle-sde dependency doctor --fix-uuid

# Do not fetch missing dependencies (may be incomplete)
mulle-sde dependency doctor --no-fetch

# Keep the report short
mulle-sde dependency doctor --no-tips --no-uuid

# Pass options through to mulle-sourcetree walk
mulle-sde dependency doctor -- --configuration Release
```

Options:

- `--strict`: exit with a non-zero status if any issue is found
- `--fix-uuid`: give duplicate UUIDs in the local sourcetree a fresh UUID
  (via `mulle-sourcetree reuuid`, which keeps comments and node order), then
  report what is left. A duplicate that also involves the sourcetree of a
  dependency only fixes the local side; the dependency is never touched. A
  duplicate that exists only in dependency sourcetrees is not an issue of
  this project and is not fixed. A fix run that leaves issues behind exits
  non-zero, so a caller cannot mistake it for success
- `--no-fetch`: do not fetch missing dependencies (the diagnosis may then be
  incomplete)
- `--no-tips`: do not print the tips (tips only appear in vibecoding mode and
  only when issues were found)
- `--no-uuid`: do not print UUIDs in the report

### Dependency Freshen

`mulle-sde dependency freshen <name>` updates an existing node from the
project with the same name in `MULLE_FETCH_SEARCH_PATH`. It derives the
nodetype, URL, tag, branch and marks exactly as `dependency add <name>` does
for a local project, but applies them with `mulle-sourcetree set`, so the node
keeps its position in the sourcetree, its UUID and the surrounding comments.
Use it after a project moved to another repository owner or changed its tag
scheme, without losing the node's place in the tree.

The project must be found locally. If it is not, the node is left untouched
and the command exits non-zero, so a batch freshen cannot silently skip a
node. Several names are processed in turn and one failure does not stop the
others.

Without a name, every dependency in the local sourcetree is considered and
only those whose project is in `MULLE_FETCH_SEARCH_PATH` are refreshed; the
rest are skipped quietly, because that is the normal case for most
dependencies. The command then summarizes how many were freshened and how
many were skipped. This is the usual way to refresh a checkout after pulling
a set of sibling projects.

Because the fields are the ones `dependency add` would derive, the marks are
replaced wholesale: project-specific marks such as `only-platform-*` are not
preserved. Add them again with `mulle-sde dependency mark` if they are still
wanted.

```bash
# Refresh every dependency that has a local project
mulle-sde dependency freshen

# Refresh from ../MulleFoundation/MulleObjCLinuxFoundation
mulle-sde dependency freshen MulleObjCLinuxFoundation
```

### When to Use Hidden Options

#### Dependency Resolution Issues
```bash
# Library not found during linking
mulle-sde dependency set mylib aliases "mylib,mylib2,libmylib"

# Header not found during compilation
mulle-sde dependency set mylib include "mylib/mylib.h"

# Platform-specific linking
mulle-sde dependency set mylib platform-excludes "windows"
```

#### Build System Conflicts
```bash
# CMake conflicts with Objective-C frameworks
mulle-sde dependency add --framework --marks "no-cmake-add,no-cmake-inherit" \
  /System/Library/Frameworks/Foundation.framework

# C libraries in Objective-C projects
mulle-sde dependency add --c --marks "no-import,no-cmake-loader" \
  https://github.com/c-library/zlib.git
```

#### Embedded Source Management
```bash
# Prevent clobbering during updates
mulle-sde dependency add --embedded --marks "no-clobber,no-share-shirk" \
  --address src/vendor/mylib \
  https://github.com/user/mylib.git

# Exclude from build system
mulle-sde dependency add --embedded --marks "no-build,no-link,no-header" \
  src/data-only-assets
```

### Debugging Unexpected Behavior

#### Verbose Dependency Analysis
```bash
# List detailed information
mulle-sde dependency list --json --raw

# Check specific dependency settings
mulle-sde dependency get zlib aliases
mulle-sde dependency get zlib include

# Export dependency configuration
mulle-sde dependency export zlib
```

#### Environment Variable Inspection
```bash
# Check active environment variables
env | grep -E "(MULLE_|PROJECT_)" | sort

# Test URL resolution
mulle-sde dependency add --dry-run --plain https://github.com/user/project.git
```

#### Mark Analysis
```bash
# List all marks for a dependency
mulle-sourcetree get myproject marks

# Add/remove specific marks
mulle-sde dependency mark myproject singlephase
mulle-sde dependency unmark myproject no-singlephase
```

### Cross-Platform Considerations

#### macOS Framework Handling
```bash
# Proper framework dependency setup
mulle-sde dependency add --framework \
  --marks "singlephase,no-cmake-all-load,no-cmake-inherit,only-framework" \
  /System/Library/Frameworks/CoreFoundation.framework
```

#### Windows-specific Configuration
```bash
# Handle Windows library naming
mulle-sde dependency set mylib aliases "mylib,mylib.dll,libmylib"

# Exclude Windows-specific dependencies on Unix
mulle-sde dependency add --marks "platform-excludes:windows,linux,bsd" \
  windows-specific-lib
```
