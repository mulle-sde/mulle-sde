#! /usr/bin/env bash
#
#   Copyright (c) 2026 Nat! - Mulle kybernetiK
#   All rights reserved.
#
#   Redistribution and use in source and binary forms, with or without
#   modification, are permitted provided that the following conditions are met:
#
#   Redistributions of source code must retain the above copyright notice, this
#   list of conditions and the following disclaimer.
#
#   Redistributions in binary form must reproduce the above copyright notice,
#   this list of conditions and the following disclaimer in the documentation
#   and/or other materials provided with the distribution.
#
#   Neither the name of Mulle kybernetiK nor the names of its contributors
#   may be used to endorse or promote products derived from this software
#   without specific prior written permission.
#
#   THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
#   AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
#   IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
#   ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
#   LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
#   CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
#   SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
#   INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
#   CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
#   ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
#   POSSIBILITY OF SUCH DAMAGE.
#
MULLE_SDE_SEARCH_SH="included"


sde::search::usage()
{
   [ "$#" -ne 0 ] && log_error "$*"

   SEARCH_USAGE_NAME="${MULLE_USAGE_NAME:-mulle-sde} search"

   COMMON_OPTIONS="\
   --json               : machine-readable output
   --limit <n>          : maximum number of documents (default: 10)
   --no-update          : query without updating documents first
   --plain              : ungrouped pipe-separated output
   --textual            : skip vector search, use textual search only"

   HIDDEN_OPTIONS="\
   --all                : ignore scope and search every source
   --api                : same as api:
   --db <path>          : database path (default: ~/.mulle/var/docsearch/index.db)
   --deps               : include dependency howtos and API docs (default)
   --docs               : same as docs:
   --explain            : show score, chunks, and term hits per result
   --force              : replace an existing search database (create)
   --global             : also add global howto brains
   --howto              : same as howto:
   --kind <kind>        : howto, api, or docs (repeatable; list too)
   --model <name>       : embedding model (default: nomic-embed-text)
   --n <n>              : textual ranking candidates for fusion (default: 50)
   --no-deps            : skip dependency documentation
   --no-project         : skip the current project
   --no-rerank          : same as --textual
   --project            : include current project (default)
   --repo <name>        : add repo to query scope (repeatable)
   --url <url>          : Ollama base URL
   --vector-n <n>       : vector KNN candidates for fusion (default: 200)"

   COMMON_ENVIRONMENT="\
   MULLE_SEARCH              : path to the mulle-search executable
   MULLE_SDE_SEARCH_DB       : default database path"

   HIDDEN_ENVIRONMENT="\
   MULLE_SEARCH_SQLITE_VEC   : path to the sqlite-vec extension
   MULLE_SEARCH_VECTOR_N     : vector KNN candidates (default: 200)"

   cat <<EOF >&2
Usage:
   ${SEARCH_USAGE_NAME} [options] <term> ...
   ${SEARCH_USAGE_NAME} <command> [options] [<args> ...]

   Without a command, update project and dependency documents, then search the
   database. Missing vectors are embedded automatically; if that fails, the
   query falls back to textual search.

Examples:
      ${SEARCH_USAGE_NAME} howto:memory
      ${SEARCH_USAGE_NAME} howto: api: memory
      ${SEARCH_USAGE_NAME} docs:mmap
      ${SEARCH_USAGE_NAME} howto:+memory -mapping
      ${SEARCH_USAGE_NAME} show howto:MulleAudio/debugger/mulle-audio
      ${SEARCH_USAGE_NAME} add ./notes.md
      ${SEARCH_USAGE_NAME} add ./asset/dox
      ${SEARCH_USAGE_NAME} deps
      ${SEARCH_USAGE_NAME} global

Commands:
   add <path> ...       : add files or directories to the search database
   create               : create an empty search database
   deps [<repo>]        : refresh dependency howtos and API docs
   doctor               : diagnose database, vector, and embedding setup
   global [<brain>]     : add global howto brains to the search database
   index                : add vectors for chunks that do not have any
   list                 : list searchable document selectors
   show, cat <selector> : print the document selected by a search result
   status               : show database, chunk, and vector state
   update, refresh      : refresh project and dependency documents

Search terms:
   Bare terms are OR-ed. +term requires, -term excludes, "phrase" is exact.
   Prefix a term with howto:, api:, or docs: to restrict its result kinds.
   Prefixes are additive: howto: api: memory searches both kinds.

Options:
EOF

   (
      printf "%s\n" "${COMMON_OPTIONS}"
      if [ "${MULLE_FLAG_LOG_VERBOSE}" = 'YES' ]
      then
         printf "%s\n" "${HIDDEN_OPTIONS}"
      fi
   ) | LC_ALL=C sort >&2

   if [ "${MULLE_FLAG_LOG_VERBOSE}" != 'YES' ]
   then
      echo "      (\`${MULLE_USAGE_NAME:-mulle-sde} -v search help\` for more options)" >&2
   fi

   cat <<EOF >&2

Environment:
EOF

   (
      printf "%s\n" "${COMMON_ENVIRONMENT}"
      if [ "${MULLE_FLAG_LOG_VERBOSE}" = 'YES' ]
      then
         printf "%s\n" "${HIDDEN_ENVIRONMENT}"
      fi
   ) | LC_ALL=C sort >&2

   exit 1
}

sde::search::query_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} search"

   cat <<EOF >&2
Usage:
   ${usage_name} [options] <term> ...
   ${usage_name} query [options] <term> ...

   Update project and dependency documents, then search the database. Missing
   vectors are embedded automatically; if embedding fails, the query falls back
   to textual search.

Terms:
   howto:memory        search howtos
   api:memory          search API docs
   docs:mmap           search project docs
   +term               require term
   -term               exclude term
   "exact phrase"      phrase search

Options:
   --all               : search every source, ignoring project/dependency scope
   --api               : restrict to API docs
   --db <path>         : database path
   --docs              : restrict to project docs
   --explain           : show score, chunks, and term hits
   --howto             : restrict to howtos
   --json              : machine-readable output
   --kind <kind>       : howto, api, or docs (repeatable)
   --limit <n>         : maximum number of documents (default: 10)
   --model <name>      : embedding model (default: nomic-embed-text)
   --n <n>             : textual ranking candidates for fusion (default: 50)
   --no-rerank         : same as --textual
   --no-update         : query without updating documents first
   --plain             : ungrouped pipe-separated output
   --repo <name>       : add repo to query scope (repeatable)
   --textual           : skip vector search, use textual search only
   --url <url>         : Ollama base URL
   --vector-n <n>      : vector KNN candidates for fusion (default: 200)

Examples:
   ${usage_name} memory
   ${usage_name} howto: api: memory
   ${usage_name} --explain "leak checking"
EOF
   exit 1
}


sde::search::add_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} search"

   cat <<EOF >&2
Usage:
   ${usage_name} add [--db <path>] [howto:|api:|docs:]<path> ...

   Add files or directories to the search database. Unprefixed paths are
   indexed as docs. Prefix a path with howto: or api: to classify it. Added
   documents are globally visible. This adds chunks only; run
   "${usage_name} index" to create vectors. Queries also embed missing chunks
   automatically.

Prefixes:
   api:<path>          : index as API docs; <path> is one file or a directory
   docs:<path>         : index as regular docs (default)
   howto:<path>        : index as howto; <path> is a howto corpus directory
                         with role/topic/index.md files, or one markdown file

Options:
   --db <path>         : database path

Examples:
   ${usage_name} add ./notes.md
   ${usage_name} add docs:./asset/dox
   ${usage_name} add api:/path/to/api
   ${usage_name} add howto:/path/to/howto
EOF
   exit 1
}


sde::search::create_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} search"

   cat <<EOF >&2
Usage:
   ${usage_name} create [options]

   Create an empty search database. Without --force, an existing database is
   left untouched. Adding documents creates the schema on demand.

Options:
   --db <path>         : database path
   --force             : replace an existing database

Examples:
   ${usage_name} create
   ${usage_name} create --db /tmp/search.db --force
EOF
   exit 1
}


sde::search::update_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} search"

   cat <<EOF >&2
Usage:
   ${usage_name} update [options]
   ${usage_name} refresh [options]

   Refresh project and dependency documents in the search database.

Options:
   --db <path>         : database path
   --deps              : include dependency documents (default)
   --global            : also add global howto brains
   --no-deps           : skip dependency documents
   --no-project        : skip the current project
   --project           : include the current project (default)

Examples:
   ${usage_name} update
   ${usage_name} update --no-project
   ${usage_name} update --deps --global
EOF
   exit 1
}


sde::search::index_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} search"

   cat <<EOF >&2
Usage:
   ${usage_name} index [options]

   Add vectors for chunks that do not have any. This does not add documents;
   use "${usage_name} update" or "${usage_name} add" for that.

Options:
   --db <path>         : database path
   --model <name>      : embedding model (default: nomic-embed-text)
   --url <url>         : Ollama base URL
EOF
   exit 1
}


sde::search::list_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} search"

   cat <<EOF >&2
Usage:
   ${usage_name} list [options]

   List searchable document selectors, one per line.

Options:
   --db <path>         : database path
   --kind <kind>       : howto, api, or docs (repeatable)

Examples:
   ${usage_name} list
   ${usage_name} list --kind howto
EOF
   exit 1
}


sde::search::show_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} search"

   cat <<EOF >&2
Usage:
   ${usage_name} show [--db <path>] <selector> ...
   ${usage_name} cat [--db <path>] <selector> ...

   Print the document selected by a search result.

Selectors:
   howto:<id>                 e.g. howto:MulleAudio/debugger/mulle-audio
   api:<id>                   e.g. api:mulle-core
   docs:<source>:<path>       e.g. docs:mulle-core:asset/dox/intro.md
   source:<source>:<path>     e.g. source:mulle-core:src/foo.c

Options:
   --db <path>         : database path

Examples:
   ${usage_name} show howto:MulleAudio/debugger/mulle-audio
   ${usage_name} cat api:mulle-allocator
EOF
   exit 1
}


sde::search::status_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} search"

   cat <<EOF >&2
Usage:
   ${usage_name} status [options]

   Show database, chunk, and vector state.

Options:
   --db <path>         : database path
   --model <name>      : embedding model (default: nomic-embed-text)
   --url <url>         : Ollama base URL
EOF
   exit 1
}


sde::search::doctor_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} search"

   cat <<EOF >&2
Usage:
   ${usage_name} doctor [options]

   Diagnose the search database, vector index, and embedding setup.

Options:
   --db <path>         : database path
   --model <name>      : embedding model (default: nomic-embed-text)
   --url <url>         : Ollama base URL
EOF
   exit 1
}


sde::search::deps_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} search"

   cat <<EOF >&2
Usage:
   ${usage_name} deps [--db <path>] [<repo> ...]

   Refresh dependency howtos and API docs in the search database. Without
   repository names, all dependencies are refreshed.

Options:
   --db <path>         : database path

Examples:
   ${usage_name} deps
   ${usage_name} deps mulle-core
EOF
   exit 1
}


sde::search::global_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} search"

   cat <<EOF >&2
Usage:
   ${usage_name} global [--db <path>] [<brain> ...]

   Add explicit global howto brains to the search database. Without brain
   names, all explicit global brains are added.

Options:
   --db <path>         : database path

Examples:
   ${usage_name} global
   ${usage_name} global de-re-debugging
EOF
   exit 1
}


#
# Locate the mulle-search primitive. It is a separate executable, like
# mulle-howto and mulle-inspect.
#
sde::search::r_mulle_search()
{
   log_entry "sde::search::r_mulle_search" "$@"

   local candidate
   local directory
   local executable
   local sde

   executable="${MULLE_SEARCH:-}"
   if [ -z "${executable}" ]
   then
      executable="$(command -v mulle-search 2>/dev/null)" || true
   fi

   if [ -z "${executable}" ]
   then
      sde="${MULLE_SDE:-${MULLE_EXECUTABLE:-}}"
      case "${sde}" in
         '')
            sde="$(command -v mulle-sde 2>/dev/null)" || true
         ;;

         */*)
         ;;

         *)
            sde="$(command -v "${sde}" 2>/dev/null)" || true
         ;;
      esac

      case "${sde}" in
         */*)
            r_physicalpath "${sde}" && executable="${RVAL}"
            if [ -n "${executable}" ]
            then
               r_dirname "${executable}"
               directory="${RVAL}"
               candidate="${directory}/../mulle-search/mulle-search"
               [ -x "${candidate}" ] && executable="${candidate}"
            fi
         ;;
      esac
   fi

   [ -z "${executable}" ] && return 1

   RVAL="${executable}"
}


#
# Return the mulle-search executable only if both it and sqlite3 are
# available. Query/index fall back to live howto and API inspection otherwise.
#
sde::search::r_search_backend()
{
   log_entry "sde::search::r_search_backend" "$@"

   local executable

   if ! sde::search::r_mulle_search
   then
      RVAL=""
      return 1
   fi

   executable="${RVAL}"
   case "${executable}" in
      */*)
         [ -x "${executable}" ] || executable=""
      ;;

      *)
         executable="`command -v "${executable}" 2>/dev/null`" || executable=""
      ;;
   esac

   if [ -z "${executable}" ] || ! command -v sqlite3 >/dev/null 2>&1
   then
      RVAL=""
      return 1
   fi

   RVAL="${executable}"
}


sde::search::r_project_name()
{
   log_entry "sde::search::r_project_name" "$@"

   if [ -n "${PROJECT_NAME:-}" ]
   then
      RVAL="${PROJECT_NAME}"
      return 0
   fi

   r_basename "${PWD}"
}


sde::search::r_project_dir()
{
   log_entry "sde::search::r_project_dir" "$@"

   r_canonicalize_path "${MULLE_VIRTUAL_ROOT:-${PWD}}"
}


sde::search::r_dependency_dir()
{
   log_entry "sde::search::r_dependency_dir" "$@"

   local directory

   directory="${MULLE_INSPECT_DEPENDENCY_DIR:-${MULLE_CRAFT_DEPENDENCY_UNQUALIFIED_DIR:-${MULLE_CRAFT_DEPENDENCY_DIR:-${DEPENDENCY_DIR:-}}}}"

   if [ -z "${directory}" ]
   then
      directory="$(rexekutor "${MULLE_CRAFT:-mulle-craft}" \
                              ${MULLE_TECHNICAL_FLAGS} \
                           dependency-dir 2>/dev/null)" || directory=""
   fi

   if [ -z "${directory}" ]
   then
      [ -d "${PWD}/dependency" ] && directory="${PWD}/dependency"
   fi

   if [ -z "${directory}" ] || [ ! -d "${directory}" ]
   then
      RVAL=""
      return 1
   fi

   RVAL="${directory}"
}


#
# Current dependency names from the sourcetree. These are the repos that are
# in scope for a query, independently of whether a brain or API doc exists.
#
sde::search::r_stash_dir()
{
   log_entry "sde::search::r_stash_dir" "$@"

   local directory
   local sourcetree

   directory="${MULLE_SOURCETREE_STASH_DIR:-}"

   if [ -z "${directory}" ]
   then
      sourcetree="${MULLE_SOURCETREE:-mulle-sourcetree}"
      if command -v "${sourcetree}" >/dev/null 2>&1
      then
         directory="$(rexekutor "${sourcetree}" stash-dir 2>/dev/null)" || directory=""
      fi
   fi

   if [ -z "${directory}" ] && [ -n "${MULLE_VIRTUAL_ROOT}" ] && [ -d "${MULLE_VIRTUAL_ROOT}/stash" ]
   then
      directory="${MULLE_VIRTUAL_ROOT}/stash"
   fi

   if [ -z "${directory}" ] && [ -d "${PWD}/stash" ]
   then
      directory="${PWD}/stash"
   fi

   if [ -z "${directory}" ] || [ ! -d "${directory}" ]
   then
      RVAL=""
      return 1
   fi

   RVAL="${directory}"
}


sde::search::r_local_checkout_dir()
{
   log_entry "sde::search::r_local_checkout_dir" "$@"

   local dependency="$1"
   local directory

   [ -z "${dependency}" ] && return 1
   [ -z "${MULLE_FETCH_SEARCH_PATH}" ] && return 1

   .foreachpath directory in ${MULLE_FETCH_SEARCH_PATH}
   .do
      [ -d "${directory}/${dependency}" ] || .continue

      RVAL="${directory}/${dependency}"
      return 0
   .done

   return 1
}


sde::search::r_dependencies()
{
   log_entry "sde::search::r_dependencies" "$@"

   local output
   local sourcetree

   sourcetree="${MULLE_SOURCETREE:-mulle-sourcetree}"
   if ! command -v "${sourcetree}" >/dev/null 2>&1
   then
      RVAL=""
      return 1
   fi

   output="$("${sourcetree}" --virtual-root \
                              list \
                                 --output-format raw \
                                 --output-no-header 2>/dev/null)" || output=""

   RVAL="$(printf '%s\n' "${output}" | awk 'NF && $0 !~ /^\//')"
}


#
# API docs live in local dependency checkouts and in the fetch stash.
# Scan local checkouts first, then every fetched repository in the stash,
# accepting both asset/dox layouts and legacy dox layouts. RVAL holds tab
# separated repo/path records.
#
sde::search::r_api_files()
{
   log_entry "sde::search::r_api_files" "$@"

   local candidate
   local dependency
   local entry
   local files
   local records
   local ref
   local reponame
   local root
   local roots
   local seen
   local stash
   local tab

   tab="$(printf '\t')"
   roots=""
   seen=""
   records=""

   #
   # Prefer local dependency checkouts: they may contain uncommitted docs.
   #
   sde::search::r_dependencies
   .foreachline dependency in ${RVAL}
   .do
      if sde::search::r_local_checkout_dir "${dependency}"
      then
         r_add_line "${roots}" "${dependency}${tab}${RVAL}"
         roots="${RVAL}"
      fi
   .done

   #
   # Then scan every fetched repository in the stash. This does not require
   # a successful craft, so API docs remain available for broken builds.
   #
   if sde::search::r_stash_dir
   then
      stash="${RVAL}"

      shell_enable_nullglob
      for root in "${stash}"/*
      do
         [ -d "${root}" ] || continue

         r_basename "${root}"
         r_add_line "${roots}" "${RVAL}${tab}${root}"
         roots="${RVAL}"
      done
      shell_disable_nullglob
   fi

   .foreachline entry in ${roots}
   .do
      reponame="${entry%%${tab}*}"
      root="${entry#*${tab}}"

      if find_line "${seen}" "${reponame}"
      then
         .continue
      fi

      files=""
      for candidate in \
         "${root}/asset/dox/api/toc/index.md" \
         "${root}/asset/dox/TOC.md" \
         "${root}/dox/api/toc/index.md" \
         "${root}/dox/TOC.md" \
         "${root}/TOC.md"
      do
         if [ -f "${candidate}" ]
         then
            r_add_line "${files}" "${candidate}"
            files="${RVAL}"
            break
         fi
      done

      #
      # Amalgamated repositories keep one detailed document per constituent
      # under src/<name>/index.md next to the combined TOC. Index those as
      # separate API documents so a constituent can be found by its own name.
      #
      if [ -d "${root}/src" ]
      then
         while IFS= read -r candidate
         do
            [ -f "${candidate}" ] || continue
            r_add_line "${files}" "${candidate}"
            files="${RVAL}"
         done < <(find "${root}/src" -mindepth 2 -maxdepth 2 -type f -name 'index.md' | LC_ALL=C sort)
      fi

      [ -z "${files}" ] && .continue

      r_add_line "${seen}" "${reponame}"
      seen="${RVAL}"

      .foreachline candidate in ${files}
      .do
         case "${candidate}" in
            */src/*/index.md)
               r_dirname "${candidate}"
               r_basename "${RVAL}"
               ref="${RVAL}"
            ;;

            *)
               ref="${reponame}"
            ;;
         esac

         r_add_line "${records}" "${reponame}${tab}${candidate}${tab}${ref}"
         records="${RVAL}"
      .done
   .done

   RVAL="${records}"
}


#
# Return the names of global howto brains. Without arguments, only brains
# whose .fetch records source=explicit are selected. With arguments, the
# named brains are selected explicitly.
#
sde::search::r_global_brains()
{
   log_entry "sde::search::r_global_brains" "$@"

   local braindir
   local brain
   local brains
   local source
   local store="$1"

   shift

   brains=""

   if [ "$#" -ne 0 ]
   then
      for brain in "$@"
      do
         if [ ! -d "${store}/${brain}/howto" ]
         then
            log_warning "No howto brain \"${brain}\" in \"${store}\""
            continue
         fi

         r_add_line "${brains}" "${brain}"
         brains="${RVAL}"
      done

      RVAL="${brains}"
      return 0
   fi

   [ -d "${store}" ] || return 0

   shell_enable_nullglob
   for braindir in "${store}"/*
   do
      [ -d "${braindir}/howto" ] || continue

      source="$(awk -F '=' '$1 == "source" { print $2; exit }' \
                     "${braindir}/.fetch" 2>/dev/null)" || source=""
      [ "${source}" = 'explicit' ] || continue

      r_basename "${braindir}"
      brain="${RVAL}"
      r_add_line "${brains}" "${brain}"
      brains="${RVAL}"
   done
   shell_disable_nullglob

   RVAL="${brains}"
}


sde::search::run_add()
{
   log_entry "sde::search::run_add" "$@"

   local search="$1"
   local dbpath="$2"

   shift 2

   if [ -n "${dbpath}" ]
   then
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         add \
            --no-vector-warning \
            --db "${dbpath}" \
            "$@"
   else
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         add \
            --no-vector-warning \
            "$@"
   fi
}


sde::search::run_query()
{
   log_entry "sde::search::run_query" "$@"

   local search="$1"
   local dbpath="$2"

   shift 2

   if [ -n "${dbpath}" ]
   then
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         query \
            --db "${dbpath}" \
            "$@"
   else
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         query \
            "$@"
   fi
}


sde::search::run_status()
{
   log_entry "sde::search::run_status" "$@"

   local search="$1"
   local dbpath="$2"

   shift 2

   if [ -n "${dbpath}" ]
   then
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         status \
            --db "${dbpath}" \
            "$@"
   else
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         status \
            "$@"
   fi
}


sde::search::run_list()
{
   log_entry "sde::search::run_list" "$@"

   local search="$1"
   local dbpath="$2"

   shift 2

   if [ -n "${dbpath}" ]
   then
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         list \
            --db "${dbpath}" \
            "$@"
   else
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         list \
            "$@"
   fi
}


sde::search::list_main()
{
   log_entry "sde::search::list_main" "$@"

   local dbpath
   local search
   local -a list_args

   dbpath="${MULLE_SDE_SEARCH_DB:-}"
   list_args=()

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::search::list_usage
         ;;

         --db)
            [ "$#" -eq 1 ] && sde::search::list_usage "Missing argument to \"$1\""
            shift
            dbpath="$1"
         ;;

         --kind)
            [ "$#" -eq 1 ] && sde::search::list_usage "Missing argument to \"$1\""
            list_args+=( "$1" )
            shift
            list_args+=( "$1" )
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::search::list_usage "Unknown option \"$1\""
         ;;

         *)
            sde::search::list_usage "Unexpected argument \"$1\""
         ;;
      esac

      shift
   done

   [ "$#" -ne 0 ] && sde::search::list_usage "Unexpected argument \"$1\""

   if ! sde::search::r_search_backend
   then
      log_warning "Search backend unavailable; cannot list documents"
      return 1
   fi
   search="${RVAL}"

   sde::search::run_list "${search}" "${dbpath}" "${list_args[@]}"
}


sde::search::run_doctor()
{
   log_entry "sde::search::run_doctor" "$@"

   local search="$1"
   local dbpath="$2"

   shift 2

   if [ -n "${dbpath}" ]
   then
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         doctor \
            --db "${dbpath}" \
            "$@"
   else
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         doctor \
            "$@"
   fi
}


sde::search::doctor_main()
{
   log_entry "sde::search::doctor_main" "$@"

   local dbpath
   local search
   local -a doctor_args

   dbpath="${MULLE_SDE_SEARCH_DB:-}"
   doctor_args=()

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::search::doctor_usage
         ;;

         --db)
            [ "$#" -eq 1 ] && sde::search::doctor_usage "Missing argument to \"$1\""
            shift
            dbpath="$1"
         ;;

         --model|--url)
            [ "$#" -eq 1 ] && sde::search::doctor_usage "Missing argument to \"$1\""
            doctor_args+=( "$1" )
            shift
            doctor_args+=( "$1" )
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::search::doctor_usage "Unknown option \"$1\""
         ;;

         *)
            sde::search::doctor_usage "Unexpected argument \"$1\""
         ;;
      esac

      shift
   done

   [ "$#" -ne 0 ] && sde::search::doctor_usage "Unexpected argument \"$1\""

   if ! sde::search::r_search_backend
   then
      log_warning "Search backend unavailable; cannot run doctor"
      return 1
   fi
   search="${RVAL}"

   sde::search::run_doctor "${search}" "${dbpath}" "${doctor_args[@]}"
}


sde::search::status_main()
{
   log_entry "sde::search::status_main" "$@"

   local dbpath
   local search
   local -a status_args

   dbpath="${MULLE_SDE_SEARCH_DB:-}"
   status_args=()

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::search::status_usage
         ;;

         --db)
            [ "$#" -eq 1 ] && sde::search::status_usage "Missing argument to \"$1\""
            shift
            dbpath="$1"
         ;;

         --model|--url)
            [ "$#" -eq 1 ] && sde::search::status_usage "Missing argument to \"$1\""
            status_args+=( "$1" )
            shift
            status_args+=( "$1" )
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::search::status_usage "Unknown option \"$1\""
         ;;

         *)
            sde::search::status_usage "Unexpected argument \"$1\""
         ;;
      esac

      shift
   done

   [ "$#" -ne 0 ] && sde::search::status_usage "Unexpected argument \"$1\""

   if ! sde::search::r_search_backend
   then
      log_warning "Search backend unavailable; cannot show status"
      return 1
   fi
   search="${RVAL}"

   sde::search::run_status "${search}" "${dbpath}" "${status_args[@]}"
}


sde::search::run_index()
{
   log_entry "sde::search::run_index" "$@"

   local search="$1"
   local dbpath="$2"

   shift 2

   if [ -n "${dbpath}" ]
   then
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         index \
            --db "${dbpath}" \
            "$@"
   else
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         index \
            "$@"
   fi
}


#
# Return 0 with "N/M" if the database has vectors but not all chunks have
# one. The check is intentionally cheap and model-agnostic.
#
sde::search::r_incomplete_vectors()
{
   log_entry "sde::search::r_incomplete_vectors" "$@"

   local dbpath="$1"
   local chunk_count
   local has_table
   local vcount

   [ -n "${dbpath}" ] || dbpath="${HOME}/.mulle/var/docsearch/index.db"
   [ -f "${dbpath}" ] || return 1
   command -v sqlite3 >/dev/null 2>&1 || return 1

   has_table="`sqlite3 "${dbpath}" \
      "SELECT count(*) FROM sqlite_master WHERE type = 'table' AND name = 'chunk_vectors';" 2>/dev/null`"
   [ "${has_table}" = "1" ] || return 1

   vcount="`sqlite3 "${dbpath}" "SELECT count(*) FROM chunk_vectors;" 2>/dev/null`"
   chunk_count="`sqlite3 "${dbpath}" "SELECT count(*) FROM chunks;" 2>/dev/null`"

   if [ -n "${vcount}" ] && [ "${vcount}" -gt 0 ] \
      && [ -n "${chunk_count}" ] && [ "${vcount}" -lt "${chunk_count}" ]
   then
      RVAL="${vcount}/${chunk_count}"
      return 0
   fi

   return 1
}


sde::search::warn_incomplete_vectors()
{
   log_entry "sde::search::warn_incomplete_vectors" "$@"

   local dbpath="$1"

   if sde::search::r_incomplete_vectors "${dbpath}"
   then
      log_warning "Vector index incomplete (${RVAL}). Run \"mulle-sde search index\" or use \"--textual\" when querying."
   fi
}


#
# Rebuild vectors if the index has some, but not all chunks embedded.
# Returns 0 if vector search can proceed, 1 if the caller must fall back
# to textual search.
#
sde::search::ensure_complete_vectors()
{
   log_entry "sde::search::ensure_complete_vectors" "$@"

   local search="$1"
   local dbpath="$2"

   shift 2

   sde::search::r_incomplete_vectors "${dbpath}" || return 0

   log_info "Vector index incomplete (${RVAL}); indexing missing chunks..."

   if ! sde::search::run_index "${search}" "${dbpath}" "$@"
   then
      log_warning "Could not complete vector index. Falling back to textual search."
      return 1
   fi

   if sde::search::r_incomplete_vectors "${dbpath}"
   then
      log_warning "Vector index still incomplete (${RVAL}). Falling back to textual search."
      return 1
   fi

   return 0
}


sde::search::index_project()
{
   log_entry "sde::search::index_project" "$@"

   local search="$1"
   local dbpath="$2"
   local project_dir
   local project_name

   sde::search::r_project_dir
   project_dir="${RVAL}"
   sde::search::r_project_name
   project_name="${RVAL}"

   if [ -z "${project_name}" ] || [ ! -d "${project_dir}" ]
   then
      log_warning "No project directory to add"
      return 0
   fi

   sde::search::run_add "${search}" "${dbpath}" \
      --repo "${project_name}" \
      --docs-dir asset/howto \
      --docs-dir asset/dox \
      "${project_dir}"
}


sde::search::index_dependency_brains()
{
   log_entry "sde::search::index_dependency_brains" "$@"

   local search="$1"
   local dbpath="$2"
   local requested="$3"
   local brain
   local store

   sde::howto::r_brain_cache_root
   store="${RVAL}"

   [ -d "${store}" ] || return 0

   .foreachline brain in ${requested}
   .do
      if [ -d "${store}/${brain}/howto" ]
      then
         sde::search::run_add "${search}" "${dbpath}" \
            --brain "${brain}" \
            --brains-dir "${store}" \
            --repo "${brain}"
      fi
   .done
}


sde::search::index_dependency_apis()
{
   log_entry "sde::search::index_dependency_apis" "$@"

   local search="$1"
   local dbpath="$2"
   local requested="$3"
   local api
   local entry
   local path
   local ref
   local repo
   local rest
   local tab

   sde::search::r_api_files
   [ -z "${RVAL}" ] && return 0

   tab="$(printf '\t')"
   .foreachline entry in ${RVAL}
   .do
      repo="${entry%%${tab}*}"
      rest="${entry#*${tab}}"
      path="${rest%%${tab}*}"
      ref="${rest#*${tab}}"

      if [ -n "${requested}" ] && ! find_line "${requested}" "${repo}"
      then
         .continue
      fi

      sde::search::run_add "${search}" "${dbpath}" \
         --kind api \
         --repo "${repo}" \
         --ref "${ref}" \
         "${path}"
   .done
}


sde::search::ensure_dependencies_fetched()
{
   log_entry "sde::search::ensure_dependencies_fetched" "$@"

   local rc

   [ "${MULLE_SDE_FETCH:-}" = 'NO' ] && return 0
   [ "${MULLE_FLAG_EXEKUTOR_DRY_RUN:-}" = 'YES' ] && return 0

   include "sde::fetch"

   rc=0
   ( sde::fetch::main --quick-check --no-reflect ) || rc=$?

   if [ ${rc} -ne 0 ]
   then
      log_warning "Could not fetch dependencies; using the existing stash"
   fi

   return 0
}


sde::search::update_project_and_dependencies()
{
   log_entry "sde::search::update_project_and_dependencies" "$@"

   local search="$1"
   local dbpath="$2"
   local do_project="$3"
   local do_deps="$4"
   local requested="$5"
   local repos

   log_info "Updating search database..."

   if [ "${do_project}" = 'YES' ]
   then
      sde::search::index_project "${search}" "${dbpath}"
   fi

   if [ "${do_deps}" != 'YES' ]
   then
      return 0
   fi

   sde::search::ensure_dependencies_fetched
   sde::howto::ensure_dependencies_synced

   if [ -n "${requested}" ]
   then
      repos="${requested}"
   else
      sde::search::r_dependencies
      repos="${RVAL}"
   fi

   if [ -n "${repos}" ]
   then
      sde::search::index_dependency_brains "${search}" "${dbpath}" "${repos}"
      if [ -n "${requested}" ]
      then
         sde::search::index_dependency_apis "${search}" "${dbpath}" "${repos}"
      else
         sde::search::index_dependency_apis "${search}" "${dbpath}" ""
      fi
   fi
}


sde::search::update_global()
{
   log_entry "sde::search::update_global" "$@"

   local search="$1"
   local dbpath="$2"
   local brain
   local brains
   local store

   shift 2

   sde::howto::r_brain_cache_root
   store="${RVAL}"

   if [ "$#" -eq 0 ]
   then
      sde::search::r_global_brains "${store}"
      brains="${RVAL}"
   else
      sde::search::r_global_brains "${store}" "$@"
      brains="${RVAL}"
   fi

   if [ -z "${brains}" ]
   then
      log_info "No global howto brains to add"
      return 0
   fi

   .foreachline brain in ${brains}
   .do
      sde::search::run_add "${search}" "${dbpath}" \
         --brain "${brain}" \
         --brains-dir "${store}" \
         --global
   .done
}


#
# Build the query scope: project + dependencies + explicitly requested repos.
#
sde::search::r_scope_repos()
{
   log_entry "sde::search::r_scope_repos" "$@"

   local extra="$1"
   local project_name="$2"
   local repo
   local repos

   repos=""

   if [ -n "${project_name}" ]
   then
      r_add_line "${repos}" "${project_name}"
      repos="${RVAL}"
   fi

   .foreachline repo in ${extra}
   .do
      if ! find_line "${repos}" "${repo}"
      then
         r_add_line "${repos}" "${repo}"
         repos="${RVAL}"
      fi
   .done

   sde::search::r_dependencies
   .foreachline repo in ${RVAL}
   .do
      if ! find_line "${repos}" "${repo}"
      then
         r_add_line "${repos}" "${repo}"
         repos="${RVAL}"
      fi
   .done

   #
   # Include transitive API repositories from the dependency directory.
   # They are not listed in the sourcetree, but they are part of the
   # dependency closure and their docs are indexed with the project.
   #
   local entry
   local tab

   tab="$(printf '\t')"
   sde::search::r_api_files
   .foreachline entry in ${RVAL}
   .do
      repo="${entry%%${tab}*}"
      if [ -n "${repo}" ] && ! find_line "${repos}" "${repo}"
      then
         r_add_line "${repos}" "${repo}"
         repos="${RVAL}"
      fi
   .done

   RVAL="${repos}"
}


sde::search::create_main()
{
   log_entry "sde::search::create_main" "$@"

   local dbpath
   local force="${MULLE_FLAG_MAGNUM_FORCE:-NO}"
   local search

   dbpath="${MULLE_SDE_SEARCH_DB:-}"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::search::create_usage
         ;;

         --db)
            [ "$#" -eq 1 ] && sde::search::create_usage "Missing argument to \"$1\""
            shift
            dbpath="$1"
         ;;

         -f|--force)
            force="YES"
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::search::create_usage "Unknown option \"$1\""
         ;;

         *)
            sde::search::create_usage "Unexpected argument \"$1\""
         ;;
      esac

      shift
   done

   [ "$#" -ne 0 ] && sde::search::create_usage "Unexpected argument \"$1\""

   if ! sde::search::r_search_backend
   then
      fail "mulle-search is not installed or not in PATH"
   fi
   search="${RVAL}"

   local -a create_args

   create_args=()
   [ "${force}" = 'YES' ] && create_args+=( --force )

   if [ -n "${dbpath}" ]
   then
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         create \
            --db "${dbpath}" \
            "${create_args[@]}"
   else
      exekutor "${search}" ${MULLE_TECHNICAL_FLAGS} \
         create \
            "${create_args[@]}"
   fi
}


sde::search::add_main()
{
   log_entry "sde::search::add_main" "$@"

   local arg
   local dbpath
   local kind
   local path
   local search
   local -a api_paths
   local -a dox_paths
   local -a howto_paths
   local -a paths

   dbpath="${MULLE_SDE_SEARCH_DB:-}"
   api_paths=()
   dox_paths=()
   howto_paths=()
   paths=()

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::search::add_usage
         ;;

         --db)
            [ "$#" -eq 1 ] && sde::search::add_usage "Missing argument to \"$1\""
            shift
            dbpath="$1"
         ;;

         --)
            shift
            while [ "$#" -ne 0 ]
            do
               paths+=( "$1" )
               shift
            done
            break
         ;;

         -*)
            sde::search::add_usage "Unknown option \"$1\""
         ;;

         *)
            paths+=( "$1" )
         ;;
      esac

      shift
   done

   [ "${#paths[@]}" -ne 0 ] || sde::search::add_usage "Missing file or directory for add"

   for arg in "${paths[@]}"
   do
      kind='dox'
      path="${arg}"

      case "${arg}" in
         howto:*)
            kind='howto'
            path="${arg#howto:}"
         ;;

         api:*)
            kind='api'
            path="${arg#api:}"
         ;;

         docs:*|dox:*)
            kind='dox'
            path="${arg#*:}"
         ;;
      esac

      [ -n "${path}" ] || sde::search::add_usage "Missing path after prefix in \"${arg}\""

      case "${kind}" in
         api)
            api_paths+=( "${path}" )
         ;;

         howto)
            howto_paths+=( "${path}" )
         ;;

         *)
            dox_paths+=( "${path}" )
         ;;
      esac
   done

   if ! sde::search::r_search_backend
   then
      fail "mulle-search is not installed or not in PATH"
   fi
   search="${RVAL}"

   if [ "${#dox_paths[@]}" -ne 0 ]
   then
      if ! sde::search::run_add "${search}" "${dbpath}" \
            --kind dox \
            --global \
            --all \
            "${dox_paths[@]}"
      then
         return 1
      fi
   fi

   if [ "${#api_paths[@]}" -ne 0 ]
   then
      if ! sde::search::run_add "${search}" "${dbpath}" \
            --kind api \
            --global \
            "${api_paths[@]}"
      then
         return 1
      fi
   fi

   if [ "${#howto_paths[@]}" -ne 0 ]
   then
      if ! sde::search::run_add "${search}" "${dbpath}" \
            --kind howto \
            --global \
            "${howto_paths[@]}"
      then
         return 1
      fi
   fi

   sde::search::warn_incomplete_vectors "${dbpath}"
}


sde::search::index_main()
{
   log_entry "sde::search::index_main" "$@"

   local dbpath
   local search
   local -a index_args

   dbpath="${MULLE_SDE_SEARCH_DB:-}"
   index_args=()

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::search::index_usage
         ;;

         --db)
            [ "$#" -eq 1 ] && sde::search::index_usage "Missing argument to \"$1\""
            shift
            dbpath="$1"
         ;;

         --model|--url)
            [ "$#" -eq 1 ] && sde::search::index_usage "Missing argument to \"$1\""
            index_args+=( "$1" )
            shift
            index_args+=( "$1" )
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::search::index_usage "Unknown option \"$1\""
         ;;

         *)
            sde::search::index_usage "Unexpected argument \"$1\""
         ;;
      esac

      shift
   done

   [ "$#" -ne 0 ] && sde::search::index_usage "Unexpected argument \"$1\""

   if ! sde::search::r_search_backend
   then
      fail "mulle-search is not installed or not in PATH"
   fi
   search="${RVAL}"

   sde::search::run_index "${search}" "${dbpath}" "${index_args[@]}"
}


sde::search::update_main()
{
   log_entry "sde::search::update_main" "$@"

   local dbpath
   local do_deps='YES'
   local do_global='NO'
   local do_project='YES'
   local search

   dbpath="${MULLE_SDE_SEARCH_DB:-}"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::search::update_usage
         ;;

         --db)
            [ "$#" -eq 1 ] && sde::search::update_usage "Missing argument to \"$1\""
            shift
            dbpath="$1"
         ;;

         --project)
            do_project='YES'
         ;;

         --no-project)
            do_project='NO'
         ;;

         --deps)
            do_deps='YES'
         ;;

         --no-deps)
            do_deps='NO'
         ;;

         --global)
            do_global='YES'
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::search::update_usage "Unknown option \"$1\""
         ;;

         *)
            sde::search::update_usage "Unexpected argument \"$1\""
         ;;
      esac

      shift
   done

   [ "$#" -ne 0 ] && sde::search::update_usage "Unexpected argument \"$1\""

   if ! sde::search::r_search_backend
   then
      log_info "Search backend unavailable; document update skipped"
      return 0
   fi
   search="${RVAL}"

   sde::search::update_project_and_dependencies "${search}" "${dbpath}" \
      "${do_project}" "${do_deps}" ""

   if [ "${do_global}" = 'YES' ]
   then
      sde::search::update_global "${search}" "${dbpath}"
   fi

   sde::search::warn_incomplete_vectors "${dbpath}"
}


sde::search::global_main()
{
   log_entry "sde::search::global_main" "$@"

   local dbpath
   local search

   dbpath="${MULLE_SDE_SEARCH_DB:-}"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::search::global_usage
         ;;

         --db)
            [ "$#" -eq 1 ] && sde::search::global_usage "Missing argument to \"$1\""
            shift
            dbpath="$1"
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::search::global_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   if ! sde::search::r_search_backend
   then
      log_info "Search backend unavailable; global document update skipped"
      return 0
   fi
   search="${RVAL}"

   sde::search::update_global "${search}" "${dbpath}" "$@"

   sde::search::warn_incomplete_vectors "${dbpath}"
}


sde::search::deps_main()
{
   log_entry "sde::search::deps_main" "$@"

   local dbpath
   local requested
   local search

   dbpath="${MULLE_SDE_SEARCH_DB:-}"
   requested=""

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::search::deps_usage
         ;;

         --db)
            [ "$#" -eq 1 ] && sde::search::deps_usage "Missing argument to \"$1\""
            shift
            dbpath="$1"
         ;;

         --)
            shift
            while [ "$#" -ne 0 ]
            do
               r_add_line "${requested}" "$1"
               requested="${RVAL}"
               shift
            done
            break
         ;;

         -*)
            sde::search::deps_usage "Unknown option \"$1\""
         ;;

         *)
            r_add_line "${requested}" "$1"
            requested="${RVAL}"
         ;;
      esac

      shift
   done

   if ! sde::search::r_search_backend
   then
      log_info "Search backend unavailable; dependency document update skipped"
      return 0
   fi
   search="${RVAL}"

   sde::search::update_project_and_dependencies "${search}" "${dbpath}" \
      'NO' 'YES' "${requested}"

   sde::search::warn_incomplete_vectors "${dbpath}"
}


#
# Search project asset docs with grep. This is only used when the persistent
# index is unavailable; it deliberately stays simple and dependency-free.
#
sde::search::fallback_project_docs()
{
   log_entry "sde::search::fallback_project_docs" "$@"

   local line
   local matches
   local project_dir
   local query="$1"
   local root
   local word

   sde::search::r_project_dir
   project_dir="${RVAL}"
   [ -d "${project_dir}" ] || return 0

   matches="$({
      for root in asset/howto asset/dox
      do
         [ -d "${project_dir}/${root}" ] || continue
         for word in ${query}
         do
            [ -z "${word}" ] && continue
            grep -R -n -i -F --include='*.md' -- "${word}" "${project_dir}/${root}" 2>/dev/null
         done
      done
   } | LC_ALL=C sort -u | head -20)"

   [ -z "${matches}" ] && return 0

   log_info "Project docs"
   while IFS= read -r line
   do
      [ -z "${line}" ] && continue
      printf "%s\n" "${line#"${project_dir}/"}"
   done <<EOF
${matches}
EOF
}


#
# Cheap live fallback when the local search index backend is unavailable. It uses the
# existing howto and API readers instead of building a persistent index.
#
sde::search::fallback_query()
{
   log_entry "sde::search::fallback_query" "$@"

   local query="$1"
   local kinds="${2:-}"
   local want_api="NO"
   local want_docs="NO"
   local want_howto="NO"

   if [ -z "${kinds}" ]
   then
      want_api="YES"
      want_docs="YES"
      want_howto="YES"
   else
      case " ${kinds} " in
         *" api "*)   want_api="YES"   ;;
      esac
      case " ${kinds} " in
         *" docs "*)  want_docs="YES"  ;;
      esac
      case " ${kinds} " in
         *" howto "*) want_howto="YES" ;;
      esac
   fi

   log_warning "Search backend unavailable; search results are impaired (live fallback)"

   if [ "${want_howto}" = 'YES' ]
   then
      sde::howto::_apropos "${query}" || true
   fi

   if [ "${want_docs}" = 'YES' ]
   then
      sde::search::fallback_project_docs "${query}"
   fi

   if [ "${want_api}" = 'YES' ]
   then
      if sde::inspect::r_mulle_inspect
      then
         sde::inspect::run api apropos --no-json "${query}" || true
      else
         log_warning "mulle-inspect unavailable; API fallback skipped"
      fi
   fi
}


sde::search::query_main()
{
   log_entry "sde::search::query_main" "$@"

   local all='NO'
   local dbpath
   local do_update='YES'
   local extra_repos
   local kind
   local kinds
   local project_name
   local query
   local repo
   local scope
   local search
   local textual='NO'
   local -a query_args
   local -a embed_args
   local -a scope_args

   dbpath="${MULLE_SDE_SEARCH_DB:-}"
   extra_repos=""
   query_args=()
   embed_args=()

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::search::query_usage
         ;;

         --db)
            [ "$#" -eq 1 ] && sde::search::query_usage "Missing argument to \"$1\""
            shift
            dbpath="$1"
         ;;

         --limit|--n|--vector-n)
            [ "$#" -eq 1 ] && sde::search::query_usage "Missing argument to \"$1\""
            query_args+=( "$1" )
            shift
            query_args+=( "$1" )
         ;;

         --model|--url)
            [ "$#" -eq 1 ] && sde::search::query_usage "Missing argument to \"$1\""
            query_args+=( "$1" )
            embed_args+=( "$1" )
            shift
            query_args+=( "$1" )
            embed_args+=( "$1" )
         ;;

         --textual|--no-rerank)
            textual='YES'
            query_args+=( "$1" )
         ;;

         --json|--plain|--explain)
            query_args+=( "$1" )
         ;;

         --kind)
            [ "$#" -eq 1 ] && sde::search::query_usage "Missing argument to \"$1\""
            shift
            query_args+=( --kind "$1" )
            r_add_line "${kinds}" "$1"
            kinds="${RVAL}"
         ;;

         --howto|--api|--docs)
            query_args+=( "$1" )
            r_add_line "${kinds}" "${1#--}"
            kinds="${RVAL}"
         ;;

         --repo)
            [ "$#" -eq 1 ] && sde::search::query_usage "Missing argument to \"$1\""
            shift
            r_add_line "${extra_repos}" "$1"
            extra_repos="${RVAL}"
         ;;

         --all)
            all='YES'
         ;;

         --no-update)
            do_update='NO'
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::search::query_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   local arg
   local -a words

   words=()
   for arg in "$@"
   do
      case "${arg}" in
         howto:*|api:*|docs:*)
            kind="${arg%%:*}"
            query_args+=( --kind "${kind}" )
            r_add_line "${kinds}" "${kind}"
            kinds="${RVAL}"
            arg="${arg#*:}"
         ;;
      esac

      if [ -n "${arg}" ]
      then
         words+=( "${arg}" )
      fi
   done

   if [ "${#words}" -eq 0 ]
   then
      sde::search::query_usage "Missing query"
   fi

   query="${words[*]}"

   if ! sde::search::r_search_backend
   then
      sde::search::fallback_query "${query}" "${kinds}"
      return $?
   fi
   search="${RVAL}"

   if [ "${textual}" != 'YES' ] \
      && [ "${do_update}" != 'YES' ] \
      && sde::search::r_incomplete_vectors "${dbpath}"
   then
      if ! sde::search::ensure_complete_vectors "${search}" "${dbpath}" \
            "${embed_args[@]}"
      then
         textual='YES'
         query_args+=( --textual )
      fi
   fi

   if [ "${do_update}" = 'YES' ]
   then
      sde::search::update_project_and_dependencies "${search}" "${dbpath}" \
         'YES' 'YES' ""

      if [ "${MULLE_FLAG_EXEKUTOR_DRY_RUN:-}" = 'YES' ]
      then
         return 0
      fi

      if [ "${textual}" != 'YES' ] \
         && sde::search::r_incomplete_vectors "${dbpath}"
      then
         if ! sde::search::ensure_complete_vectors "${search}" "${dbpath}" \
               "${embed_args[@]}"
         then
            textual='YES'
            query_args+=( --textual )
         fi
      fi
   fi

   scope_args=()
   if [ "${all}" != 'YES' ]
   then
      sde::search::r_project_name
      project_name="${RVAL}"

      sde::search::r_scope_repos "${extra_repos}" "${project_name}"
      scope="${RVAL}"

      .foreachline repo in ${scope}
      .do
         scope_args+=( --repo "${repo}" )
      .done
   fi

   if ! sde::search::run_query "${search}" "${dbpath}" \
         "${query_args[@]}" \
         "${scope_args[@]}" \
         "${query}"
   then
      return 1
   fi
}


sde::search::run_locate()
{
   log_entry "sde::search::run_locate" "$@"

   local search="$1"
   local dbpath="$2"
   local selector="$3"

   if [ -n "${dbpath}" ]
   then
      "${search}" ${MULLE_TECHNICAL_FLAGS} \
         locate \
            --db "${dbpath}" \
            "${selector}"
   else
      "${search}" ${MULLE_TECHNICAL_FLAGS} \
         locate \
            "${selector}"
   fi
}


sde::search::show_main()
{
   log_entry "sde::search::show_main" "$@"

   local dbpath
   local selector
   local kind
   local ref
   local search
   local path

   dbpath="${MULLE_SDE_SEARCH_DB:-}"

   while [ "$#" -ne 0 ]
   do
      case "$1" in
         --db)
            [ "$#" -eq 1 ] && sde::search::show_usage "Missing argument to \"$1\""
            shift
            dbpath="$1"
         ;;

         -h*|--help|help)
            sde::search::show_usage
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::search::show_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   [ "$#" -ne 0 ] || sde::search::show_usage "Missing selector"

   for selector in "$@"
   do
      kind="${selector%%:*}"
      ref="${selector#*:}"

      if [ "${kind}" = "${selector}" ]
      then
         sde::search::show_usage "Selector \"${selector}\" needs a kind prefix"
      fi

      case "${kind}" in
         howto)
            #
            # A standalone howto added to the search index carries its own
            # body. Subscribe brain stubs do not; those still delegate to the
            # howto store, which fetches the real note.
            #
            if sde::search::r_mulle_search
            then
               search="${RVAL}"

               if path="$(sde::search::run_locate "${search}" "${dbpath}" "${selector}" 2>/dev/null)" \
                  && [ -f "${path}" ] \
                  && ! grep -q '^brain_url:' "${path}" 2>/dev/null
               then
                  log_verbose "Showing \"${path}\" for \"${selector}\""
                  cat "${path}"
                  continue
               fi
            fi

            sde::howto::main show "${ref}"
         ;;

         api|docs|source)
            if ! sde::search::r_mulle_search
            then
               fail "mulle-search is not installed or not in PATH"
            fi
            search="${RVAL}"

            if ! path="$(sde::search::run_locate "${search}" "${dbpath}" "${selector}")"
            then
               fail "Could not resolve \"${selector}\""
            fi

            [ -f "${path}" ] || fail "No file at \"${path}\""
            log_verbose "Showing \"${path}\" for \"${selector}\""
            cat "${path}"
         ;;

         *)
            sde::search::show_usage "Unknown selector kind \"${kind}\""
         ;;
      esac
   done
}


sde::search::main()
{
   log_entry "sde::search::main" "$@"

   include "sde::howto"
   include "sde::inspect"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::search::usage
         ;;

         --)
            shift
            break
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   local cmd="${1:-}"

   case "${cmd}" in
      'create')
         shift
         sde::search::create_main "$@"
      ;;

      'update'|'refresh')
         shift
         sde::search::update_main "$@"
      ;;

      'index')
         shift
         sde::search::index_main "$@"
      ;;

      'reindex')
         sde::search::usage "\"reindex\" was removed. Use \"index\" to add missing vectors."
      ;;

      'status')
         shift
         sde::search::status_main "$@"
      ;;

      'doctor')
         shift
         sde::search::doctor_main "$@"
      ;;

      'list')
         shift
         sde::search::list_main "$@"
      ;;

      'add')
         shift
         case "${1:-}" in
            'global')
               sde::search::global_usage "\"add global\" was removed. Use \"mulle-sde search global\"."
            ;;

            'deps'|'dependencies')
               sde::search::deps_usage "\"add deps\" was removed. Use \"mulle-sde search deps\"."
            ;;
         esac
         sde::search::add_main "$@"
      ;;

      'global')
         shift
         sde::search::global_main "$@"
      ;;

      'deps'|'dependencies')
         shift
         sde::search::deps_main "$@"
      ;;

      'show'|'cat')
         shift
         sde::search::show_main "$@"
      ;;

      'query'|'search')
         shift
         sde::search::query_main "$@"
      ;;

      *)
         sde::search::query_main "$@"
      ;;
   esac
}
