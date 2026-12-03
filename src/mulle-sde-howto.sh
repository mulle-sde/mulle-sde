# shellcheck shell=bash
#
#   Copyright (c) 2025 Nat! - Mulle kybernetiK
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
# Rebuild if files of certain extensions are modified
#
MULLE_SDE_HOWTO_SH='included'


sde::howto::usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   local executable
   local usage_name

   usage_name="${MULLE_USAGE_NAME:-mulle-sde} howto"

   if sde::howto::r_mulle_howto
   then
      executable="${RVAL}"
      MULLE_USAGE_NAME="mulle-howto" "${executable}" help || :
   else
      cat <<EOF >&2
Usage:
   ${usage_name} [cmd]

   mulle-howto is not installed or not in PATH.
EOF
   fi

   cat <<EOF >&2

   Additional mulle-sde commands: apropos, ask, brain/manifest, export,
   files, grep, keywords, load, roles, toc, topics

   In mulle-sde, list/show/cat/search resolve topics and notes in the store.
   Use '${usage_name} <command> -h' for those variants.
EOF
   exit 1
}


sde::howto::list_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto list [options] [keyword]

   List available howto topics, optionally filtered by keyword.
   By default, shows keywords for each topic.

Options:
      --all          : show every brain and topic (default in vibecoding mode)
      --flat         : show only top-level topics (default otherwise)
      --no-keywords  : hide keywords column
      --no-summary   : hide summary column
      --json         : emit JSON instead of a numbered list

Examples:
      mulle-sde howto list
      mulle-sde howto list --all
      mulle-sde howto list --flat
      mulle-sde howto list --no-keywords
      mulle-sde howto list --json
      mulle-sde howto list leak

EOF
   exit 1
}


sde::howto::show_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto show [options] <number|[brain/]role/topic[/member]>
   ${MULLE_USAGE_NAME} howto show --role <role> [--topic <topic>] [--file <member>]

   Show howto content by number, exact name, fuzzy name, explicit role/topic selector,
   or keyword fallback when no exact name matches. When --role is given without --topic,
   all topics for that role are shown. Unqualified bundle lookups prefer
   the \`coder\` role when available.

   IDs are role/topic[/member]. Store IDs are qualified as brain/id. If an
   unqualified ID is provided by more than one brain, the candidates are
   listed and nothing is shown.

Options:
      --brain <brain>   : restrict resolution to one brain
      --keyword <word>  : treat as keyword search, show all matching howtos
                          (can be specified multiple times, all must match)
     --role <role>     : explicit role selector for bundle topics
     --topic <topic>   : explicit topic selector
     --file <member>   : explicit bundle member selector (default: index)
     --member <member> : alias for --file
     --summary         : print only the summary, not the body
     --meta            : print only the frontmatter block
     --raw             : print the file untouched, frontmatter and comments
                         included

Examples:
      mulle-sde howto show testing              # Load the full testing bundle
      mulle-sde howto show test                 # Alias for the testing bundle
      mulle-sde howto show 2                    # Show by number
      mulle-sde howto show leaks                # Exact or fuzzy match on filename
      mulle-sde howto show leak-checking        # Partial match works too
      mulle-sde howto show --keyword leak --keyword sanitizer
      mulle-sde howto show --topic testing
      mulle-sde howto show --role verifier        # Show all topics for a role
      mulle-sde howto show --role coder --topic mulle-event
      mulle-sde howto show --role coder --topic mulle-event --file quirks
      mulle-sde howto show objc/coder/file-organization
      mulle-sde howto show coder/file-organization --brain objc

   Legacy positional forms remain accepted for compatibility:
      mulle-sde howto show coder mulle-event
      mulle-sde howto show coder mulle-event quirks

EOF
   exit 1
}


sde::howto::keywords_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto keywords

   List all unique keywords from all howto files.

EOF
   exit 1
}


sde::howto::grep_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto grep <pattern>

   Search for pattern (case insensitive) in all howto files.
   Shows local context around matches, grouped by howto file.

Examples:
      mulle-sde howto grep sanitizer
      mulle-sde howto grep "memory leak"

EOF
   exit 1
}


sde::howto::ask_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto ask [options] <question>

   Ask \`mulle-ai\` one question about the subscribed howtos and print the
   answer. This is a plain dialog request: no agent, no tool use and no
   command execution. Relevant howto files are attached as context.

Options:
   -p|--provider <name> : mulle-ai provider, openrouter or local (default: openrouter)
       --local          : shortcut for --provider local
   -m|--model <name>    : model name (default: openrouter/auto for openrouter)
   -u|--url <url>       : Ollama API base URL for the local provider
   -h|--help            : show this help

Examples:
      mulle-sde howto ask "How do I add a dependency?"
      mulle-sde howto ask --local --model gemma3:4b "How do I debug a hang?"
      printf '%s\\n' "How do I debug a hang?" | mulle-sde howto ask

Environment:
   MULLE_SDE_HOWTO_AI          : mulle-ai executable (default: mulle-ai)
   MULLE_SDE_HOWTO_AI_PROVIDER : default provider (openrouter or local)
   MULLE_AI_MODEL              : model override for mulle-ai

EOF
   exit 1
}


sde::howto::apropos_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto apropos <question>

   Fuzzy howto-topic search. Unlike \`howto grep\`, this lists matching topics
   and bundles instead of dumping raw matching lines.

   Queries are split into meaningful keywords and matched against howto names,
   titles, keywords, and bundle members. Exact shortcuts like \`test\` resolve
   the same way as \`howto list\` / \`howto show\` before fuzzy matching.

   Alias: search

Examples:
   mulle-sde howto apropos "how do I debug memory leaks?"
   mulle-sde howto apropos "tracking"

EOF
   exit 1
}


sde::howto::search_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto search <query>

   List howtos matching every query token. Tokens are split on whitespace
   and commas, canonicalized, and matched exactly against keywords and at
   word boundaries against the qualified ID, summary, and title.

Examples:
   mulle-sde howto search "styleguide"
   mulle-sde howto search "c styleguide"
   mulle-sde howto search "objc styleguide"

EOF
   exit 1
}


sde::howto::roles_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto roles

   List discovered role buckets from bundled howtos.

Example:
   mulle-sde howto roles

EOF
   exit 1
}


sde::howto::topics_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto topics [--role <role>|<role>]

   List discovered topics. Without a role, topics are grouped by role.

Examples:
   mulle-sde howto topics
   mulle-sde howto topics --role coder
   mulle-sde howto topics --role debugger

   Legacy positional form remains accepted:
   mulle-sde howto topics coder

EOF
   exit 1
}


sde::howto::files_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto files --role <role> --topic <topic>

   List bundle members for a role/topic howto bundle.

Examples:
   mulle-sde howto files --role coder --topic mulle-event
   mulle-sde howto files --role debugger --topic gdb-stacktrace

   Legacy positional form remains accepted:
   mulle-sde howto files coder mulle-event

EOF
   exit 1
}


sde::howto::load_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto load --role <role> --topic <topic>

   Emit a role/topic howto bundle in stable order:
   index, quirks, patterns, then remaining files lexically.

   Members with \`status: deprecated\` are skipped by default.

Options:
   --include-deprecated : also emit deprecated members

Examples:
   mulle-sde howto load --role coder --topic mulle-event
   mulle-sde howto load --role debugger --topic gdb-stacktrace

   Legacy positional form remains accepted:
   mulle-sde howto load coder mulle-event

EOF
   exit 1
}


sde::howto::export_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto export --format obsidian --to <dir> [options]

   Export howtos as portable, AI-first Markdown notes for an Obsidian vault.
   The export is a snapshot, the howto files are never modified: frontmatter
   is normalized, keywords become tags, related IDs become wikilinks and the
   summary becomes a \`## For future agent\` preamble.

Options:
      --format <name>      : export format, currently only obsidian
      --to <dir>           : output directory (required)
      --include-deprecated : also export howtos with status: deprecated
      --role <role>        : only export this role
      --topic <topic>      : only export this topic (requires --role)

   One note is written per member, to <dir>/<role>/<topic>/<member>.md.

Examples:
      mulle-sde howto export --format obsidian --to ~/vault/wiki/howto
      mulle-sde howto export --format obsidian --to /tmp/export
      mulle-sde howto export --format obsidian --to /tmp/export --role debugger --topic testing

EOF
   exit 1
}


sde::howto::subscribe_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto subscribe [options] <manifest-url|path>

   Subscribe to a remote howto source. The manifest must be a Markdown file
   with \`x-brain-manifest: 1\` frontmatter, a \`summary\`, and a \`toc\` pointer.
   \`base_url\` is optional and defaults to the manifest URL directory. The TOC
   must contain a Markdown table with an \`ID\` column and an optional \`Members\`
   column. A bundle ID \`role/topic\` maps to \`role/topic/index.md\`; a member ID
   \`role/topic/member\` maps to \`role/topic/member.md\`. The TOC table entries
   are cached locally, so they appear in \`howto list\`, \`howto roles\` and
   \`howto topics\`. Notes are fetched on demand by \`howto show\` and
   \`howto load\`. Subscriptions are recorded globally in SUBSCRIPTIONS.tsv.

   HTTPS is used by default. Plain HTTP and local paths are only accepted
   with an explicit flag.

Options:
      --name <name>    : override the source name from the manifest
      --defer          : record the URL, resolve on the next sync
      --allow-http     : allow plain http:// URLs
      --allow-local    : allow file:// URLs and local paths
      --force          : replace an existing subscription

Examples:
      mulle-sde howto subscribe https://example.org/mulle-sde/howto/BRAIN.md
      mulle-sde howto subscribe --defer https://example.org/mulle-sde/howto/BRAIN.md
      mulle-sde howto subscribe --allow-local file:///tmp/howto-source/BRAIN.md
      mulle-sde howto subscribe --allow-local /tmp/howto-source/BRAIN.md --name demo

EOF
   exit 1
}


sde::howto::unsubscribe_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto unsubscribe <name>

   Remove a subscribed howto source and its cached manifests and notes.

EOF
   exit 1
}


sde::howto::subscriptions_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto subscriptions

   List subscribed howto sources with their source, status, update date and
   manifest URL.

EOF
   exit 1
}


sde::howto::refresh_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto refresh [name]

   Re-fetch one or all subscribed howto sources from their manifest URLs.

EOF
   exit 1
}


sde::howto::brain_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} howto manifest [options]

   Emit a source manifest (BRAIN.md) and TOC.md for the local howto corpus
   in one scan.

   BRAIN.md is the discovery manifest. TOC.md is a Markdown table with
   ID, Title, What it covers, Members, Updated and Tags. IDs are
   \`role/topic\` for a bundle; members are reachable as \`role/topic/member\`.

Options:
      --source <dir>       : howto source tree (default asset/howto if present)
      --output <dir>       : output directory (default .mulle/var/howto)
      --name <name>        : manifest name (default PROJECT_NAME or directory)
      --summary <text>     : manifest summary (default from index.md)
      --out-of-scope <text> : append an out-of-scope boundary to the summary
      --base-url <url>     : base URL for notes (default local file URL)
      --include-deprecated : include deprecated bundles and members

Examples:
      mulle-sde howto manifest
      mulle-sde howto manifest --output asset/howto --base-url https://example.org/howto/
      mulle-sde howto manifest --name mulle-sde-howto

EOF
   exit 1
}


#
# Helper function to ensure dependencies are crafted if in vibecoding mode
# Returns 0 if dependencies are available or were successfully crafted
# Returns 1 if dependencies could not be built
#
sde::howto::ensure_dependencies_crafted()
{
   log_entry "sde::howto::ensure_dependencies_crafted" "$@"

   local purpose="${1:-howto information}"

   include "sde::vibecoding"

   # For test directories, use test craft instead
   if sde::is_test_directory "$PWD"
   then
      local state

      state="$(rexekutor mulle-craft ${MULLE_TECHNICAL_FLAGS:--s} quickstatus -p 2>/dev/null)" || state=""
      [ "${state}" = "complete" ] && return 0

      log_info "Crafting test dependencies to get ${purpose}..."
      rexekutor mulle-sde ${MULLE_TECHNICAL_FLAGS:--s} -DMULLE_VIBECODING=NO test craft
      return $?
   fi

   sde::vibecoding::ensure_dependencies_crafted "${purpose}"
}

#
# Consumed howtos live in the global brain store. Extensions publish a
# BRAIN.md and subscribe it; they do not install a howto payload.
#
#
# Portable frontmatter contract for howto files. This is a constrained YAML
# subset, not general YAML:
#
#   ---
#   key: value
#   ---
#
# The opening fence must be line 1, keys are [a-z][a-z0-9_-]*, values are
# single-line and lists are comma separated. No nesting, no block scalars.
# It is deliberately parseable with shell parameter expansion.
#

sde::howto::_is_frontmatter_fence()
{
   local line="$1"

   line="${line%$'\r'}"
   case "${line}" in
      '---')
         return 0
      ;;

      '---'*)
         line="${line#'---'}"
         line="${line// /}"
         line="${line//$'\t'/}"
         [ -z "${line}" ]
         return $?
      ;;
   esac

   return 1
}


sde::howto::_trim_meta_value()
{
   local text="$1"

   text="${text#"${text%%[!$' \t']*}"}"
   text="${text%"${text##*[!$' \t']}"}"
   RVAL="${text}"
}


sde::howto::_normalize_keywords()
{
   local input="$1"
   local token
   local rest
   local result=""

   rest="${input}"
   while [ -n "${rest}" ]
   do
      token="${rest%%,*}"
      if [ "${token}" = "${rest}" ]
      then
         rest=""
      else
         rest="${rest#*,}"
      fi

      sde::howto::_trim_meta_value "${token}"
      token="${RVAL}"
      [ -z "${token}" ] && continue

      if [ -z "${result}" ]
      then
         result="${token}"
      else
         result="${result}, ${token}"
      fi
   done

   RVAL="${result}"
}


sde::howto::r_howto_meta_load()
{
   local file="$1"
   local line
   local key
   local value
   local rest
   local line_number=0
   local in_frontmatter='NO'
   local frontmatter_done='NO'
   local frontmatter_found='NO'
   local in_code='NO'
   local summary_started='NO'
   local summary_done='NO'
   local body_summary=""
   local body_title=""
   local legacy_keywords=""
   local legacy_keywords_seen='NO'

   HOWTO_META_HAS_FRONTMATTER='NO'
   HOWTO_META_KEYS=""
   HOWTO_META_TITLE=""
   HOWTO_META_SUMMARY=""
   HOWTO_META_KEYWORDS=""
   HOWTO_META_KEYWORDS_DISPLAY=""
   HOWTO_META_UPDATED=""
   HOWTO_META_DATE=""
   HOWTO_META_MEMBER=""
   HOWTO_META_DISPLAY_TITLE=""

   [ -f "${file}" ] || return 1

   while IFS= read -r line || [ -n "${line}" ]
   do
      line_number=$((line_number + 1))
      line="${line%$'\r'}"

      if [ ${line_number} -eq 1 ]
      then
         if sde::howto::_is_frontmatter_fence "${line}"
         then
            in_frontmatter='YES'
            continue
         fi
         frontmatter_done='YES'
      fi

      if [ "${in_frontmatter}" = 'YES' ]
      then
         if sde::howto::_is_frontmatter_fence "${line}"
         then
            in_frontmatter='NO'
            frontmatter_done='YES'
            frontmatter_found='YES'
            continue
         fi

         key="${line%%:*}"
         if [ "${key}" = "${line}" ]
         then
            continue
         fi

         case "${key}" in
            [a-z]*)
            ;;
            *)
               continue
            ;;
         esac

         case "${key}" in
            *[!a-z0-9_-]*)
               continue
            ;;
         esac

         value="${line#*:}"
         sde::howto::_trim_meta_value "${value}"
         value="${RVAL}"

         case "${value}" in
            \"*\")
               value="${value#\"}"
               value="${value%\"}"
            ;;

            \'*\')
               value="${value#\'}"
               value="${value%\'}"
            ;;
         esac

         if [ -z "${HOWTO_META_KEYS}" ]
         then
            HOWTO_META_KEYS="${key}=${value}"
         else
            HOWTO_META_KEYS="${HOWTO_META_KEYS}
${key}=${value}"
         fi

         case "${key}" in
            title)
               HOWTO_META_TITLE="${value}"
            ;;

            summary)
               HOWTO_META_SUMMARY="${value}"
            ;;

            keywords)
               HOWTO_META_KEYWORDS="${value}"
            ;;

            updated)
               HOWTO_META_UPDATED="${value}"
            ;;

            date)
               HOWTO_META_DATE="${value}"
            ;;
         esac
         continue
      fi

      if [ "${frontmatter_done}" = 'NO' ]
      then
         continue
      fi

      case "${line}" in
         '<!--'*)
            rest="${line#<!--}"
            sde::howto::_trim_meta_value "${rest}"
            rest="${RVAL}"
            case "${rest}" in
               [Kk]eywords:*)
                  if [ "${legacy_keywords_seen}" = 'NO' ]
                  then
                     rest="${rest#*eywords:}"
                     rest="${rest%-->*}"
                     sde::howto::_trim_meta_value "${rest}"
                     legacy_keywords="${RVAL}"
                     legacy_keywords_seen='YES'
                  fi
               ;;
            esac
         ;;
      esac

      if [ -z "${body_title}" ]
      then
         case "${line}" in
            '#'[[:space:]]*)
               rest="${line#\#}"
               sde::howto::_trim_meta_value "${rest}"
               body_title="${RVAL}"
            ;;
         esac
      fi

      if [ "${summary_done}" = 'NO' ]
      then
         if [ "${summary_started}" = 'NO' ]
         then
            case "${line}" in
               '')
                  continue
               ;;

               '#'*)
                  continue
               ;;

               '<!--'*)
                  continue
               ;;

               '```'*)
                  if [ "${in_code}" = 'YES' ]
                  then
                     in_code='NO'
                  else
                     in_code='YES'
                  fi
                  continue
               ;;
            esac

            if [ "${in_code}" = 'YES' ]
            then
               continue
            fi

            body_summary="${line}"
            summary_started='YES'
         else
            case "${line}" in
               ''|'#'*|'```'*)
                  summary_done='YES'
               ;;

               '<!--'*)
               ;;

               *)
                  body_summary="${body_summary} ${line}"
               ;;
            esac
         fi
      fi
   done < "${file}"

   HOWTO_META_HAS_FRONTMATTER="${frontmatter_found}"

   if [ -z "${HOWTO_META_TITLE}" ]
   then
      HOWTO_META_TITLE="${body_title}"
   fi

   if [ -z "${HOWTO_META_SUMMARY}" ]
   then
      HOWTO_META_SUMMARY="${body_summary}"
   fi

   if [ -n "${HOWTO_META_KEYWORDS}" ]
   then
      sde::howto::_normalize_keywords "${HOWTO_META_KEYWORDS}"
      HOWTO_META_KEYWORDS_DISPLAY="${RVAL}"
   elif [ "${legacy_keywords_seen}" = 'YES' ]
   then
      HOWTO_META_KEYWORDS="${legacy_keywords}"
      HOWTO_META_KEYWORDS_DISPLAY="${legacy_keywords}"
   fi

   sde::howto::r_howto_member_name "${file}"
   HOWTO_META_MEMBER="${RVAL}"

   if [ -z "${HOWTO_META_TITLE}" ]
   then
      HOWTO_META_DISPLAY_TITLE="${HOWTO_META_MEMBER}"
   else
      HOWTO_META_DISPLAY_TITLE="${HOWTO_META_TITLE}"
   fi

   return 0
}


#
# Return the line number of the closing frontmatter fence in RVAL.
# Returns 1 if the file has no well-formed frontmatter block.
#
sde::howto::r_howto_meta_end()
{
   local file="$1"
   local line
   local line_number=0

   RVAL=""

   [ -f "${file}" ] || return 1

   while IFS= read -r line || [ -n "${line}" ]
   do
      line_number=$((line_number + 1))
      line="${line%$'\r'}"

      if [ ${line_number} -eq 1 ]
      then
         sde::howto::_is_frontmatter_fence "${line}" || return 1
         continue
      fi

      if sde::howto::_is_frontmatter_fence "${line}"
      then
         RVAL="${line_number}"
         return 0
      fi
   done < "${file}"

   return 1
}


#
# Return the value of a frontmatter key in RVAL. Surrounding quotes are
# stripped and whitespace is trimmed. Unknown keys yield an empty RVAL.
#
sde::howto::r_howto_meta()
{
   local file="$1"
   local key="$2"
   local line

   RVAL=""

   [ -f "${file}" ] || return 1
   [ -z "${key}" ] && return 1

   sde::howto::r_howto_meta_load "${file}" || return 1
   [ "${HOWTO_META_HAS_FRONTMATTER}" = 'YES' ] || return 1

   while IFS= read -r line
   do
      case "${line}" in
         "${key}="*)
            RVAL="${line#*=}"
            return 0
         ;;
      esac
   done <<EOF
${HOWTO_META_KEYS}
EOF

   return 0
}


#
# Return the file's member name in RVAL: the last path component without
# extension. A trailing "index" resolves to its topic.
#
sde::howto::r_howto_member_name()
{
   local filepath="$1"
   local relpath
   local member

   relpath="${filepath##*howto/}"
   relpath="${relpath%.md}"
   member="${relpath##*/}"

   if [ "${member}" = 'index' ] && [ "${relpath}" != "${member}" ]
   then
      relpath="${relpath%/*}"
      member="${relpath##*/}"
   fi

   if [ -z "${member}" ] || [ "${member}" = 'index' ]
   then
      r_extensionless_basename "${filepath}"
      member="${RVAL}"
   fi

   RVAL="${member}"
}


#
# Return the note title in RVAL. Precedence: frontmatter "title", then the
# first Markdown heading of the body, then the member name.
#
sde::howto::r_howto_title()
{
   local file="$1"

   RVAL=""

   [ -f "${file}" ] || return 1

   sde::howto::r_howto_meta_load "${file}" || return 1
   RVAL="${HOWTO_META_DISPLAY_TITLE}"
   return 0
}


#
# Return a one-line summary in RVAL. Uses the frontmatter "summary" if
# present, otherwise the first non-heading paragraph of the body.
#
sde::howto::r_howto_summary()
{
   local file="$1"

   RVAL=""

   [ -f "${file}" ] || return 1

   sde::howto::r_howto_meta_load "${file}" || return 1
   RVAL="${HOWTO_META_SUMMARY}"
   return 0
}


#
# Fold a summary onto one line and truncate it for columnar display.
#
sde::howto::r_truncate_summary()
{
   local text="$1"
   local width="${2:-60}"
   local keep

   text="${text//$'\n'/ }"

   if [ ${#text} -le ${width} ]
   then
      RVAL="${text}"
      return 0
   fi

   keep=$((width - 3))
   RVAL="${text:0:${keep}}..."
}


#
# Escape a string for use as a JSON string value.
#
sde::howto::r_json_escape()
{
   local text="$1"

   text="${text//$'\t'/ }"
   text="${text//$'\n'/ }"
   text="${text//$'\r'/ }"
   text="${text//\\/\\\\}"
   text="${text//\"/\\\"}"
   RVAL="${text}"
}


#
# Turn a comma-separated keyword list into a JSON array body.
#
sde::howto::r_json_keyword_array()
{
   local keywords="$1"
   local saved_IFS
   local token
   local result=""

   if [ ! -z "${keywords}" ]
   then
      saved_IFS="${IFS}"
      IFS=', '
      for token in ${keywords}
      do
         [ -z "${token}" ] && continue
         sde::howto::r_json_escape "${token}"
         if [ -z "${result}" ]
         then
            result="\"${RVAL}\""
         else
            result="${result},\"${RVAL}\""
         fi
      done
      IFS="${saved_IFS}"
   fi

   RVAL="${result}"
}


#
# Extract keywords from a howto file. Frontmatter "keywords" wins, the
# legacy HTML comment is the fallback.
# Returns keywords in RVAL as comma-separated string
#
sde::howto::r_extract_keywords()
{
   local file="$1"

   RVAL=""

   [ -f "${file}" ] || return 0

   sde::howto::r_howto_meta_load "${file}" || return 0
   RVAL="${HOWTO_META_KEYWORDS_DISPLAY}"
}


#
# Build the keyword union for a bundle map (member;filepath records).
# Keywords are canonicalized, lowercased, deduped, and sorted.
#
sde::howto::r_collect_bundle_keywords()
{
   local map="$1"
   local line
   local file
   local keywords
   local token
   local all=""
   local result

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue
      file="${line#*;}"

      sde::howto::r_howto_meta_load "${file}"
      keywords="${HOWTO_META_KEYWORDS_DISPLAY}"
      [ -z "${keywords}" ] && continue

      while [ -n "${keywords}" ]
      do
         token="${keywords%%,*}"
         if [ "${token}" = "${keywords}" ]
         then
            keywords=""
         else
            keywords="${keywords#*,}"
         fi

         sde::howto::_trim_meta_value "${token}"
         token="${RVAL}"
         [ -z "${token}" ] && continue

         sde::howto::r_canonical_keyword "${token}"
         r_add_line "${all}" "${RVAL}"
         all="${RVAL}"
      done
   done <<EOF
${map}
EOF

   if [ -z "${all}" ]
   then
      RVAL=""
      return 0
   fi

   result="$(printf '%s\n' "${all}" | LC_ALL=C sort -u | paste -sd, -)"
   result="${result//,/, }"
   RVAL="${result}"
}


#
# Collect howto roots for all brains in the global store. Roots are an
# unordered set: their glob order is not semantic.
#
sde::howto::r_collect_howto_roots()
{
   log_entry "sde::howto::r_collect_howto_roots" "$@"

   local brain_dir
   local brain_root
   local roots=""

   # A publisher may point at an explicit source tree. This is not a
   # consumption root and is only used by `howto brain`.
   if [ ! -z "${MULLE_SDE_HOWTO_ROOTS}" ]
   then
      RVAL="${MULLE_SDE_HOWTO_ROOTS}"
      return 0
   fi

   # All consumed howtos live in the global brain store. Each brain's
   # generated `howto/` directory is a normal howto root.
   sde::howto::r_brain_cache_root
   brain_root="${RVAL}"

   if [ -d "${brain_root}" ]
   then
      shell_enable_nullglob
      for brain_dir in "${brain_root}"/*
      do
         [ -d "${brain_dir}/howto" ] || continue
         r_colon_concat "${roots}" "${brain_dir}/howto"
         roots="${RVAL}"
      done
      shell_disable_nullglob
   fi

   if [ ! -z "${roots}" ]
   then
      roots="$(printf '%s\n' "${roots}" | tr ':' '\n' | LC_ALL=C sort | tr '\n' ':')"
      roots="${roots%:}"
   fi

   RVAL="${roots}"
}

#
# Collect bundle entries as newline-separated records:
#   role;topic;member;filepath
#
# Entries are not shadowed. The same ID may exist in more than one brain;
# callers decide whether to qualify or report the candidates.
#
sde::howto::r_collect_bundle_entries()
{
   log_entry "sde::howto::r_collect_bundle_entries" "$@"

   local roots
   local root
   local file_root
   local entries=""
   local files
   local howto
   local relpath
   local role
   local rest
   local topic
   local member
   local key
   local seen=""
   local -a find_roots

   sde::howto::r_collect_howto_roots
   roots="${RVAL}"

   find_roots=()
   .foreachpath root in ${roots}
   .do
      [ -d "${root}" ] || .continue
      find_roots+=( "${root}" )
   .done

   if [ ${#find_roots[@]} -ne 0 ]
   then
      files="$(find "${find_roots[@]}" -type f -name '*.md' 2>/dev/null | LC_ALL=C sort)"

      while IFS= read -r howto
      do
         [ -z "${howto}" ] && continue

         file_root=""
         for root in "${find_roots[@]}"
         do
            case "${howto}" in
               "${root}/"*)
                  file_root="${root}"
                  break
               ;;
            esac
         done
         [ -z "${file_root}" ] && continue

         relpath="${howto#${file_root}/}"
         case "${relpath}" in
            */*)
               role="${relpath%%/*}"
               rest="${relpath#*/}"
            ;;
            *)
               continue
            ;;
         esac

         case "${rest}" in
            */*)
               topic="${rest%%/*}"
               member="${rest#${topic}/}"
               member="${member%.md}"
            ;;
            *.md)
               topic="${rest%.md}"
               member="index"
            ;;
            *)
               continue
            ;;
         esac

         key="${role};${topic};${member}"

         # Do not add the same file twice. Do not use the key to shadow a
         # note from another brain.
         if ! find_line "${seen}" "${key};${howto}"
         then
            r_add_line "${seen}" "${key};${howto}"
            seen="${RVAL}"

            r_add_line "${entries}" "${key};${howto}"
            entries="${RVAL}"
         fi
      done <<EOF
${files}
EOF
   fi

   RVAL="${entries}"
}


#
# Collect bundle members for a role/topic. If brain is given, only that
# brain is considered. Returns newline-separated records:
#   member;filepath
#
sde::howto::r_collect_bundle_member_map()
{
   log_entry "sde::howto::r_collect_bundle_member_map" "$@"

   local role="$1"
   local topic="$2"
   local wanted_brain="${3:-}"
   local entries
   local map=""
   local line
   local line_role
   local line_topic
   local member
   local filepath
   local brain
   local seen_paths=""

   [ -z "${role}" ] && fail "Missing role"
   [ -z "${topic}" ] && fail "Missing topic"

   sde::howto::r_collect_bundle_entries
   entries="${RVAL}"

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue

      line_role="${line%%;*}"
      line="${line#*;}"
      line_topic="${line%%;*}"
      line="${line#*;}"
      member="${line%%;*}"
      filepath="${line#*;}"

      [ "${line_role}" = "${role}" ] || continue
      [ "${line_topic}" = "${topic}" ] || continue

      if [ ! -z "${wanted_brain}" ]
      then
         sde::howto::r_brain_for_howto_path "${filepath}"
         brain="${RVAL}"
         [ "${brain}" = "${wanted_brain}" ] || continue
      fi

      if ! find_line "${seen_paths}" "${filepath}"
      then
         r_add_line "${seen_paths}" "${filepath}"
         seen_paths="${RVAL}"

         r_add_line "${map}" "${member};${filepath}"
         map="${RVAL}"
      fi
   done <<EOF
${entries}
EOF

   RVAL="${map}"
}


#
# Collect the filepaths of a bundle member across all brains (or one brain).
# Returns newline-separated filepaths in RVAL and the count as return code.
#
sde::howto::r_collect_bundle_member_candidates()
{
   log_entry "sde::howto::r_collect_bundle_member_candidates" "$@"

   local role="$1"
   local topic="$2"
   local member="${3:-index}"
   local wanted_brain="${4:-}"
   local entries
   local line
   local line_role
   local line_topic
   local line_member
   local filepath
   local brain
   local candidates=""
   local seen_paths=""
   local count=0

   sde::howto::r_collect_bundle_entries
   entries="${RVAL}"

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue

      line_role="${line%%;*}"
      line="${line#*;}"
      line_topic="${line%%;*}"
      line="${line#*;}"
      line_member="${line%%;*}"
      filepath="${line#*;}"

      [ "${line_role}" = "${role}" ] || continue
      [ "${line_topic}" = "${topic}" ] || continue
      [ "${line_member}" = "${member}" ] || continue

      if [ ! -z "${wanted_brain}" ]
      then
         sde::howto::r_brain_for_howto_path "${filepath}"
         brain="${RVAL}"
         [ "${brain}" = "${wanted_brain}" ] || continue
      fi

      if ! find_line "${seen_paths}" "${filepath}"
      then
         r_add_line "${seen_paths}" "${filepath}"
         seen_paths="${RVAL}"

         r_add_line "${candidates}" "${filepath}"
         candidates="${RVAL}"
         count=$((count + 1))
      fi
   done <<EOF
${entries}
EOF

   RVAL="${candidates}"
   return ${count}
}


#
# Format ambiguous resolver candidates for display. Sets
# HOWTO_RESOLVE_CANDIDATES to brain/id;summary records.
#
sde::howto::_set_resolve_candidates()
{
   local candidates="$1"
   local filepath
   local id
   local summary
   local result=""

   HOWTO_RESOLVE_CANDIDATES=""

   while IFS= read -r filepath
   do
      [ -z "${filepath}" ] && continue

      sde::howto::r_howto_id "${filepath}"
      id="${RVAL}"
      sde::howto::r_howto_summary "${filepath}"
      summary="${RVAL}"

      r_add_line "${result}" "${id};${summary}"
      result="${RVAL}"
   done <<EOF
${candidates}
EOF

   HOWTO_RESOLVE_CANDIDATES="${result}"
}


#
# Print ambiguous candidates to stderr, one brain/id and summary per line.
#
sde::howto::emit_resolve_candidates()
{
   local candidates="${1:-${HOWTO_RESOLVE_CANDIDATES}}"
   local line
   local id
   local summary

   [ -z "${candidates}" ] && return 0

   log_error "More than one howto provides this ID. Qualify it with a brain:"
   while IFS= read -r line
   do
      [ -z "${line}" ] && continue
      id="${line%%;*}"
      summary="${line#*;}"
      if [ ! -z "${summary}" ]
      then
         printf "   %s  %s\n" "${id}" "${summary}" >&2
      else
         printf "   %s\n" "${id}" >&2
      fi
   done <<EOF
${candidates}
EOF
}


#
# Resolve a specific bundle member. If member is empty, defaults to "index".
# If brain is empty, the ID is resolved across all brains. Returns:
#   0  unique match, filepath in RVAL
#   1  no match
#   2  ambiguous, candidates in HOWTO_RESOLVE_CANDIDATES
#
sde::howto::r_resolve_bundle_member()
{
   log_entry "sde::howto::r_resolve_bundle_member" "$@"

   local role="$1"
   local topic="$2"
   local member="${3:-index}"
   local wanted_brain="${4:-}"
   local candidates
   local count
   local filepath
   local first

   HOWTO_RESOLVE_CANDIDATES=""

   sde::howto::r_collect_bundle_member_candidates "${role}" "${topic}" "${member}" "${wanted_brain}"
   count=$?
   candidates="${RVAL}"

   case ${count} in
      0)
         RVAL=""
         return 1
      ;;

      1)
         RVAL="${candidates}"
         return 0
      ;;
   esac

   sde::howto::_set_resolve_candidates "${candidates}"
   RVAL=""
   return 2
}


sde::howto::r_resolve_bundle_shortcut()
{
   local identifier="$1"

   case "${identifier}" in
      dependency)
         RVAL="coder;dependencies"
         return 0
      ;;

      test|testing)
         RVAL="verifier;testing"
         return 0
      ;;
   esac

   RVAL=""
   return 1
}


#
# Split an optional brain/ prefix from an ID. Sets HOWTO_IDENTIFIER_BRAIN and
# returns the remaining ID in RVAL. A first path component is a brain only if
# the store has a matching brain.
#
sde::howto::r_split_brain_prefix()
{
   local identifier="$1"
   local brain_root
   local first
   local result

   HOWTO_IDENTIFIER_BRAIN=""
   result="${identifier}"

   case "${identifier}" in
      */*)
         first="${identifier%%/*}"

         sde::howto::r_brain_cache_root
         brain_root="${RVAL}"

         if [ -d "${brain_root}/${first}/howto" ]
         then
            HOWTO_IDENTIFIER_BRAIN="${first}"
            result="${identifier#*/}"
         fi
      ;;
   esac

   RVAL="${result}"
}


#
# Resolve an ID of the form [brain/]role/topic[/member]. Falls back to the
# implicit coder role and to shortcuts. Returns:
#   0  unique match, filepath in RVAL
#   1  no match
#   2  ambiguous, candidates in HOWTO_RESOLVE_CANDIDATES
#
sde::howto::r_resolve_identifier()
{
   local identifier="$1"
   local wanted_brain="${2:-}"
   local role
   local rest
   local topic
   local member
   local shortcut_role
   local shortcut_topic
   local rc

   HOWTO_RESOLVE_CANDIDATES=""

   if [ -z "${wanted_brain}" ]
   then
      sde::howto::r_split_brain_prefix "${identifier}"
      identifier="${RVAL}"
      wanted_brain="${HOWTO_IDENTIFIER_BRAIN}"
   fi

   case "${identifier}" in
      */*/*)
         role="${identifier%%/*}"
         rest="${identifier#*/}"
         topic="${rest%%/*}"
         member="${rest#${topic}/}"
         sde::howto::r_resolve_bundle_member "${role}" "${topic}" "${member}" "${wanted_brain}"
         return $?
      ;;

      */*)
         role="${identifier%%/*}"
         topic="${identifier#*/}"
         sde::howto::r_resolve_bundle_member "${role}" "${topic}" 'index' "${wanted_brain}"
         rc=$?
         [ ${rc} -ne 1 ] && return ${rc}

         sde::howto::r_resolve_bundle_member "${topic}" "${role}" 'index' "${wanted_brain}"
         rc=$?
         [ ${rc} -ne 1 ] && return ${rc}

         role='coder'
         topic="${identifier%%/*}"
         member="${identifier#*/}"
         sde::howto::r_resolve_bundle_member "${role}" "${topic}" "${member}" "${wanted_brain}"
         return $?
      ;;
   esac

   sde::howto::r_resolve_bundle_member 'coder' "${identifier}" 'index' "${wanted_brain}"
   rc=$?
   [ ${rc} -ne 1 ] && return ${rc}

   if sde::howto::r_resolve_bundle_shortcut "${identifier}"
   then
      shortcut_role="${RVAL%%;*}"
      shortcut_topic="${RVAL#*;}"

      sde::howto::r_resolve_bundle_member "${shortcut_role}" "${shortcut_topic}" 'index' "${wanted_brain}"
      return $?
   fi

   RVAL=""
   return 1
}


#
# Print the frontmatter block including the fences, if any.
#
sde::howto::_emit_frontmatter()
{
   local filepath="$1"
   local end

   if ! sde::howto::r_howto_meta_end "${filepath}"
   then
      return 0
   fi

   end="${RVAL}"
   rexekutor sed -n "1,${end}p" "${filepath}"
}


#
# Emit a howto file. Frontmatter and comment lines are stripped by default,
# the summary is printed before the body.
#
# Modes: body (default), summary, meta, raw
#
sde::howto::emit_howto_file()
{
   local filepath="$1"
   local mode="${2:-${HOWTO_EMIT_MODE:-body}}"
   local end
   local summary

   log_verbose "Showing howto from ${filepath}"

   # Subscribed brain stubs fetch their note body on demand.
   if sde::howto::r_materialize_brain_note "${filepath}"
   then
      filepath="${RVAL}"
   fi

   case "${mode}" in
      'raw')
         rexekutor cat "${filepath}"
         return 0
      ;;

      'meta')
         sde::howto::_emit_frontmatter "${filepath}"
         return 0
      ;;

      'summary')
         sde::howto::r_howto_summary "${filepath}"
         [ -z "${RVAL}" ] || printf "%s\n" "${RVAL}"
         return 0
      ;;
   esac

   end=0
   if sde::howto::r_howto_meta_end "${filepath}"
   then
      end="${RVAL}"
   fi

   sde::howto::r_howto_summary "${filepath}"
   summary="${RVAL}"

   if [ ! -z "${summary}" ]
   then
      printf "%s\n\n" "${summary}"
   fi

   rexekutor awk -v start="${end}" '
      NR <= start || /^<!--/ { next }
      { print }
   ' "${filepath}"
}


#
# Print bundle members in stable order:
#   index, quirks, patterns, then lexical remainder
#
sde::howto::_emit_bundle_map()
{
   local map="$1"
   local line
   local member
   local filepath
   local remainder=""
   local filtered=""

   if [ "${HOWTO_INCLUDE_DEPRECATED:-NO}" != 'YES' ]
   then
      while IFS= read -r line
      do
         [ -z "${line}" ] && continue
         if ! sde::howto::r_howto_is_deprecated "${line#*;}"
         then
            r_add_line "${filtered}" "${line}"
            filtered="${RVAL}"
         fi
      done <<EOF
${map}
EOF
      map="${filtered}"
      [ -z "${map}" ] && return 0
   fi

   for member in index quirks patterns
   do
      while IFS= read -r line
      do
         [ -z "${line}" ] && continue
         if [ "${line%%;*}" = "${member}" ]
         then
            filepath="${line#*;}"
            sde::howto::emit_howto_file "${filepath}"
            echo ""
         fi
      done <<EOF
${map}
EOF
   done

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue
      member="${line%%;*}"
      case "${member}" in
         index|quirks|patterns)
         ;;
         *)
            r_add_line "${remainder}" "${line}"
            remainder="${RVAL}"
         ;;
      esac
   done <<EOF
${map}
EOF

   if [ ! -z "${remainder}" ]
   then
      remainder="$(printf "%s\n" "${remainder}" | LC_ALL=C sort)"
      while IFS= read -r line
      do
         [ -z "${line}" ] && continue
         filepath="${line#*;}"
         sde::howto::emit_howto_file "${filepath}"
         echo ""
      done <<EOF
${remainder}
EOF
   fi
}


sde::howto::roles()
{
   log_entry "sde::howto::roles" "$@"

   if sde::is_test_directory "${PWD}"
   then
      local parent_dir
      r_dirname "${PWD}"
      parent_dir="${RVAL}"

      rexekutor mudo -e sh -c "cd '${parent_dir}' && mulle-sde howto roles $*"
      return $?
   fi

   [ $# -ne 0 ] && sde::howto::roles_usage "Unexpected argument $1"

   local entries
   local roles=""
   local line
   local role

   sde::howto::r_collect_bundle_entries
   entries="${RVAL}"

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue
      role="${line%%;*}"
      if ! find_line "${roles}" "${role}"
      then
         r_add_line "${roles}" "${role}"
         roles="${RVAL}"
      fi
   done <<EOF
${entries}
EOF

   [ -z "${roles}" ] && return 0
   printf "%s\n" "${roles}" | LC_ALL=C sort
}


sde::howto::topics()
{
   log_entry "sde::howto::topics" "$@"

   if sde::is_test_directory "${PWD}"
   then
      local parent_dir
      r_dirname "${PWD}"
      parent_dir="${RVAL}"

      rexekutor mudo -e sh -c "cd '${parent_dir}' && mulle-sde howto topics $*"
      return $?
   fi

   local role
   local OPTION_ROLE

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::topics_usage
         ;;

         --role)
            shift
            [ $# -eq 0 ] && sde::howto::topics_usage "Missing value for --role"
            OPTION_ROLE="$1"
         ;;

         -*)
            sde::howto::topics_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac
      shift
   done

   local entries
   local line

   sde::howto::r_collect_bundle_entries
   entries="${RVAL}"

   if [ ! -z "${OPTION_ROLE}" ]
   then
      [ $# -ne 0 ] && sde::howto::topics_usage "Unexpected argument $1"
      role="${OPTION_ROLE}"
   else
      role="$1"
      [ $# -gt 1 ] && sde::howto::topics_usage "Too many arguments"
   fi

   sde::howto::r_collect_topics_for_role "${entries}" "${role}"
   local topics="${RVAL}"

   if [ ! -z "${role}" ]
   then
      [ -z "${topics}" ] && return 0
      printf "%s\n" "${topics}" | LC_ALL=C sort
      return 0
   fi

   local roles=""
   local line_role
   local current_topics
   local first_group='YES'

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue
      line_role="${line%%;*}"
      if ! find_line "${roles}" "${line_role}"
      then
         r_add_line "${roles}" "${line_role}"
         roles="${RVAL}"
      fi
   done <<EOF
${entries}
EOF

   [ -z "${roles}" ] && return 0

   roles="$(printf "%s\n" "${roles}" | LC_ALL=C sort)"
   while IFS= read -r line_role
   do
      [ -z "${line_role}" ] && continue
      if [ "${first_group}" = 'NO' ]
      then
         printf "\n"
      fi
      log_info "${line_role}"
      first_group='NO'
      sde::howto::r_collect_topics_for_role "${entries}" "${line_role}"
      current_topics="${RVAL}"
      if [ ! -z "${current_topics}" ]
      then
         while IFS= read -r line
         do
            [ -z "${line}" ] && continue
            printf "   %s\n" "${line}"
         done <<EOF
$(printf "%s\n" "${current_topics}" | LC_ALL=C sort)
EOF
      fi
   done <<EOF
${roles}
EOF
}


sde::howto::r_collect_topics_for_role()
{
   local entries="$1"
   local role="$2"
   local topics=""
   local line
   local line_role
   local topic

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue
      line_role="${line%%;*}"
      [ -z "${role}" -o "${line_role}" = "${role}" ] || continue
      line="${line#*;}"
      topic="${line%%;*}"
      if ! find_line "${topics}" "${topic}"
      then
         r_add_line "${topics}" "${topic}"
         topics="${RVAL}"
      fi
   done <<EOF
${entries}
EOF

   RVAL="${topics}"
}


sde::howto::files()
{
   log_entry "sde::howto::files" "$@"

   if sde::is_test_directory "${PWD}"
   then
      local parent_dir
      r_dirname "${PWD}"
      parent_dir="${RVAL}"

      rexekutor mudo -e sh -c "cd '${parent_dir}' && mulle-sde howto files $*"
      return $?
   fi

   local role
   local topic
   local map
   local line
   local member
   local remainder=""
   local OPTION_ROLE
   local OPTION_TOPIC

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::files_usage
         ;;

         --role)
            shift
            [ $# -eq 0 ] && sde::howto::files_usage "Missing value for --role"
            OPTION_ROLE="$1"
         ;;

         --topic)
            shift
            [ $# -eq 0 ] && sde::howto::files_usage "Missing value for --topic"
            OPTION_TOPIC="$1"
         ;;

         -*)
            sde::howto::files_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac
      shift
   done

   if [ ! -z "${OPTION_ROLE}${OPTION_TOPIC}" ]
   then
      [ $# -ne 0 ] && sde::howto::files_usage "Unexpected argument $1"
      role="${OPTION_ROLE}"
      topic="${OPTION_TOPIC}"
   else
      case $# in
         1)
            role='coder'
            topic="$1"
         ;;

         2)
            role="$1"
            topic="$2"
         ;;

         *)
            [ $# -gt 2 ] && sde::howto::files_usage "Too many arguments"
         ;;
      esac
   fi

   [ -z "${role}" ] && sde::howto::files_usage "Missing role"
   [ -z "${topic}" ] && sde::howto::files_usage "Missing topic"

   sde::howto::r_collect_bundle_member_map "${role}" "${topic}"
   map="${RVAL}"

   [ -z "${map}" ] && fail "No howto bundle '${role}/${topic}' found"

   for member in index quirks patterns
   do
      while IFS= read -r line
      do
         [ -z "${line}" ] && continue
         if [ "${line%%;*}" = "${member}" ]
         then
            printf "%s\n" "${member}"
         fi
      done <<EOF
${map}
EOF
   done

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue
      member="${line%%;*}"
      case "${member}" in
         index|quirks|patterns)
         ;;
         *)
            r_add_line "${remainder}" "${member}"
            remainder="${RVAL}"
         ;;
      esac
   done <<EOF
${map}
EOF

   if [ ! -z "${remainder}" ]
   then
      printf "%s\n" "${remainder}" | LC_ALL=C sort
   fi

   log_info "Show a member with: ${MULLE_USAGE_NAME} howto show --role ${role} --topic ${topic} --file <member>"
}


sde::howto::load()
{
   log_entry "sde::howto::load" "$@"

   if sde::is_test_directory "${PWD}"
   then
      local parent_dir
      r_dirname "${PWD}"
      parent_dir="${RVAL}"

      rexekutor mudo -e sh -c "cd '${parent_dir}' && mulle-sde howto load $*"
      return $?
   fi

   local role
   local topic
   local map
   local OPTION_ROLE
   local OPTION_TOPIC
   local OPTION_INCLUDE_DEPRECATED='NO'

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::load_usage
         ;;

         --role)
            shift
            [ $# -eq 0 ] && sde::howto::load_usage "Missing value for --role"
            OPTION_ROLE="$1"
         ;;

         --topic)
            shift
            [ $# -eq 0 ] && sde::howto::load_usage "Missing value for --topic"
            OPTION_TOPIC="$1"
         ;;

         --include-deprecated)
            OPTION_INCLUDE_DEPRECATED='YES'
         ;;

         -*)
            sde::howto::load_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac
      shift
   done

   if [ ! -z "${OPTION_ROLE}${OPTION_TOPIC}" ]
   then
      [ $# -ne 0 ] && sde::howto::load_usage "Unexpected argument $1"
      role="${OPTION_ROLE}"
      topic="${OPTION_TOPIC}"
   else
      case $# in
         1)
            role='coder'
            topic="$1"
         ;;

         2)
            role="$1"
            topic="$2"
         ;;

         *)
            [ $# -gt 2 ] && sde::howto::load_usage "Too many arguments"
         ;;
      esac
   fi

   [ -z "${role}" ] && sde::howto::load_usage "Missing role"
   [ -z "${topic}" ] && sde::howto::load_usage "Missing topic"

   sde::howto::r_collect_bundle_member_map "${role}" "${topic}"
   map="${RVAL}"

   [ -z "${map}" ] && fail "No howto bundle '${role}/${topic}' found"

   HOWTO_INCLUDE_DEPRECATED="${OPTION_INCLUDE_DEPRECATED}"
   sde::howto::_emit_bundle_map "${map}"
}


#
# Fold a keyword onto a canonical token. Common spellings of a dialect
# should select the same howtos, e.g. "obj" and "objc" (and the long
# "objective-c" form) are all aliases for Objective-C.
#
sde::howto::r_canonical_keyword()
{
   local keyword="$1"

   r_lowercase "${keyword}"
   keyword="${RVAL}"

   case "${keyword}" in
      obj|objective-c|objectivec|objective_c)
         keyword="objc"
      ;;
      c++|cxx|cc|cpp|cplusplus)
         keyword="cpp"
      ;;
   esac

   RVAL="${keyword}"
}


#
# Escape a string for a POSIX extended regular expression.
#
sde::howto::r_escape_regex()
{
   local text="$1"

   RVAL="$(printf '%s' "${text}" | sed 's/[][\\.^$*+?(){}|]/\\&/g')"
}


#
# Match a canonical token against text at word boundaries.
#
sde::howto::r_matches_word_boundary()
{
   local text="$1"
   local token="$2"

   [ -z "${token}" ] && return 0

   r_lowercase "${text}"
   text="${RVAL}"

   case "${text}" in
      "${token}"|"${token}"[!A-Za-z0-9_]*|*[!A-Za-z0-9_]"${token}"|*[!A-Za-z0-9_]"${token}"[!A-Za-z0-9_]*)
         return 0
      ;;
   esac

   return 1
}


#
# Split a query into canonical keyword tokens. Tokens are separated by
# whitespace or commas. Returns newline-separated tokens in RVAL.
#
sde::howto::r_keyword_query_tokens()
{
   local query="$1"
   local token
   local tokens=""

   query="${query//,/ }"
   for token in ${query}
   do
      [ -z "${token}" ] && continue

      sde::howto::r_canonical_keyword "${token}"
      r_add_line "${tokens}" "${RVAL}"
      tokens="${RVAL}"
   done

   RVAL="${tokens}"
}


sde::howto::_matches_loaded_keyword()
{
   local id="$1"
   local keyword="$2"
   local canonical_keyword
   local token
   local saved_IFS

   sde::howto::r_canonical_keyword "${keyword}"
   canonical_keyword="${RVAL}"

   if sde::howto::r_matches_word_boundary "${id}" "${canonical_keyword}"
   then
      return 0
   fi

   if sde::howto::r_matches_word_boundary "${HOWTO_META_DISPLAY_TITLE}" "${canonical_keyword}"
   then
      return 0
   fi

   if sde::howto::r_matches_word_boundary "${HOWTO_META_SUMMARY}" "${canonical_keyword}"
   then
      return 0
   fi

   if [ ! -z "${HOWTO_META_KEYWORDS_DISPLAY}" ]
   then
      saved_IFS="${IFS}"
      IFS=', '
      for token in ${HOWTO_META_KEYWORDS_DISPLAY}
      do
         [ -z "${token}" ] && continue
         sde::howto::r_canonical_keyword "${token}"
         if [ "${RVAL}" = "${canonical_keyword}" ]
         then
            IFS="${saved_IFS}"
            return 0
         fi
      done
      IFS="${saved_IFS}"
   fi

   return 1
}


#
# Check whether a howto file matches all tokens of a query. Tokens match
# exactly against keywords and at word boundaries against ID, summary, and
# title.
#
sde::howto::r_matches_keywords()
{
   local file="$1"
   local query="$2"
   local tokens
   local token
   local id

   sde::howto::r_keyword_query_tokens "${query}"
   tokens="${RVAL}"

   [ -z "${tokens}" ] && return 0

   sde::howto::r_howto_meta_load "${file}" || return 1
   sde::howto::r_howto_id "${file}"
   id="${RVAL}"

   while IFS= read -r token
   do
      [ -z "${token}" ] && continue
      if ! sde::howto::_matches_loaded_keyword "${id}" "${token}"
      then
         return 1
      fi
   done <<EOF
${tokens}
EOF

   return 0
}


#
# Helper function to check if file matches keyword.
# Keywords match exactly. ID, summary, and title match only at word
# boundaries.
#
sde::howto::r_matches_keyword()
{
   local file="$1"
   local keyword="$2"
   local id

   if [ -z "${keyword}" ]
   then
      return 0  # No keyword means match all
   fi

   sde::howto::r_howto_meta_load "${file}" || return 1
   sde::howto::r_howto_id "${file}"
   id="${RVAL}"

   sde::howto::_matches_loaded_keyword "${id}" "${keyword}"
}


sde::howto::r_matches_apropos_word()
{
   local file="$1"
   local word="$2"

   if sde::howto::r_matches_keyword "${file}" "${word}"
   then
     return 0
   fi

   if rexekutor grep -q -i "${word}" "${file}" 2>/dev/null
   then
     return 0
   fi

   return 1
}


sde::howto::r_count_matching_howtos()
{
   local howtos="$1"
   local keyword="$2"
   local howto
   local count=0

   .foreachpath howto in ${howtos}
   .do
     if sde::howto::r_matches_keyword "${howto}" "${keyword}"
     then
        count=$((count + 1))
     fi
   .done

   RVAL="${count}"
}


sde::howto::r_resolve_display_howtos_for_query()
{
   local howtos="$1"
   local identifier="$2"
   local howto
   local name
   local shortcut_role
   local shortcut_topic
   local exact_matches=""
   local candidates
   local count

   if [ -z "${identifier}" ]
   then
      RVAL=""
      return 1
   fi

   sde::howto::r_collect_bundle_member_candidates 'coder' "${identifier}" 'index'
   count=$?
   candidates="${RVAL}"
   if [ ${count} -gt 0 ]
   then
      RVAL="$(printf '%s\n' "${candidates}" | tr '\n' ':')"
      RVAL="${RVAL%:}"
      return 0
   fi

   if sde::howto::r_resolve_bundle_shortcut "${identifier}"
   then
      shortcut_role="${RVAL%%;*}"
      shortcut_topic="${RVAL#*;}"
      sde::howto::r_collect_bundle_member_candidates "${shortcut_role}" "${shortcut_topic}" 'index'
      count=$?
      candidates="${RVAL}"
      if [ ${count} -gt 0 ]
      then
         RVAL="$(printf '%s\n' "${candidates}" | tr '\n' ':')"
         RVAL="${RVAL%:}"
         return 0
      fi
   fi

   .foreachpath howto in ${howtos}
   .do
      sde::howto::r_howto_display_name "${howto}"
      name="${RVAL}"
      if [ "${name}" = "${identifier}" ]
      then
         r_colon_concat "${exact_matches}" "${howto}"
         exact_matches="${RVAL}"
      fi
   .done

   if [ ! -z "${exact_matches}" ]
   then
      RVAL="${exact_matches}"
      return 0
   fi

   RVAL=""
   return 1
}


sde::howto::show_keyword_matches()
{
   local howtos="$1"
   local keywords="$2"
   local preferred_role="${3:-}"
   local found='NO'
   local howto
   local howto_id
   local keyword
   local all_match
   local matches=""
   local preferred_matches=""

   .foreachpath howto in ${howtos}
   .do
      sde::howto::r_howto_meta_load "${howto}" || :
      sde::howto::r_howto_id "${howto}"
      howto_id="${RVAL}"

      all_match='YES'

      .foreachitem keyword in ${keywords}
      .do
         if ! sde::howto::_matches_loaded_keyword "${howto_id}" "${keyword}"
         then
            all_match='NO'
            .break
         fi
      .done

      if [ "${all_match}" = 'YES' ]
      then
         r_colon_concat "${matches}" "${howto}"
         matches="${RVAL}"
         found='YES'

         if [ ! -z "${preferred_role}" ]
         then
            sde::howto::r_howto_role_from_path "${howto}"
            if [ "${RVAL}" = "${preferred_role}" ]
            then
               r_colon_concat "${preferred_matches}" "${howto}"
               preferred_matches="${RVAL}"
            fi
         fi
      fi
   .done

   if [ "${found}" = 'NO' ]
   then
      fail "No howto matching all keywords ${keywords:-\(\)} found"
   fi

   if [ ! -z "${preferred_matches}" ]
   then
      matches="${preferred_matches}"
   fi

   .foreachpath howto in ${matches}
   .do
      sde::howto::emit_howto_file "${howto}"
      echo ""
   .done
}


sde::howto::r_howto_role_from_path()
{
   local filepath="$1"
   local relpath

   relpath="${filepath##*howto/}"

   case "${relpath}" in
      */*)
         RVAL="${relpath%%/*}"
         return 0
      ;;
   esac

   RVAL=""
   return 1
}


sde::howto::r_dependency_reponame_from_howto_path()
{
   local filepath="$1"
   local repo_path

   case "${filepath}" in
      /*/share/*/howto/*)
         repo_path="${filepath%/howto/*}"
         r_basename "${repo_path}"
         return 0
      ;;
   esac

   RVAL=""
   return 1
}


sde::howto::r_howto_source_key()
{
   local brain_root
   local filepath="$1"
   local subdir_path
   local rest

   sde::howto::r_brain_cache_root
   brain_root="${RVAL}"

   case "${filepath}" in
      "${brain_root}/"*/howto/*)
         rest="${filepath#${brain_root}/}"
         RVAL="brain:${rest%%/*}"
         return 0
      ;;

      "${HOME}/.mulle/etc/howto/"*|"${HOME}/.mulle/share/sde/howto/"*)
         RVAL="user"
      ;;
      .mulle/etc/howto/*|.mulle/share/sde/howto/*|asset/howto/*)
         RVAL="project"
      ;;
      .mulle/var/howto/brains/*/howto/*)
         rest="${filepath#.mulle/var/howto/brains/}"
         RVAL="brain:${rest%%/*}"
      ;;
      */.mulle/var/howto/brains/*/howto/*)
         rest="${filepath#*/.mulle/var/howto/brains/}"
         RVAL="brain:${rest%%/*}"
      ;;
      /*)
         if sde::howto::r_dependency_reponame_from_howto_path "${filepath}"
         then
            RVAL="dependency:${RVAL}"
         else
            RVAL="absolute"
         fi
      ;;
      */.mulle/*/howto/*)
         subdir_path="${filepath%%/.mulle/*}"
         r_basename "${subdir_path}"
         RVAL="subdir:${RVAL}"
      ;;
      *)
         RVAL="project"
      ;;
   esac
}


sde::howto::r_howto_display_name()
{
   local filepath="$1"
   local relpath
   local name
   local role
   local topic
   local member
   local brain
   local subdir_path

   relpath="${filepath##*howto/}"

   case "${relpath}" in
      */*/*.md)
         role="${relpath%%/*}"
         relpath="${relpath#*/}"
         topic="${relpath%%/*}"
         member="${relpath#${topic}/}"
         member="${member%.md}"
         if [ "${member}" = 'index' ]
         then
            name="${role}/${topic}"
         else
            name="${role}/${topic}/${member}"
         fi
      ;;

      */*.md)
         role="${relpath%%/*}"
         topic="${relpath#*/}"
         topic="${topic%.md}"
         name="${role}/${topic}"
      ;;

      *.md)
         r_basename "${filepath}"
         r_extensionless_basename "${RVAL}"
         name="${RVAL}"
      ;;

      *)
         name="${relpath}"
      ;;
   esac

   if sde::howto::r_brain_for_howto_path "${filepath}"
   then
      brain="${RVAL}"
      name="${brain}/${name}"
   else
      case "${filepath}" in
         /*)
         ;;
         */.mulle/*/howto/*)
            subdir_path="${filepath%%/.mulle/*}"
            r_basename "${subdir_path}"
            name="${RVAL}/${name}"
         ;;
      esac
   fi

   RVAL="${name}"
}


sde::howto::r_howto_topic_display_name()
{
   local filepath="$1"
   local relpath
   local name
   local role
   local topic
   local brain
   local subdir_path

   relpath="${filepath##*howto/}"

   case "${relpath}" in
      */*/*.md)
         role="${relpath%%/*}"
         relpath="${relpath#*/}"
         topic="${relpath%%/*}"
         name="${role}/${topic}"
      ;;

      */*.md)
         role="${relpath%%/*}"
         topic="${relpath#*/}"
         topic="${topic%.md}"
         name="${role}/${topic}"
      ;;

      *.md)
         r_basename "${filepath}"
         r_extensionless_basename "${RVAL}"
         name="${RVAL}"
      ;;

      *)
         name="${relpath}"
      ;;
   esac

   if sde::howto::r_brain_for_howto_path "${filepath}"
   then
      brain="${RVAL}"
      name="${brain}/${name}"
   else
      case "${filepath}" in
         /*)
         ;;
         */.mulle/*/howto/*)
            subdir_path="${filepath%%/.mulle/*}"
            r_basename "${subdir_path}"
            name="${RVAL}/${name}"
         ;;
      esac
   fi

   RVAL="${name}"
}


sde::howto::r_howto_display_label()
{
   local brain_root
   local howto="$1"
   local rest

   sde::howto::r_brain_cache_root
   brain_root="${RVAL}"

   case "${howto}" in
      "${brain_root}/"*/howto/*)
         rest="${howto#${brain_root}/}"
         RVAL="(source:${rest%%/*})"
         return 0
      ;;

      "${HOME}/.mulle/etc/howto/"*|"${HOME}/.mulle/share/sde/howto/"*)
         RVAL="(user)"
      ;;
      .mulle/etc/howto/*)
         RVAL="(local)"
      ;;
      .mulle/share/sde/howto/*)
         RVAL=""
      ;;
      .mulle/var/howto/brains/*/howto/*)
         rest="${howto#.mulle/var/howto/brains/}"
         RVAL="(source:${rest%%/*})"
      ;;
      */.mulle/var/howto/brains/*/howto/*)
         rest="${howto#*/.mulle/var/howto/brains/}"
         RVAL="(source:${rest%%/*})"
      ;;
      asset/howto/*)
         RVAL="(local)"
      ;;
      /*)
         if sde::howto::r_dependency_reponame_from_howto_path "${howto}"
         then
            RVAL="(${RVAL})"
         else
            RVAL=""
         fi
      ;;
      *)
         RVAL=""
      ;;
   esac
}


#
# Display a sorted colon-separated list of howto paths with numbering.
# count numbers reflect position in the full sorted list; only items matching
# keyword are printed (so numbers may not be contiguous when filtering).
#
# Fields after the name are summary, [keywords], scope label and the
# frontmatter "updated" date. Empty fields are omitted, so files without
# frontmatter render exactly as before.
#
sde::howto::_display_sorted_list()
{
   local howtos="$1"
   local keyword="$2"
   local show_keywords="$3"
   local show_summary="${4:-YES}"
   local json="${5:-NO}"

   local count=0
   local howto
   local howto_id
   local name
   local display_name
   local label
   local keywords_str
   local summary
   local updated
   local entry
   local json_keywords
   local json_entry
   local json_entries=""

   .foreachpath howto in ${howtos}
   .do
      count=$((count + 1))

      sde::howto::r_howto_meta_load "${howto}" || :
      sde::howto::r_howto_id "${howto}"
      howto_id="${RVAL}"

      if [ -z "${keyword}" ] || sde::howto::_matches_loaded_keyword "${howto_id}" "${keyword}"
      then
         sde::howto::r_howto_display_name "${howto}"
         name="${RVAL}"
         display_name="${name}"
         sde::howto::r_howto_display_label "${howto}"
         label="${RVAL}"

         keywords_str=""
         if [ "${show_keywords}" = 'YES' ]
         then
            keywords_str="${HOWTO_META_KEYWORDS_DISPLAY}"
         fi

         summary=""
         if [ "${show_summary}" = 'YES' ]
         then
            sde::howto::r_truncate_summary "${HOWTO_META_SUMMARY}" 60
            summary="${RVAL}"
         fi

         updated="${HOWTO_META_UPDATED}"
         if [ -z "${updated}" ]
         then
            updated="${HOWTO_META_DATE}"
         fi

         if [ "${json}" = 'YES' ]
         then
            sde::howto::r_json_keyword_array "${keywords_str}"
            json_keywords="${RVAL}"

            sde::howto::r_json_escape "${display_name}"
            json_entry="{\"number\":${count},\"name\":\"${RVAL}\""

            sde::howto::r_json_escape "${summary}"
            json_entry="${json_entry},\"summary\":\"${RVAL}\""
            json_entry="${json_entry},\"keywords\":[${json_keywords}]"

            sde::howto::r_json_escape "${updated}"
            json_entry="${json_entry},\"updated\":\"${RVAL}\""

            sde::howto::r_json_escape "${label}"
            json_entry="${json_entry},\"label\":\"${RVAL}\"}"

            if [ -z "${json_entries}" ]
            then
               json_entries="${json_entry}"
            else
               json_entries="${json_entries},
${json_entry}"
            fi
         else
            entry="$(printf "%2d. %-30s" "${count}" "${display_name}")"
            if [ ! -z "${summary}" ]
            then
               entry="${entry}  ${summary}"
            fi
            if [ ! -z "${keywords_str}" ]
            then
               entry="${entry}  [${keywords_str}]"
            fi
            if [ ! -z "${label}" ]
            then
               entry="${entry}  ${label}"
            fi
            if [ ! -z "${updated}" ]
            then
               entry="${entry}  @${updated}"
            fi
            printf "%s\n" "${entry}"
         fi
      fi
   .done

   if [ "${json}" = 'YES' ]
   then
      if [ -z "${json_entries}" ]
      then
         printf "[]\n"
      else
         printf "[\n%s\n]\n" "${json_entries}"
      fi
   fi
}


#
# BRAIN.md and TOC.md at a howto root are derived metadata, not notes.
#
sde::howto::r_howto_is_reserved_file()
{
   local filepath="$1"

   r_basename "${filepath}"
   case "${RVAL}" in
      BRAIN.md|TOC.md|brain.md|toc.md)
         return 0
      ;;
   esac
   return 1
}


#
# Add a flat howto file to a basename deduplication list. Returns 0 and the
# updated list in RVAL, if the basename is new. Returns 1 if it was seen.
#
sde::howto::_append_flat_howto()
{
   local howto="$1"
   local seen="$2"
   local basename

   if sde::howto::r_howto_is_reserved_file "${howto}"
   then
      RVAL="${seen}"
      return 1
   fi

   r_basename "${howto}"
   r_extensionless_basename "${RVAL}"
   basename="${RVAL}"

   if find_line "${seen}" "${basename}"
   then
      RVAL="${seen}"
      return 1
   fi

   r_add_line "${seen}" "${basename}"
}


#
# Collect all howtos in predictable order
# Parameters:
#   $1 - optional keyword filter
#   $2 - 'YES' to display, 'NO' to just collect
# Returns howtos in RVAL
#
sde::howto::r_collect_howtos()
{
   log_entry "sde::howto::r_collect_howtos" "$@"

   local basename
   local count=0
   local display="${2:-NO}"
   local filter_toplevel="${4:-NO}"
   local howto
   local howtos=""
   local keyword="$1"
   local root
   local roots
   local seen_basenames=""
   local show_keywords="${3:-NO}"
   local sorted_howtos

   # The test directory inherits store roots anyway. There is no project
   # howto tree to inherit from anymore.
   sde::howto::r_collect_howto_roots
   roots="${RVAL}"

   shell_enable_nullglob
   .foreachpath root in ${roots}
   .do
      [ -d "${root}" ] || .continue

      for howto in "${root}"/*.md
      do
         [ -f "${howto}" ] || continue

         if sde::howto::r_howto_is_reserved_file "${howto}"
         then
            continue
         fi

         if sde::howto::_append_flat_howto "${howto}" "${seen_basenames}"
         then
            seen_basenames="${RVAL}"
            count=$((count + 1))

            r_colon_concat "${howtos}" "${howto}"
            howtos="${RVAL}"
         fi
      done
   .done
   shell_disable_nullglob

   if [ ! -z "${howtos}" ]
   then
      sorted_howtos="$(echo "${howtos}" | tr ':' '\n' | sort | tr '\n' ':')"
      sorted_howtos="${sorted_howtos%:}"
   fi

   RVAL="${sorted_howtos}"

   if [ "${display}" = 'YES' ]
   then
      sde::howto::_display_sorted_list "${sorted_howtos}" "${keyword}" "${show_keywords}"
   fi

   return ${count}
}
sde::howto::r_collect_bundle_entries_filtered()
{
   log_entry "sde::howto::r_collect_bundle_entries_filtered" "$@"

   # Everything is in the global store now. There is no dependency layer
   # to filter here.
   sde::howto::r_collect_bundle_entries
}

sde::howto::r_collect_bundle_topic_howtos()
{
   log_entry "sde::howto::r_collect_bundle_topic_howtos" "$@"

   local filter_toplevel="${1:-NO}"
   local entries
   local map=""
   local line
   local filepath
   local role
   local topic
   local member
   local source_key
   local existing_line
   local existing_source_key
   local existing_role
   local existing_topic
   local existing_member
   local tmp
   local howtos=""
   local sorted_howtos=""
   local count=0

   sde::howto::r_collect_bundle_entries_filtered "${filter_toplevel}"
   entries="${RVAL}"

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue

      role="${line%%;*}"
      tmp="${line#*;}"
      topic="${tmp%%;*}"
      tmp="${tmp#*;}"
      member="${tmp%%;*}"
      filepath="${tmp#*;}"

      sde::howto::r_howto_source_key "${filepath}"
      source_key="${RVAL}"
      existing_line=""
      existing_member=""

      while IFS= read -r line
      do
         [ -z "${line}" ] && continue

         existing_source_key="${line%%;*}"
         tmp="${line#*;}"
         existing_role="${tmp%%;*}"
         tmp="${tmp#*;}"
         existing_topic="${tmp%%;*}"
         tmp="${tmp#*;}"
         existing_member="${tmp%%;*}"

         if [ "${existing_source_key}" = "${source_key}" ] &&
            [ "${existing_role}" = "${role}" ] &&
            [ "${existing_topic}" = "${topic}" ]
         then
            existing_line="${line}"
            break
         fi
      done <<EOF
${map}
EOF

      if [ -z "${existing_line}" ]
      then
         r_add_line "${map}" "${source_key};${role};${topic};${member};${filepath}"
         map="${RVAL}"
      else
         # A role-level file (<topic>.md) beats a member of a directory bundle
         # of the same name, but only within the same source. A lower
         # precedence source must never replace a higher one.
         if [ "${existing_source_key}" = "${source_key}" ] &&
            [ "${existing_member}" != 'index' ] &&
            [ "${member}" = 'index' ]
         then
            tmp=""
            while IFS= read -r line
            do
               [ -z "${line}" ] && continue
               [ "${line}" = "${existing_line}" ] && continue
               r_add_line "${tmp}" "${line}"
               tmp="${RVAL}"
            done <<EOF
${map}
EOF
            map="${tmp}"
            r_add_line "${map}" "${source_key};${role};${topic};${member};${filepath}"
            map="${RVAL}"
         fi
      fi
   done <<EOF
${entries}
EOF

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue
      filepath="${line##*;}"
      count=$((count + 1))
      r_colon_concat "${howtos}" "${filepath}"
      howtos="${RVAL}"
   done <<EOF
${map}
EOF

   if [ ! -z "${howtos}" ]
   then
      sorted_howtos="$(echo "${howtos}" | tr ':' '\n' | sort | tr '\n' ':')"
      sorted_howtos="${sorted_howtos%:}"
   fi

   RVAL="${sorted_howtos}"
   return ${count}
}


sde::howto::r_collect_display_howtos()
{
   log_entry "sde::howto::r_collect_display_howtos" "$@"

   local filter_toplevel="${1:-NO}"
   local howtos
   local bundle_howtos
   local filepath
   local seen_paths=""
   local count
   local sorted_howtos=""

   sde::howto::r_collect_howtos "" 'NO' 'NO' "${filter_toplevel}"
   count=$?
   howtos="${RVAL}"

   .foreachpath filepath in ${howtos}
   .do
      r_add_line "${seen_paths}" "${filepath}"
      seen_paths="${RVAL}"
   .done

   sde::howto::r_collect_bundle_topic_howtos "${filter_toplevel}"
   bundle_howtos="${RVAL}"

   .foreachpath filepath in ${bundle_howtos}
   .do
      if ! find_line "${seen_paths}" "${filepath}"
      then
         count=$((count + 1))
         r_add_line "${seen_paths}" "${filepath}"
         seen_paths="${RVAL}"
         r_colon_concat "${howtos}" "${filepath}"
         howtos="${RVAL}"
      fi
   .done

   if [ ! -z "${howtos}" ]
   then
      sorted_howtos="$(echo "${howtos}" | tr ':' '\n' | sort | tr '\n' ':')"
      sorted_howtos="${sorted_howtos%:}"
   fi

   RVAL="${sorted_howtos}"
   return ${count}
}


sde::howto::r_collect_search_howtos()
{
   log_entry "sde::howto::r_collect_search_howtos" "$@"

   local filter_toplevel="${1:-NO}"
   local howtos
   local entries
   local line
   local filepath
   local role
   local topic
   local member
   local source_key
   local seen_paths=""
   local seen_keys=""
   local count
   local sorted_howtos=""
   local key
   local tmp

   sde::howto::r_collect_howtos "" 'NO' 'NO' "${filter_toplevel}"
   count=$?
   howtos="${RVAL}"

   .foreachpath filepath in ${howtos}
   .do
      r_add_line "${seen_paths}" "${filepath}"
      seen_paths="${RVAL}"
   .done

   sde::howto::r_collect_bundle_entries_filtered "${filter_toplevel}"
   entries="${RVAL}"

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue

      role="${line%%;*}"
      tmp="${line#*;}"
      topic="${tmp%%;*}"
      tmp="${tmp#*;}"
      member="${tmp%%;*}"
      filepath="${tmp#*;}"

      sde::howto::r_howto_source_key "${filepath}"
      source_key="${RVAL}"
      key="${source_key};${role};${topic};${member}"

      if ! find_line "${seen_keys}" "${key}"
      then
         r_add_line "${seen_keys}" "${key}"
         seen_keys="${RVAL}"

         if ! find_line "${seen_paths}" "${filepath}"
         then
            count=$((count + 1))
            r_add_line "${seen_paths}" "${filepath}"
            seen_paths="${RVAL}"
            r_colon_concat "${howtos}" "${filepath}"
            howtos="${RVAL}"
         fi
      fi
   done <<EOF
${entries}
EOF

   if [ ! -z "${howtos}" ]
   then
      sorted_howtos="$(echo "${howtos}" | tr ':' '\n' | sort | tr '\n' ':')"
      sorted_howtos="${sorted_howtos%:}"
   fi

   RVAL="${sorted_howtos}"
   return ${count}
}


sde::howto::list()
{
   log_entry "sde::howto::list" "$@"

   local keyword
   local show_keywords='YES'
   local show_summary='YES'
   local output_json='NO'
   local OPTION_ALL
   local vibecoding

   # Get vibecoding setting from environment
   vibecoding="$(mulle-env --search-here environment get MULLE_VIBECODING 2>/dev/null)" || vibecoding="${MULLE_VIBECODING}"

   # Default based on vibecoding mode
   if [ "${vibecoding}" = 'YES' ]
   then
      OPTION_ALL='YES'
   else
      OPTION_ALL='NO'
   fi
   
   # Parse options
   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::list_usage
         ;;

         --all|--full)
            OPTION_ALL='YES'
         ;;

         --flat)
            OPTION_ALL='NO'
         ;;

         --no-keywords)
            show_keywords='NO'
         ;;

         --no-summary)
            show_summary='NO'
         ;;

         --json)
            output_json='YES'
         ;;
         
         -*)
            sde::howto::list_usage "Unknown option $1"
         ;;
         
         *)
            keyword="$1"
         ;;
      esac
      shift
   done
   
   # Show current directory context
   local pwd_basename

   r_basename "${PWD}"
   pwd_basename="${RVAL}"

   # Ensure dependencies are crafted
   if ! sde::howto::ensure_dependencies_crafted "additional howto information"
   then
      log_warning "Dependencies not yet crafted. Run 'mulle-sde craft' to get howtos from dependencies."
   fi
   
   log_info "Howtos"
   
   # as we are not immediately running in a subshell
   # DEPENDENCY_DIR might not be available though, so that's not an error
   # we just skip that
   
   # Invert OPTION_ALL to filter_toplevel logic
   local filter_toplevel
   if [ "${OPTION_ALL}" = 'YES' ]
   then
      filter_toplevel='NO'
   else
      filter_toplevel='YES'
   fi

    sde::howto::r_collect_display_howtos "${filter_toplevel}"
    local count=$?
    local howtos="${RVAL}"

    if [ ! -z "${keyword}" ]
    then
       if sde::howto::r_resolve_display_howtos_for_query "${howtos}" "${keyword}"
       then
          howtos="${RVAL}"
          count=1
       fi
    fi

    sde::howto::_display_sorted_list "${howtos}" "${keyword}" "${show_keywords}" "${show_summary}" "${output_json}"

    local displayed_count="${count}"
    if [ ! -z "${keyword}" ]
    then
       sde::howto::r_count_matching_howtos "${howtos}" "${keyword}"
       displayed_count="${RVAL}"
    fi

    if [ ${displayed_count} -eq 0 ]
    then
      if [ ! -z "${keyword}" ]
      then
         fail "No howto files found matching '${keyword}'"
      fi
      log_info "No howto files found"
   fi

   # Hint about AI skills found in any dot-dir under the project root
   local _dotdir
   local _skillsdirs

   _skillsdirs=""
   for _dotdir in "${MULLE_VIRTUAL_ROOT:-.}"/.*
   do
      if [ -d "${_dotdir}/skills" ]
      then
         _skillsdirs="${_skillsdirs} ${_dotdir##*/}/skills"
      fi
   done

   if [ -n "${_skillsdirs}" ]
   then
      log_info "Agent skills available in:${_skillsdirs}"
   fi

   return 0
}


sde::howto::keywords()
{
   log_entry "sde::howto::keywords" "$@"
   
   # Parse options
   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::keywords_usage
         ;;

         -*)
            sde::howto::keywords_usage "Unknown option $1"
         ;;
         
         *)
            sde::howto::keywords_usage "Unexpected argument $1"
         ;;
      esac
      shift
   done
   
    # Collect all searchable howtos silently
    sde::howto::r_collect_search_howtos 'NO'
    local count=$?
    local howtos="${RVAL}"
   
   if [ ${count} -eq 0 ]
   then
      log_info "No howto files found"
      return 1
   fi
   
   # Collect all keywords
   local all_keywords
   local howto
   local keywords_line
   
   .foreachpath howto in ${howtos}
   .do
      # Use the shared parser, so frontmatter keywords are found too
      sde::howto::r_extract_keywords "${howto}"
      keywords_line="${RVAL}"
      
      if [ ! -z "${keywords_line}" ]
      then
         
         # Trim whitespace and add to collection
         keywords_line="$(echo "${keywords_line}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
         
         if [ ! -z "${keywords_line}" ]
         then
            r_concat "${all_keywords}" "${keywords_line}"
            all_keywords="${RVAL}"
         fi
      fi
   .done
   
   if [ -z "${all_keywords}" ]
   then
      log_info "No keywords found in howto files"
      return 0
   fi
   
   # Split by spaces and commas, canonicalize, sort unique
   echo "${all_keywords}" | tr ' ,' '\n' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | grep -v '^$' | \
      while IFS= read -r token
      do
         sde::howto::r_canonical_keyword "${token}"
         printf '%s\n' "${RVAL}"
      done | LC_ALL=C sort -u

   return 0
}


sde::howto::grep()
{
   log_entry "sde::howto::grep" "$@"
   
   local pattern
   
   # Parse options
   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::grep_usage
         ;;

         -*)
            sde::howto::grep_usage "Unknown option $1"
         ;;
         
         *)
            [ ! -z "${pattern}" ] && sde::howto::grep_usage "Too many arguments"
            pattern="$1"
         ;;
      esac
      shift
   done
   
   [ -z "${pattern}" ] && sde::howto::grep_usage "Missing pattern for grep"
   
    # Collect all searchable howtos silently
    sde::howto::r_collect_search_howtos 'NO'
    local count=$?
    local howtos="${RVAL}"
   
   if [ ${count} -eq 0 ]
   then
      log_info "No howto files found"
      return 1
   fi
   
   # Grep through all files with local context, grouped by file
   local howto
   local found='NO'
   local first='YES'
   local matches
   local display_name
   local label

   .foreachpath howto in ${howtos}
   .do
     matches="$(rexekutor grep -n -C 1 -i "${pattern}" "${howto}" 2>/dev/null)"
     [ -z "${matches}" ] && .continue

     if [ "${first}" = 'NO' ]
     then
        printf "\n"
     fi
     first='NO'
     found='YES'

     sde::howto::r_howto_display_name "${howto}"
     display_name="${RVAL}"
     sde::howto::r_howto_display_label "${howto}"
     label="${RVAL}"

     if [ ! -z "${label}" ]
     then
        log_info "${display_name} ${label}"
     else
        log_info "${display_name}"
     fi
     printf "%s\n" "${matches}"
   .done
   
   if [ "${found}" = 'NO' ]
   then
      log_info "No matches found for '${pattern}'"
      return 1
   fi
   
   return 0
}


sde::howto::ask()
{
   log_entry "sde::howto::ask" "$@"

   local ai
   local howto
   local howtos
   local model
   local prompt
   local prompt_dir
   local provider
   local question
   local rc
   local url

   provider="${MULLE_SDE_HOWTO_AI_PROVIDER:-openrouter}"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::ask_usage
         ;;

         -p|--provider)
            [ $# -ge 2 ] || sde::howto::ask_usage "Missing value for $1"
            provider="$2"
            shift
         ;;

         --local)
            provider='local'
         ;;

         -m|--model)
            [ $# -ge 2 ] || sde::howto::ask_usage "Missing value for $1"
            model="$2"
            shift
         ;;

         -u|--url)
            [ $# -ge 2 ] || sde::howto::ask_usage "Missing value for $1"
            url="$2"
            shift
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::howto::ask_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac
      shift
   done

   question="$*"
   if [ -z "${question}" -a ! -t 0 ]
   then
      question="`cat`"
   fi
   [ -z "${question}" ] && sde::howto::ask_usage "Missing question"

   case "${provider}" in
      ''|openrouter)
         provider='openrouter'
         model="${model:-${MULLE_AI_MODEL:-openrouter/auto}}"
      ;;

      local|ollama)
         provider='local'
         model="${model:-${MULLE_AI_MODEL:-${OLLAMA_MODEL:-}}}"
         if [ -z "${model}" ]
         then
            sde::howto::ask_usage "Provider \"local\" needs --model or MULLE_AI_MODEL/OLLAMA_MODEL"
         fi
      ;;

      opencode|github-copilot|kiro-cli)
         sde::howto::ask_usage "Provider \"${provider}\" runs an agentic CLI, use openrouter or local"
      ;;

      *)
         sde::howto::ask_usage "Unknown provider \"${provider}\""
      ;;
   esac

   ai="${MULLE_SDE_HOWTO_AI:-mulle-ai}"
   if ! command -v "${ai}" >/dev/null 2>&1
   then
      fail "mulle-ai executable \"${ai}\" not found.
Install mulle-ai or set MULLE_SDE_HOWTO_AI."
   fi

   sde::howto::r_collect_search_howtos 'NO'
   howtos="${RVAL}"

   r_make_tmp_directory || return 1
   prompt_dir="${RVAL}"

   set -- --provider "${provider}" --no-src --search-path "${prompt_dir}"
   if [ ! -z "${model}" ]
   then
      set -- "$@" --model "${model}"
   fi
   if [ ! -z "${url}" ]
   then
      set -- "$@" --url "${url}"
   fi

   .foreachpath howto in ${howtos}
   .do
      [ -f "${howto}" ] || .continue
      set -- "$@" --attach "${howto}"
   .done

   set -- "$@" -

   prompt="Answer the question below using only the attached mulle-sde howto documentation.
Do not run commands, do not use tools, and do not modify files.
If the howto documentation does not answer the question, say so and name the closest topic.

Question: ${question}"

   rc=0
   printf '%s\n' "${prompt}" | exekutor "${ai}" "$@" || rc=$?
   rmdir_safer "${prompt_dir}"
   return ${rc}
}

sde::howto::search()
{
   log_entry "sde::howto::search" "$@"

   local howtos
   local howto
   local id
   local query
   local results=""
   local summary
   local us

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::search_usage
         ;;

         -*)
            sde::howto::search_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac
      shift
   done

   [ $# -eq 0 ] && sde::howto::search_usage "Missing query"

   query="$*"

   sde::howto::r_collect_search_howtos 'NO'
   howtos="${RVAL}"

   [ -z "${howtos}" ] && return 0

   us="$(printf '\037')"

   .foreachpath howto in ${howtos}
   .do
      if ! sde::howto::r_matches_keywords "${howto}" "${query}"
      then
         .continue
      fi

      sde::howto::r_howto_id "${howto}"
      id="${RVAL}"
      summary="${HOWTO_META_SUMMARY}"

      r_add_line "${results}" "${id}${us}${summary}"
      results="${RVAL}"
   .done

   if [ -z "${results}" ]
   then
      log_info "No howto matching all query tokens '${query}' found"
      return 1
   fi

   printf "%-48s %s\n" "SOURCE/ID" "SUMMARY"
   printf "%s\n" "${results}" | LC_ALL=C sort | \
      while IFS="${us}" read -r id summary
      do
         printf "%-48s %s\n" "${id}" "${summary}"
      done

   return 0
}


#
# `apropos` is kept as a compatibility alias. It no longer does its own
# keyword scan, but redirects to `mulle-sde search`, which is backed by the
# search index and finds more than a keyword scan ever did.
#
sde::howto::apropos()
{
   log_entry "sde::howto::apropos" "$@"

   include "sde::search"
   include "sde::inspect"

   log_info "\`apropos\` is deprecated, using \`mulle-sde search --howto\` instead"

   sde::search::query_main --howto "$@"
}


#
# The original keyword implementation. Only used as a fallback by
# `sde::search::fallback_query`, when the search index is unavailable.
#
sde::howto::_apropos()
{
   log_entry "sde::howto::_apropos" "$@"

   local question

   # Parse options
   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::apropos_usage
         ;;

         -*)
            sde::howto::apropos_usage "Unknown option $1"
         ;;

         *)
            [ ! -z "${question}" ] && sde::howto::apropos_usage "Too many arguments"
            question="$1"
         ;;
      esac
      shift
   done

   [ -z "${question}" ] && sde::howto::apropos_usage "Missing question"

    # Collect all searchable howtos silently
    sde::howto::r_collect_search_howtos 'NO'
    local count=$?
    local howtos="${RVAL}"

   if [ ${count} -eq 0 ]
   then
      log_info "No howto files found"
      return 1
   fi

   local display_howtos
   local display_count
   local keywords
   local word
   local howto
   local score
   local seen=""
   local topic_matches=""
   local key
   local display_name
   local label
   local keywords_str
   local result_path
   local number=0

   sde::howto::r_collect_display_howtos 'NO'
   display_count=$?
   display_howtos="${RVAL}"

   if [ ${display_count} -gt 0 ]
   then
      if sde::howto::r_resolve_display_howtos_for_query "${display_howtos}" "${question}"
      then
         log_info "Howtos"
         sde::howto::_display_sorted_list "${RVAL}" "" 'YES'
         return 0
      fi
   fi

   keywords="$(echo "${question}" | \
      tr '[:upper:]' '[:lower:]' | \
      sed 's/[^a-z0-9 ]/ /g' | \
      tr -s ' ' '\n' | \
      grep -v -E '^(how|do|i|a|an|the|is|are|to|in|for|of|with|what|where|when|why|can|could|should|would|explain|show|tell|me|about)$' | \
      tr '\n' ' ' | \
      sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"

   if [ -z "${keywords}" ]
   then
      log_warning "Could not extract meaningful keywords from question"
      keywords="${question}"
   fi

   .foreachpath howto in ${howtos}
   .do
      score=0
      .foreachword word in ${keywords}
      .do
         if sde::howto::r_matches_apropos_word "${howto}" "${word}"
         then
            score=$((score + 1))
         fi
      .done

      [ ${score} -eq 0 ] && .continue

      sde::howto::r_howto_topic_display_name "${howto}"
      display_name="${RVAL}"
      sde::howto::r_howto_source_key "${howto}"
      key="${RVAL};${display_name}"
      if find_line "${seen}" "${key}"
      then
         .continue
      fi

      r_add_line "${seen}" "${key}"
      seen="${RVAL}"
      r_add_line "${topic_matches}" "${howto}"
      topic_matches="${RVAL}"
   .done

   if [ -z "${topic_matches}" ]
   then
      log_info "No howto topics found for '${question}'"
      return 1
   fi

   log_info "Howtos"
   while IFS= read -r result_path
   do
      [ -z "${result_path}" ] && continue

      number=$((number + 1))
      sde::howto::r_howto_topic_display_name "${result_path}"
      display_name="${RVAL}"
      sde::howto::r_howto_display_label "${result_path}"
      label="${RVAL}"

      sde::howto::r_extract_keywords "${result_path}"
      keywords_str="${RVAL}"

      if [ ! -z "${keywords_str}" ]
      then
         if [ ! -z "${label}" ]
         then
            printf "%2d. %-30s [%s] %s\n" "${number}" "${display_name}" "${keywords_str}" "${label}"
         else
            printf "%2d. %-30s [%s]\n" "${number}" "${display_name}" "${keywords_str}"
         fi
      else
         if [ ! -z "${label}" ]
         then
            printf "%2d. %-30s %s\n" "${number}" "${display_name}" "${label}"
         else
            printf "%2d. %s\n" "${number}" "${display_name}"
         fi
      fi
   done <<EOF
$(printf "%s\n" "${topic_matches}" | LC_ALL=C sort)
EOF

   return 0
}


sde::howto::show()
{
   log_entry "sde::howto::show" "$@"

   # If in test directory, run in parent project using mudo
   if sde::is_test_directory "${PWD}"
   then
      log_debug "In test directory, running show in parent via mudo"
      local parent_dir
      r_dirname "${PWD}"
      parent_dir="${RVAL}"
      
      rexekutor mudo -e sh -c "cd '${parent_dir}' && mulle-sde howto show $*"
      return $?
   fi

   local OPTION_KEYWORDS
   local OPTION_ROLE
   local OPTION_TOPIC
   local OPTION_FILE
   local OPTION_BRAIN
   local OPTION_MODE='body'
   local option_name
   local role
   local topic
   local member
   local bundle_path
   local coder_bundle_path
   local shortcut_role
   local shortcut_topic
   local shortcut_map

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::show_usage
         ;;

         --brain)
            shift
            [ $# -eq 0 ] && sde::howto::show_usage "Missing value for --brain"
            OPTION_BRAIN="$1"
         ;;

         --keyword)
            shift
            [ $# -eq 0 ] && sde::howto::show_usage "Missing value for --keyword"
            r_comma_concat "${OPTION_KEYWORDS}" "$1"
            OPTION_KEYWORDS="${RVAL}"
         ;;

         --role)
            shift
            [ $# -eq 0 ] && sde::howto::show_usage "Missing value for --role"
            OPTION_ROLE="$1"
         ;;

         --topic)
            shift
            [ $# -eq 0 ] && sde::howto::show_usage "Missing value for --topic"
            OPTION_TOPIC="$1"
         ;;

         --file|--member)
            option_name="$1"
            shift
            [ $# -eq 0 ] && sde::howto::show_usage "Missing value for ${option_name}"
            OPTION_FILE="$1"
         ;;

         --summary)
            OPTION_MODE='summary'
         ;;

         --meta)
            OPTION_MODE='meta'
         ;;

         --raw)
            OPTION_MODE='raw'
         ;;

         -*)
            sde::howto::show_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   HOWTO_EMIT_MODE="${OPTION_MODE}"

   local identifier="$1"
   local using_selector='NO'

   if [ ! -z "${OPTION_ROLE}${OPTION_TOPIC}${OPTION_FILE}" ]
   then
     using_selector='YES'
   fi

   # If keywords specified, use those instead of identifier
   if [ ! -z "${OPTION_KEYWORDS}" ]
   then
     [ ! -z "${OPTION_ROLE}${OPTION_TOPIC}${OPTION_FILE}" ] && sde::howto::show_usage "--keyword can not be combined with --role, --topic, or --file"
     [ $# -ne 0 ] && sde::howto::show_usage "Unexpected argument $1"
      identifier="${OPTION_KEYWORDS}"
   elif [ "${using_selector}" = 'NO' ]
   then
      [ -z "${identifier}" ] && sde::howto::show_usage "Missing argument (number or filename)"
   fi

   if [ -z "${OPTION_KEYWORDS}" ] && [ "${using_selector}" = 'YES' ]
   then
     topic="${OPTION_TOPIC}"
      role="${OPTION_ROLE}"
      member="${OPTION_FILE:-index}"

      [ $# -ne 0 ] && sde::howto::show_usage "Unexpected argument $1"

      if [ ! -z "${role}" ] && [ -z "${topic}" ]
      then
         # --role without --topic: show all topics for that role
         local entries
         local topics
         local a_topic
         local map

         sde::howto::r_collect_bundle_entries
         entries="${RVAL}"
         sde::howto::r_collect_topics_for_role "${entries}" "${role}"
         topics="${RVAL}"

         [ -z "${topics}" ] && fail "No howto topics found for role '${role}'"

         while IFS= read -r a_topic
         do
            [ -z "${a_topic}" ] && continue
            sde::howto::r_collect_bundle_member_map "${role}" "${a_topic}" "${OPTION_BRAIN}"
            map="${RVAL}"
            [ -z "${map}" ] && continue
            sde::howto::_emit_bundle_map "${map}"
         done <<< "${topics}"
         return 0
      fi

      [ -z "${topic}" ] && sde::howto::show_usage "Missing topic"

      if [ ! -z "${role}" ]
      then
         sde::howto::r_resolve_bundle_member "${role}" "${topic}" "${member}" "${OPTION_BRAIN}"
         case $? in
            0)
               bundle_path="${RVAL}"
               sde::howto::emit_howto_file "${bundle_path}"
               return 0
            ;;

            2)
               sde::howto::emit_resolve_candidates
               return 1
            ;;

            *)
               fail "No howto named '${role}/${topic}' found"
            ;;
         esac
      else
         [ ! -z "${OPTION_FILE}" ] && sde::howto::show_usage "Missing role"

         sde::howto::r_resolve_identifier "${topic}" "${OPTION_BRAIN}"
         case $? in
            0)
               bundle_path="${RVAL}"
               sde::howto::emit_howto_file "${bundle_path}"
               return 0
            ;;

            2)
               sde::howto::emit_resolve_candidates
               return 1
            ;;
         esac

         identifier="${topic}"
      fi
   elif [ -z "${OPTION_KEYWORDS}" ] && [ $# -ge 2 ]
   then
      role="$1"
      topic="$2"
      member="${3:-index}"

      [ $# -gt 3 ] && sde::howto::show_usage "Too many arguments"

      sde::howto::r_resolve_bundle_member "${role}" "${topic}" "${member}" "${OPTION_BRAIN}"
      case $? in
         0)
            bundle_path="${RVAL}"
            sde::howto::emit_howto_file "${bundle_path}"
            return 0
         ;;

         2)
            sde::howto::emit_resolve_candidates
            return 1
         ;;
      esac
   fi

   if [ -z "${OPTION_KEYWORDS}" ] && [ $# -eq 1 ]
   then
     sde::howto::r_resolve_identifier "${identifier}" "${OPTION_BRAIN}"
     case $? in
        0)
           coder_bundle_path="${RVAL}"
           sde::howto::emit_howto_file "${coder_bundle_path}"
           return 0
        ;;

        2)
           sde::howto::emit_resolve_candidates
           return 1
        ;;
     esac
   fi

    # Collect searchable or display howtos silently
    if [ ! -z "${OPTION_KEYWORDS}" ]
    then
       sde::howto::r_collect_search_howtos 'NO'
    else
       sde::howto::r_collect_display_howtos 'NO'
    fi
    local count=$?
    local howtos="${RVAL}"

   # If keywords specified, show all matching files
   if [ ! -z "${OPTION_KEYWORDS}" ]
   then
      sde::howto::show_keyword_matches "${howtos}" "${OPTION_KEYWORDS}"
      return 0
   fi

   # Normal mode: find by number or exact filename
   local found='NO'
   local index=0
   local howto
   local name
   local subdir_part
   local name_part

   # Check if identifier is a number
   case "${identifier}" in
      [0-9]*)
         # It's a number - find by index
         .foreachpath howto in ${howtos}
         .do
            index=$((index + 1))
            if [ ${index} -eq ${identifier} ]
            then
               sde::howto::emit_howto_file "${howto}"
               found='YES'
               .break
            fi
         .done
      ;;

      *)
         # It's a filename - try exact match first, then fuzzy match
         # Check if it's in subdir/name format
         case "${identifier}" in
            */*)
                .foreachpath howto in ${howtos}
                .do
                   sde::howto::r_howto_display_name "${howto}"
                   name="${RVAL}"
                   if [ "${name}" = "${identifier}" ]
                   then
                      sde::howto::emit_howto_file "${howto}"
                      found='YES'
                      .break
                   fi
                .done
             ;;

            *)
                # No slash - try exact match on basename first
                .foreachpath howto in ${howtos}
                .do
                   sde::howto::r_howto_display_name "${howto}"
                   name="${RVAL}"

                  # Try exact match first
                  if [ "${name}" = "${identifier}" ]
                  then
                     sde::howto::emit_howto_file "${howto}"
                     found='YES'
                     .break
                  fi
               .done

               # If no exact match, try fuzzy match (substring)
                if [ "${found}" = 'NO' ]
                then
                   .foreachpath howto in ${howtos}
                   .do
                      sde::howto::r_howto_display_name "${howto}"
                      name="${RVAL}"

                      # Check if identifier is contained in display name
                      if grep -q -i "${identifier}" <<< "${name}"
                      then
                         sde::howto::emit_howto_file "${howto}"
                        found='YES'
                        .break
                     fi
                  .done
               fi
            ;;
         esac
      ;;
   esac

   if [ "${found}" = 'NO' ]
   then
      case "${identifier}" in
         [0-9]*)
            fail "No howto with number ${identifier} found (total: ${count})"
         ;;
         *)
             # Try searching by keyword before giving up
             sde::howto::r_collect_display_howtos 'NO'
             local keyword_howtos="${RVAL}"

             sde::howto::r_count_matching_howtos "${keyword_howtos}" "${identifier}"
             local keyword_count="${RVAL}"

             if [ ${keyword_count} -gt 0 ]
             then
                sde::howto::show_keyword_matches "${keyword_howtos}" "${identifier}" 'coder'
                return 0
            else
               fail "No howto named '${identifier}' found"
            fi
         ;;
      esac
   fi
}


#
# Return the origin of a howto relative to its howto root in RVAL.
# Never absolute, so exported notes stay portable.
#
sde::howto::r_howto_source_path()
{
   local filepath="$1"

   case "${filepath}" in
      *"/notes/"*)
         RVAL="${filepath##*/notes/}"
      ;;
      *"/howto/"*)
         RVAL="${filepath##*/howto/}"
      ;;
      *)
         r_basename "${filepath}"
         RVAL="${RVAL}"
      ;;
   esac
}


#
# Return the creation date of a howto in RVAL: the frontmatter date, else the
# first git commit of the file, else the updated date.
#
sde::howto::r_howto_date()
{
   local filepath="$1"
   local directory
   local filename
   local value

   sde::howto::r_howto_meta "${filepath}" "date"
   value="${RVAL}"

   if [ -z "${value}" ]
   then
      if command -v git >/dev/null 2>&1
      then
         r_dirname "${filepath}"
         directory="${RVAL}"
         r_basename "${filepath}"
         filename="${RVAL}"

         value="$(git -C "${directory}" log --diff-filter=A --format=%ad --date=short -- "${filename}" 2>/dev/null | tail -n 1)"
      fi
   fi

   if [ -z "${value}" ]
   then
      sde::howto::r_howto_meta "${filepath}" "updated"
      value="${RVAL}"
   fi

   RVAL="${value}"
}


sde::howto::r_howto_is_deprecated()
{
   sde::howto::r_howto_meta "$1" "status"
   [ "${RVAL}" = 'deprecated' ]
}


#
# Turn a comma-separated list of related howto IDs into wikilinks.
#
sde::howto::r_related_wikilinks()
{
   local related="$1"
   local saved_IFS
   local token
   local result=""

   if [ ! -z "${related}" ]
   then
      saved_IFS="${IFS}"
      IFS=', '
      for token in ${related}
      do
         [ -z "${token}" ] && continue
         if [ -z "${result}" ]
         then
            result="[[${token}]]"
         else
            result="${result}, [[${token}]]"
         fi
      done
      IFS="${saved_IFS}"
   fi

   RVAL="${result}"
}


sde::howto::_export_key()
{
   local key="$1"
   local value="$2"

   if [ ! -z "${value}" ]
   then
      printf "%s: %s\n" "${key}" "${value}"
   fi
}


#
# Emit the portable frontmatter core. keywords are exported as tags and
# related IDs as wikilinks, the vault-only keys are added here.
#
sde::howto::_export_frontmatter()
{
   local role="$1"
   local topic="$2"
   local member="$3"
   local filepath="$4"

   echo "---"

   sde::howto::r_howto_date "${filepath}"
   sde::howto::_export_key "date" "${RVAL}"

   sde::howto::r_howto_meta "${filepath}" "updated"
   sde::howto::_export_key "updated" "${RVAL}"

   echo "type: howto"

   sde::howto::_export_key "role" "${role}"
   sde::howto::_export_key "topic" "${topic}"
   sde::howto::_export_key "member" "${member}"

   sde::howto::r_howto_title "${filepath}"
   sde::howto::_export_key "title" "${RVAL}"

   sde::howto::r_howto_meta "${filepath}" "summary"
   sde::howto::_export_key "summary" "${RVAL}"

   sde::howto::r_extract_keywords "${filepath}"
   sde::howto::_export_key "tags" "${RVAL}"

   sde::howto::r_howto_meta "${filepath}" "status"
   sde::howto::_export_key "status" "${RVAL}"

   sde::howto::r_howto_meta "${filepath}" "confidence"
   sde::howto::_export_key "confidence" "${RVAL}"

   sde::howto::r_howto_meta "${filepath}" "related"
   sde::howto::r_related_wikilinks "${RVAL}"
   sde::howto::_export_key "related" "${RVAL}"

   sde::howto::r_howto_meta "${filepath}" "sources"
   sde::howto::_export_key "sources" "${RVAL}"

   echo "ai-first: true"
   echo "source: mulle-sde-howto"

   sde::howto::r_howto_source_path "${filepath}"
   sde::howto::_export_key "source-path" "${RVAL}"

   echo "---"
}


sde::howto::_export_preamble()
{
   local filepath="$1"

   sde::howto::r_howto_meta "${filepath}" "summary"

   if [ -z "${RVAL}" ]
   then
      return 0
   fi

   printf "\n## For future agent\n\n%s\n\n" "${RVAL}"
}


sde::howto::_export_body()
{
   local filepath="$1"
   local end=0

   if sde::howto::r_howto_meta_end "${filepath}"
   then
      end="${RVAL}"
   fi

   rexekutor awk -v start="${end}" '
      NR <= start || /^<!--/ { next }
      !h1 && /^#[[:space:]]/ { h1 = 1; next }
      { print }
   ' "${filepath}"
}


sde::howto::_export_sources_lines()
{
   local sources="$1"
   local saved_IFS
   local token

   [ -z "${sources}" ] && return 0

   printf "\n## Sources\n\n"

   saved_IFS="${IFS}"
   IFS=', '
   for token in ${sources}
   do
      [ -z "${token}" ] && continue
      printf -- "- %s\n" "${token}"
   done
   IFS="${saved_IFS}"
}


sde::howto::_export_sources_section()
{
   local filepath="$1"

   sde::howto::r_howto_meta "${filepath}" "sources"
   sde::howto::_export_sources_lines "${RVAL}"
}


sde::howto::_write_obsidian_member()
{
   local role="$1"
   local topic="$2"
   local member="$3"
   local filepath="$4"

   if sde::howto::r_materialize_brain_note "${filepath}"
   then
      filepath="${RVAL}"
   fi

   sde::howto::_export_frontmatter "${role}" "${topic}" "${member}" "${filepath}"
   sde::howto::_export_preamble "${filepath}"
   sde::howto::_export_body "${filepath}"
   sde::howto::_export_sources_section "${filepath}"
}


#
# Return the bundle map in stable order (index, quirks, patterns, then the
# lexical remainder) as newline-separated "member;filepath" records.
#
sde::howto::r_order_bundle_map()
{
   local map="$1"
   local member
   local line
   local remainder=""
   local result=""

   for member in index quirks patterns
   do
      while IFS= read -r line
      do
         [ -z "${line}" ] && continue
         if [ "${line%%;*}" = "${member}" ]
         then
            r_add_line "${result}" "${line}"
            result="${RVAL}"
         fi
      done <<EOF
${map}
EOF
   done

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue
      case "${line%%;*}" in
         index|quirks|patterns)
         ;;
         *)
            r_add_line "${remainder}" "${line}"
            remainder="${RVAL}"
         ;;
      esac
   done <<EOF
${map}
EOF

   if [ ! -z "${remainder}" ]
   then
      remainder="$(printf "%s\n" "${remainder}" | LC_ALL=C sort)"

      while IFS= read -r line
      do
         [ -z "${line}" ] && continue
         r_add_line "${result}" "${line}"
         result="${RVAL}"
      done <<EOF
${remainder}
EOF
   fi

   RVAL="${result}"
}


sde::howto::export()
{
   log_entry "sde::howto::export" "$@"

   local OPTION_FORMAT
   local OPTION_TO
   local OPTION_ROLE
   local OPTION_TOPIC
   local OPTION_INCLUDE_DEPRECATED='NO'

   local entries
   local bundles
   local line
   local key
   local role
   local topic
   local map
   local ordered
   local filtered
   local member
   local filepath
   local outfile
   local count=0

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::export_usage
         ;;

         --format)
            shift
            [ $# -eq 0 ] && sde::howto::export_usage "Missing value for --format"
            OPTION_FORMAT="$1"
         ;;

         --to)
            shift
            [ $# -eq 0 ] && sde::howto::export_usage "Missing value for --to"
            OPTION_TO="$1"
         ;;

         --role)
            shift
            [ $# -eq 0 ] && sde::howto::export_usage "Missing value for --role"
            OPTION_ROLE="$1"
         ;;

         --topic)
            shift
            [ $# -eq 0 ] && sde::howto::export_usage "Missing value for --topic"
            OPTION_TOPIC="$1"
         ;;

         --bundle)
            sde::howto::export_usage "--bundle is no longer supported, one note is written per member"
         ;;

         --include-deprecated)
            OPTION_INCLUDE_DEPRECATED='YES'
         ;;

         -*)
            sde::howto::export_usage "Unknown option \"$1\""
         ;;

         *)
            sde::howto::export_usage "Unexpected argument $1"
         ;;
      esac
      shift
   done

   [ -z "${OPTION_FORMAT}" ] && sde::howto::export_usage "Missing --format"

   case "${OPTION_FORMAT}" in
      'obsidian')
      ;;
      *)
         sde::howto::export_usage "Unsupported format '${OPTION_FORMAT}'"
      ;;
   esac

   [ -z "${OPTION_TO}" ] && sde::howto::export_usage "Missing --to"

   if [ ! -z "${OPTION_TOPIC}" ] && [ -z "${OPTION_ROLE}" ]
   then
      sde::howto::export_usage "--topic requires --role"
   fi

   sde::howto::r_collect_bundle_entries
   entries="${RVAL}"

   bundles=""
   while IFS= read -r line
   do
      [ -z "${line}" ] && continue

      role="${line%%;*}"
      line="${line#*;}"
      topic="${line%%;*}"

      [ ! -z "${OPTION_ROLE}" ] && [ "${role}" != "${OPTION_ROLE}" ] && continue
      [ ! -z "${OPTION_TOPIC}" ] && [ "${topic}" != "${OPTION_TOPIC}" ] && continue

      key="${role};${topic}"
      if ! find_line "${bundles}" "${key}"
      then
         r_add_line "${bundles}" "${key}"
         bundles="${RVAL}"
      fi
   done <<EOF
${entries}
EOF

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue

      role="${line%%;*}"
      topic="${line#*;}"

      sde::howto::r_collect_bundle_member_map "${role}" "${topic}"
      map="${RVAL}"
      [ -z "${map}" ] && continue

      sde::howto::r_order_bundle_map "${map}"
      ordered="${RVAL}"

      if [ "${OPTION_INCLUDE_DEPRECATED}" = 'NO' ]
      then
         filtered=""
         while IFS= read -r member
         do
            [ -z "${member}" ] && continue
            if ! sde::howto::r_howto_is_deprecated "${member#*;}"
            then
               r_add_line "${filtered}" "${member}"
               filtered="${RVAL}"
            fi
         done <<EOF
${ordered}
EOF
         ordered="${filtered}"
      fi

      [ -z "${ordered}" ] && continue

      while IFS= read -r key
      do
         [ -z "${key}" ] && continue

         member="${key%%;*}"
         filepath="${key#*;}"

         outfile="${OPTION_TO}/${role}/${topic}/${member}.md"
         mkdir_if_missing "${outfile%/*}"
         redirect_exekutor "${outfile}" sde::howto::_write_obsidian_member "${role}" "${topic}" "${member}" "${filepath}"
         count=$((count + 1))
      done <<EOF
${ordered}
EOF
   done <<EOF
${bundles}
EOF

   if [ ${count} -eq 0 ]
   then
      log_info "No howtos exported to ${OPTION_TO}"
      return 0
   fi

   log_info "Exported ${count} howto note(s) to ${OPTION_TO}"
}


#
# Subscribed howto brains
#
# Subscriptions are a local TSV with one manifest URL per line. The fetched
# manifest, TOC and the TOC-derived stub notes live in
# .mulle/var/howto/brains/<name>/. The stub notes are ordinary howto files
# with a brain_url frontmatter key. When a stub is shown, the body is fetched
# on demand and cached under <brain>/notes/.
#
sde::howto::r_mulle_howto()
{
   local candidate
   local executable
   local sde

   executable="${MULLE_HOWTO:-}"
   if [ -z "${executable}" ]
   then
      executable="$(command -v mulle-howto 2>/dev/null)" || true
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
            candidate="${sde%/*}/../mulle-howto/mulle-howto"
            [ -x "${candidate}" ] && executable="${candidate}"
         ;;
      esac
   fi

   [ -z "${executable}" ] && return 1

   RVAL="${executable}"
}


sde::howto::r_brain_cache_root()
{
   local executable

   if [ ! -z "${SDE_HOWTO_BRAIN_ROOT}" ]
   then
      RVAL="${SDE_HOWTO_BRAIN_ROOT}"
      return 0
   fi

   if [ ! -z "${MULLE_BRAIN_HOME}" ]
   then
      SDE_HOWTO_BRAIN_ROOT="${MULLE_BRAIN_HOME}"
      RVAL="${MULLE_BRAIN_HOME}"
      return 0
   fi

   if sde::howto::r_mulle_howto
   then
      executable="${RVAL}"
      RVAL="$("${executable}" store-root 2>/dev/null)" || true
      if [ ! -z "${RVAL}" ]
      then
         SDE_HOWTO_BRAIN_ROOT="${RVAL}"
         return 0
      fi
   fi

   SDE_HOWTO_BRAIN_ROOT="${HOME}/.mulle/etc/howto/brains"
   RVAL="${SDE_HOWTO_BRAIN_ROOT}"
}

sde::howto::r_brain_cache_dir()
{
   local name="$1"
   local root

   sde::howto::r_brain_cache_root
   root="${RVAL}"
   RVAL="${root}/${name}"
}


#
# Return the brain name for a store howto root in RVAL. Explicit publisher
# roots have no brain and return an empty RVAL.
#
sde::howto::r_brain_for_howto_root()
{
   local root="$1"
   local brain_root
   local rest

   RVAL=""

   sde::howto::r_brain_cache_root
   brain_root="${RVAL}"

   case "${root}" in
      "${brain_root}/"*/howto)
         rest="${root#${brain_root}/}"
         RVAL="${rest%%/*}"
      ;;
   esac
}


#
# Return the brain name for a store howto file in RVAL. Returns 1 when the
# file is not a store stub.
#
sde::howto::r_brain_for_howto_path()
{
   local filepath="$1"
   local brain_root
   local rest

   RVAL=""

   sde::howto::r_brain_cache_root
   brain_root="${RVAL}"

   case "${filepath}" in
      "${brain_root}/"*/howto/*)
         rest="${filepath#${brain_root}/}"
         RVAL="${rest%%/*}"
         return 0
      ;;
   esac

   return 1
}


#
# Build a qualified note ID from its parts. brain and member may be empty.
#
sde::howto::r_qualified_howto_id()
{
   local brain="$1"
   local role="$2"
   local topic="$3"
   local member="${4:-index}"
   local id

   id="${role}/${topic}"
   if [ ! -z "${member}" -a "${member}" != 'index' ]
   then
      id="${id}/${member}"
   fi

   if [ ! -z "${brain}" ]
   then
      id="${brain}/${id}"
   fi

   RVAL="${id}"
}


#
# Return the identity of a store howto in RVAL, qualified with its brain when
# it is a store stub.
#
sde::howto::r_howto_id()
{
   local filepath="$1"
   local brain
   local relpath
   local role
   local rest
   local topic
   local member

   sde::howto::r_brain_for_howto_path "${filepath}"
   brain="${RVAL}"

   relpath="${filepath##*howto/}"
   case "${relpath}" in
      */*/*.md)
         role="${relpath%%/*}"
         rest="${relpath#*/}"
         topic="${rest%%/*}"
         member="${rest#${topic}/}"
         member="${member%.md}"
      ;;
      */*.md)
         role="${relpath%%/*}"
         rest="${relpath#*/}"
         topic="${rest%.md}"
         member="index"
      ;;
      *)
         r_extensionless_basename "${filepath}"
         RVAL="${RVAL}"
         return 0
      ;;
   esac

   sde::howto::r_qualified_howto_id "${brain}" "${role}" "${topic}" "${member}"
}


sde::howto::r_subscription_file()
{
   local file="${BRAIN_FIND_SUBSCRIPTIONS:-}"

   if [ -z "${file}" ]
   then
      sde::howto::r_brain_cache_root
      file="${RVAL}/SUBSCRIPTIONS.tsv"
   fi

   RVAL="${file}"
}

sde::howto::r_subscription_urls()
{
   local file
   local url
   local urls=""

   sde::howto::r_subscription_file
   file="${RVAL}"

   if [ ! -f "${file}" ]
   then
      RVAL=""
      return 1
   fi

   while IFS= read -r url
   do
      case "${url}" in
         ''|'#'*)
            continue
         ;;
      esac
      r_add_line "${urls}" "${url}"
      urls="${RVAL}"
   done < "${file}"

   RVAL="${urls}"
}

sde::howto::r_subscription_has_url()
{
   local wanted="$1"
   local url
   local urls

   sde::howto::r_subscription_urls || return 1
   urls="${RVAL}"

   while IFS= read -r url
   do
      [ "${url}" = "${wanted}" ] && return 0
   done <<EOF
${urls}
EOF

   return 1
}

sde::howto::_add_subscription_url()
{
   local file
   local url

   url="$1"

   sde::howto::r_subscription_has_url "${url}" && return 0

   sde::howto::r_subscription_file
   file="${RVAL}"

   mkdir_if_missing "${file%/*}" || return 1
   printf '%s\n' "${url}" >> "${file}"
}

sde::howto::_remove_subscription_url()
{
   local file
   local tmp
   local url

   url="$1"

   sde::howto::r_subscription_file
   file="${RVAL}"
   [ -f "${file}" ] || return 1

   tmp="${file}.tmp"
   awk -v url="${url}" '$0 != url' "${file}" > "${tmp}" || return 1
   exekutor mv -f "${tmp}" "${file}"
}

sde::howto::_write_brain_cache_meta()
{
   local brain="$1"
   local url="$2"
   local cache

   sde::howto::r_brain_cache_dir "${brain}"
   cache="${RVAL}"

   mkdir_if_missing "${cache}" >/dev/null 2>&1
   printf '%s\n' "${url}" > "${cache}/url"
   printf '%s\n' "${brain}" > "${cache}/brain"
}

sde::howto::r_brain_cache_dir_for_url()
{
   local dir
   local root
   local url
   local wanted="$1"

   sde::howto::r_brain_cache_root
   root="${RVAL}"

   [ -d "${root}" ] || return 1

   shell_enable_nullglob
   for dir in "${root}"/*
   do
      [ -f "${dir}/url" ] || continue
      IFS= read -r url < "${dir}/url" || continue
      if [ "${url}" = "${wanted}" ]
      then
         shell_disable_nullglob
         RVAL="${dir}"
         return 0
      fi
   done
   shell_disable_nullglob

   return 1
}

sde::howto::r_subscription_url_flags()
{
   local allow_http='NO'
   local allow_local='NO'
   local url="$1"
   local us

   us="$(printf '\037')"

   case "${url}" in
      http://*)
         allow_http='YES'
      ;;
      file://*|/*|./*|../*)
         allow_local='YES'
      ;;
      *://*)
      ;;
      *)
         allow_local='YES'
      ;;
   esac

   RVAL="${allow_local}${us}${allow_http}"
}

sde::howto::r_subscription_brain_url()
{
   local brain
   local cache
   local url
   local urls
   local wanted="$1"

   sde::howto::r_subscription_urls || return 1
   urls="${RVAL}"

   while IFS= read -r url
   do
      [ -z "${url}" ] && continue

      if sde::howto::r_brain_cache_dir_for_url "${url}"
      then
         cache="${RVAL}"
         if [ -f "${cache}/brain" ]
         then
            IFS= read -r brain < "${cache}/brain"
         else
            r_basename "${cache}"
            brain="${RVAL}"
         fi

         if [ "${brain}" = "${wanted}" ]
         then
            RVAL="${url}"
            return 0
         fi
      fi

      sde::howto::r_brain_name_from_url "${url}"
      if [ "${RVAL}" = "${wanted}" ]
      then
         RVAL="${url}"
         return 0
      fi
   done <<EOF
${urls}
EOF

   return 1
}

sde::howto::r_subscription_entries()
{
   local brain
   local cache
   local entries=""
   local summary
   local tags
   local updated
   local url
   local urls
   local us

   us="$(printf '\037')"

   sde::howto::r_subscription_urls || \
   {
      RVAL=""
      return 1
   }
   urls="${RVAL}"

   while IFS= read -r url
   do
      [ -z "${url}" ] && continue

      brain=""
      summary=""
      tags=""
      updated=""

      if sde::howto::r_brain_cache_dir_for_url "${url}"
      then
         cache="${RVAL}"
         if [ -f "${cache}/brain" ]
         then
            IFS= read -r brain < "${cache}/brain"
         fi
         if [ -f "${cache}/BRAIN.md" ]
         then
            sde::howto::r_howto_meta "${cache}/BRAIN.md" "summary"
            summary="${RVAL}"
            sde::howto::r_howto_meta "${cache}/BRAIN.md" "tags"
            tags="${RVAL}"
            sde::howto::r_howto_meta "${cache}/BRAIN.md" "updated"
            updated="${RVAL}"
         fi
      fi

      if [ -z "${brain}" ]
      then
         sde::howto::r_brain_name_from_url "${url}"
         brain="${RVAL}"
      fi

      r_add_line "${entries}" "${brain}${us}${summary}${us}${url}${us}${tags}${us}${updated}"
      entries="${RVAL}"
   done <<EOF
${urls}
EOF

   RVAL="$(printf "%s\n" "${entries}" | LC_ALL=C sort)"
}

#
# Emit unit-separator records id<US>relpath for one TOC entry.
#   bundle id role/topic          -> role/topic/index.md
#   member id role/topic/member   -> role/topic/member.md
# The optional Members column adds role/topic/<member>.md records.
#
sde::howto::r_brain_note_paths()
{
   local id="$1"
   local members="$2"
   local role
   local topic
   local member
   local relpath
   local us

   us="$(printf '\037')"

   case "${id}" in
      */*/*)
         relpath="${id}.md"
         sde::howto::r_bundle_parts_from_path "${relpath}" || return 1
         printf "%s%s%s\n" "${id}" "${us}" "${relpath}"
         return 0
      ;;
      */*)
         relpath="${id}/index.md"
         sde::howto::r_bundle_parts_from_path "${relpath}" || return 1
         printf "%s%s%s\n" "${id}" "${us}" "${relpath}"
         role="${id%%/*}"
         topic="${id#*/}"
      ;;
      *)
         return 1
      ;;
   esac

   printf "%s\n" "${members}" | tr ',' '\n' | while IFS= read -r member
   do
      member="${member#"${member%%[![:space:]]*}"}"
      member="${member%"${member##*[![:space:]]}"}"
      [ -z "${member}" ] && continue
      [ "${member}" = 'index' ] && continue
      case "${member}" in
         */*|.|..|*..*)
            continue
         ;;
      esac
      printf "%s%s%s/%s.md\n" "${role}/${topic}/${member}" "${us}" "${role}/${topic}" "${member}"
   done
}

#
# Parse the first Markdown table in a TOC file. Emits unit-separator
# delimited records:
#   R<US>id<US>title<US>description<US>members<US>updated<US>tags<US>END
#
sde::howto::r_parse_toc()
{
   local file="$1"

   awk -F'|' '
      function trim(s) { gsub(/^[ \t\r]+/, "", s); gsub(/[ \t\r]+$/, "", s); return s }
      function clean(s) { gsub(/[\t\037]/, " ", s); return s }
      BEGIN { header = 0; id = 0; title = 0; desc = 0; members = 0; updated = 0; tags = 0 }
      {
         line = $0
         if (line !~ /^[ \t]*\|/)
         {
            if (line ~ /^[ \t]*$/) next
            if (header) exit
            next
         }
         n = split(line, a, "|")
         if (!header)
         {
            for (i = 2; i < n; i++)
            {
               k = tolower(trim(a[i]))
               if (k == "id") id = i
               else if (k == "title") title = i
               else if (k == "what it covers" || k == "description" || k == "summary") desc = i
               else if (k == "members" || k == "files") members = i
               else if (k == "updated") updated = i
               else if (k == "tags" || k == "keywords") tags = i
            }
            header = (id ? 1 : -1)
            next
         }
         issep = 1
         for (i = 2; i < n; i++)
         {
            if (trim(a[i]) !~ /^:?-+:?$/) { issep = 0; break }
         }
         if (issep) next
         v_id = id ? trim(a[id]) : ""
         if (v_id == "") next
         v_title = title ? trim(a[title]) : ""
         v_desc = desc ? trim(a[desc]) : ""
         v_members = members ? trim(a[members]) : ""
         v_updated = updated ? trim(a[updated]) : ""
         v_tags = tags ? trim(a[tags]) : ""
         printf "R\037%s\037%s\037%s\037%s\037%s\037%s\037END\n", \
            clean(v_id), clean(v_title), clean(v_desc), clean(v_members), clean(v_updated), clean(v_tags)
      }
   ' "${file}"
}

#
# Map a TOC path like role/topic/member.md or role/topic.md to
#   role;topic;member
# Returns 1 if the path is not a usable howto path.
#
sde::howto::r_bundle_parts_from_path()
{
   local relpath="$1"
   local rest
   local role
   local topic
   local member

   relpath="${relpath#/}"

   case "${relpath}" in
      *.md)
         relpath="${relpath%.md}"
      ;;
      *)
         return 1
      ;;
   esac

   case "${relpath}" in
      */*/*)
         role="${relpath%%/*}"
         rest="${relpath#*/}"
         topic="${rest%%/*}"
         member="${rest#*/}"
      ;;
      */*)
         role="${relpath%%/*}"
         topic="${relpath#*/}"
         member="index"
      ;;
      *)
         return 1
      ;;
   esac

   case "${role}" in
      ''|.|..|*..*|*/*)
         return 1
      ;;
   esac
   case "${topic}" in
      ''|.|..|*..*|*/*)
         return 1
      ;;
   esac
   case "${member}" in
      ''|.|..|*..*)
         return 1
      ;;
   esac

   RVAL="${role};${topic};${member}"
}

sde::howto::r_is_url()
{
   case "$1" in
      *://*)
         return 0
      ;;
   esac
   return 1
}

sde::howto::r_dirname_url()
{
   local url="$1"

   case "${url}" in
      */)
         RVAL="${url}"
      ;;
      */*)
         RVAL="${url%/*}/"
      ;;
      *)
         RVAL=""
      ;;
   esac
}

#
# Resolve a relative reference against a base URL or a local path.
#
sde::howto::r_resolve_url()
{
   local base="$1"
   local rel="$2"

   case "${rel}" in
      *://*|/*)
         RVAL="${rel}"
         return 0
      ;;
   esac

   if [ -z "${base}" ]
   then
      RVAL="${rel}"
      return 0
   fi

   case "${base}" in
      */)
         RVAL="${base}${rel}"
         return 0
      ;;
      *://*)
         RVAL="${base%/*}/${rel}"
         return 0
      ;;
   esac

   if [ -d "${base}" ]
   then
      RVAL="${base%/}/${rel}"
   else
      RVAL="${base%/*}/${rel}"
   fi
}

sde::howto::r_brain_name_from_url()
{
   local url="$1"
   local base

   url="${url%%[?#]*}"
   url="${url%/}"
   base="${url##*/}"

   case "${base}" in
      BRAIN.md|brain.md|index.md|index.json)
         url="${url%/*}"
         base="${url##*/}"
      ;;
   esac

   base="${base%.md}"
   base="${base%.json}"
   [ -z "${base}" ] && base="brain"

   RVAL="${base}"
}

#
# Fetch url into dest. HTTPS is always allowed, plain HTTP and local paths
# only with the corresponding allow flag.
#
sde::howto::r_fetch_url()
{
   local url="$1"
   local dest="$2"
   local allow_local="${3:-NO}"
   local allow_http="${4:-NO}"
   local src
   local proto

   case "${url}" in
      https://*)
         proto='=https'
      ;;
      http://*)
         [ "${allow_http}" = 'YES' ] || return 1
         proto='=http,https'
      ;;
      file://*)
         [ "${allow_local}" = 'YES' ] || return 1
         src="${url#file://}"
         case "${src}" in
            /*)
            ;;
            localhost/*)
               src="/${src#localhost/}"
            ;;
            *)
               return 1
            ;;
         esac
         [ -f "${src}" ] || return 1
         exekutor cp -f "${src}" "${dest}" || return 1
         [ -f "${dest}" ] || return 1
         return 0
      ;;
      *://*)
         return 1
      ;;
      *)
         [ "${allow_local}" = 'YES' ] || return 1
         [ -f "${url}" ] || return 1
         exekutor cp -f "${url}" "${dest}" || return 1
         [ -f "${dest}" ] || return 1
         return 0
      ;;
   esac

   if ! command -v curl >/dev/null 2>&1
   then
      log_error "curl is required to fetch '${url}'"
      return 1
   fi

   exekutor curl -fsSL \
      --max-time 20 \
      --max-filesize 1048576 \
      --proto "${proto}" \
      --proto-redir "${proto}" \
      -o "${dest}" \
      "${url}" || return 1

   [ -f "${dest}" ] || return 1
}

sde::howto::_write_brain_stub()
{
   local stubfile="$1"
   local brain="$2"
   local id="$3"
   local title="$4"
   local description="$5"
   local relpath="$6"
   local url="$7"
   local updated="$8"
   local tags="$9"
   local allow_local="${10}"
   local allow_http="${11}"
   local brain_updated="${12}"
   local parts
   local role
   local topic
   local member
   local summary

   sde::howto::r_bundle_parts_from_path "${relpath}" || return 1
   parts="${RVAL}"
   role="${parts%%;*}"
   parts="${parts#*;}"
   topic="${parts%%;*}"
   member="${parts#*;}"

   summary="${description}"
   [ -z "${summary}" ] && summary="${title}"
   [ -z "${summary}" ] && summary="Subscribed howto from brain ${brain}."

   [ -z "${title}" ] && title="${id}"

   mkdir_if_missing "${stubfile%/*}" || return 1

   {
      printf '%s\n' '---'
      printf 'role: %s\n' "${role}"
      printf 'topic: %s\n' "${topic}"
      printf 'member: %s\n' "${member}"
      printf 'summary: %s\n' "${summary}"
      if [ ! -z "${tags}" ]
      then
         printf 'keywords: %s\n' "${tags}"
      fi
      if [ ! -z "${updated}" ]
      then
         printf 'updated: %s\n' "${updated}"
      fi
      if [ ! -z "${brain_updated}" ]
      then
         printf 'date: %s\n' "${brain_updated}"
      fi
      printf 'status: reviewed\n'
      printf 'brain: %s\n' "${brain}"
      printf 'brain_id: %s\n' "${id}"
      printf 'brain_path: %s\n' "${relpath}"
      printf 'brain_url: %s\n' "${url}"
      printf 'brain_allow_local: %s\n' "${allow_local}"
      printf 'brain_allow_http: %s\n' "${allow_http}"
      printf 'source: brain:%s\n' "${brain}"
      printf '%s\n' '---'
      printf '# %s\n\n' "${title}"
      printf 'Remote howto note from brain "%s".\n\n' "${brain}"
      printf 'Source: %s\n' "${url}"
   } > "${stubfile}" || return 1
}

sde::howto::_write_subscription_config()
{
   local brain="$1"
   local manifest_url="$2"

   sde::howto::_write_brain_cache_meta "${brain}" "${manifest_url}" || return 1
   sde::howto::_add_subscription_url "${manifest_url}"
}

#
# If filepath is a subscribed brain stub, fetch its note body on demand.
# Returns the cached note path in RVAL. Returns 1 for ordinary howto files.
#
sde::howto::r_materialize_brain_note()
{
   local stub="$1"
   local url
   local relpath
   local brain
   local allow_local
   local allow_http
   local cache_dir
   local dest

   sde::howto::r_howto_meta "${stub}" "brain_url"
   url="${RVAL}"
   [ -z "${url}" ] && return 1

   sde::howto::r_howto_meta "${stub}" "brain_path"
   relpath="${RVAL}"
   sde::howto::r_howto_meta "${stub}" "brain"
   brain="${RVAL}"

   [ -z "${relpath}" ] && return 1
   [ -z "${brain}" ] && return 1

   case "${brain}" in
      .|..|*..*|*[!A-Za-z0-9._-]*)
         log_warning "Refusing unsafe brain name '${brain}'"
         return 1
      ;;
   esac

   case "${relpath}" in
      /*|..|../*|*/../*|*/..)
         log_warning "Refusing unsafe brain path '${relpath}'"
         return 1
      ;;
   esac

   sde::howto::r_howto_meta "${stub}" "brain_allow_local"
   allow_local="${RVAL:-NO}"
   sde::howto::r_howto_meta "${stub}" "brain_allow_http"
   allow_http="${RVAL:-NO}"

   sde::howto::r_brain_cache_dir "${brain}"
   cache_dir="${RVAL}"
   dest="${cache_dir}/notes/${relpath}"

   mkdir_if_missing "${dest%/*}" >/dev/null 2>&1

   if sde::howto::r_fetch_url "${url}" "${dest}" "${allow_local}" "${allow_http}"
   then
      RVAL="${dest}"
      return 0
   fi

   if [ -f "${dest}" ]
   then
      log_warning "Could not refresh '${url}', using cached note"
      RVAL="${dest}"
      return 0
   fi

   log_warning "Could not fetch '${url}'"
   return 1
}

sde::howto::subscribe()
{
   log_entry "sde::howto::subscribe" "$@"

   local OPTION_NAME=""
   local OPTION_FORCE='NO'
   local OPTION_ALLOW_HTTP='NO'
   local OPTION_ALLOW_LOCAL='NO'
   local manifest_url
   local brain
   local summary
   local updated
   local toc_rel
   local toc_url
   local base_url
   local manifest_dir
   local tocfile
   local manifestfile
   local parent
   local tmp
   local cache
   local name
   local id
   local note_id
   local title
   local description
   local members
   local row_updated
   local tags
   local notes_list
   local relpath
   local role
   local topic
   local member
   local parts
   local stubfile
   local url
   local count
   local seen_stubs
   local us

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::subscribe_usage
         ;;

         --name)
            shift
            [ $# -eq 0 ] && sde::howto::subscribe_usage "Missing value for --name"
            OPTION_NAME="$1"
         ;;

         --force)
            OPTION_FORCE='YES'
         ;;

         --allow-http)
            OPTION_ALLOW_HTTP='YES'
         ;;

         --allow-local)
            OPTION_ALLOW_LOCAL='YES'
         ;;

         -*)
            sde::howto::subscribe_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   [ $# -eq 0 ] && sde::howto::subscribe_usage "Missing manifest URL"
   [ $# -gt 1 ] && sde::howto::subscribe_usage "Unexpected argument \"$2\""

   manifest_url="$1"

   case "${manifest_url}" in
      https://*)
      ;;
      http://*)
         [ "${OPTION_ALLOW_HTTP}" = 'YES' ] || \
            sde::howto::subscribe_usage "Refusing plain http URL, use --allow-http"
      ;;
      file://*|/*|./*|../*)
         [ "${OPTION_ALLOW_LOCAL}" = 'YES' ] || \
            sde::howto::subscribe_usage "Refusing local manifest, use --allow-local"
      ;;
      *://*)
         sde::howto::subscribe_usage "Unsupported URL scheme in \"${manifest_url}\""
      ;;
      *)
         [ "${OPTION_ALLOW_LOCAL}" = 'YES' ] || \
            sde::howto::subscribe_usage "Refusing local manifest, use --allow-local"
      ;;
   esac

   sde::howto::r_brain_cache_root
   parent="${RVAL}"
   mkdir_if_missing "${parent}" || fail "Could not create '${parent}'"

   tmp="$(mktemp -d "${parent}/.subscribe.XXXXXX")" || fail "Could not create temporary directory"
   manifestfile="${tmp}/BRAIN.md"

   if ! sde::howto::r_fetch_url "${manifest_url}" "${manifestfile}" "${OPTION_ALLOW_LOCAL}" "${OPTION_ALLOW_HTTP}"
   then
      exekutor rm -rf "${tmp}"
      fail "Could not fetch manifest '${manifest_url}'"
   fi

   if [ ! -s "${manifestfile}" ]
   then
      exekutor rm -rf "${tmp}"
      fail "Fetched manifest is empty: '${manifest_url}'"
   fi

   if ! sde::howto::r_howto_meta "${manifestfile}" "x-brain-manifest"
   then
      exekutor rm -rf "${tmp}"
      fail "Not a brain manifest (missing frontmatter): '${manifest_url}'"
   fi

   if [ "${RVAL}" != '1' ]
   then
      exekutor rm -rf "${tmp}"
      fail "Unsupported brain manifest version '${RVAL}' (expected 1)"
   fi

   brain="${OPTION_NAME}"
   if [ -z "${brain}" ]
   then
      sde::howto::r_howto_meta "${manifestfile}" "brain"
      brain="${RVAL}"
   fi
   if [ -z "${brain}" ]
   then
      sde::howto::r_brain_name_from_url "${manifest_url}"
      brain="${RVAL}"
   fi

   case "${brain}" in
      ''|*[!A-Za-z0-9._-]*)
         exekutor rm -rf "${tmp}"
         fail "Invalid brain name '${brain}' (use letters, digits, dot, dash or underscore)"
      ;;
   esac

   sde::howto::r_howto_meta "${manifestfile}" "summary"
   summary="${RVAL}"
   sde::howto::r_howto_meta "${manifestfile}" "updated"
   updated="${RVAL}"
   [ -z "${updated}" ] && updated="$(date -u +%Y-%m-%d)"

   sde::howto::r_howto_meta "${manifestfile}" "toc"
   toc_rel="${RVAL}"

   if [ -z "${toc_rel}" ]
   then
      toc_url="${manifest_url}"
      tocfile="${manifestfile}"
   else
      sde::howto::r_resolve_url "${manifest_url}" "${toc_rel}"
      toc_url="${RVAL}"
      tocfile="${tmp}/TOC.md"

      if ! sde::howto::r_fetch_url "${toc_url}" "${tocfile}" "${OPTION_ALLOW_LOCAL}" "${OPTION_ALLOW_HTTP}"
      then
         exekutor rm -rf "${tmp}"
         fail "Could not fetch TOC '${toc_url}'"
      fi
   fi

   sde::howto::r_howto_meta "${manifestfile}" "base_url"
   base_url="${RVAL}"

   if [ -z "${base_url}" ]
   then
      sde::howto::r_dirname_url "${manifest_url}"
      base_url="${RVAL}"
   else
      case "${base_url}" in
         *://*|/*)
         ;;
         *)
            sde::howto::r_dirname_url "${manifest_url}"
            manifest_dir="${RVAL}"
            sde::howto::r_resolve_url "${manifest_dir}" "${base_url}"
            base_url="${RVAL}"
         ;;
      esac
   fi

   if [ -z "${base_url}" ]
   then
      exekutor rm -rf "${tmp}"
      fail "Manifest has no usable base_url: '${manifest_url}'"
   fi

   case "${base_url}" in
      */)
      ;;
      *)
         base_url="${base_url}/"
      ;;
   esac

   if ! sde::howto::r_parse_toc "${tocfile}" > "${tmp}/toc.tsv"
   then
      exekutor rm -rf "${tmp}"
      fail "Could not parse TOC '${toc_url}'"
   fi

   if [ ! -s "${tmp}/toc.tsv" ]
   then
      exekutor rm -rf "${tmp}"
      fail "TOC '${toc_url}' has no usable entries"
   fi

   us="$(printf '\037')"
   count=0
   seen_stubs=""

   while IFS="${us}" read -r _marker id title description members row_updated tags _end
   do
      [ -z "${id}" ] && continue
      [ -z "${row_updated}" ] && row_updated="${updated}"

      notes_list="$(sde::howto::r_brain_note_paths "${id}" "${members}")"
      if [ -z "${notes_list}" ]
      then
         log_warning "Skipping TOC id '${id}' (expected role/topic[/member])"
         continue
      fi

      while IFS="${us}" read -r note_id relpath
      do
         [ -z "${relpath}" ] && continue

         if ! sde::howto::r_bundle_parts_from_path "${relpath}"
         then
            log_warning "Skipping TOC path '${relpath}' (expected role/topic[/member].md)"
            continue
         fi

         parts="${RVAL}"
         role="${parts%%;*}"
         parts="${parts#*;}"
         topic="${parts%%;*}"
         member="${parts#*;}"

         stubfile="${tmp}/howto/${role}/${topic}/${member}.md"

         if find_line "${seen_stubs}" "${stubfile}"
         then
            continue
         fi
         r_add_line "${seen_stubs}" "${stubfile}"
         seen_stubs="${RVAL}"

         sde::howto::r_resolve_url "${base_url}" "${relpath}"
         url="${RVAL}"

         if ! sde::howto::_write_brain_stub "${stubfile}" \
                                                "${brain}" \
                                                "${note_id}" \
                                                "${title}" \
                                                "${description}" \
                                                "${relpath}" \
                                                "${url}" \
                                                "${row_updated}" \
                                                "${tags}" \
                                                "${OPTION_ALLOW_LOCAL}" \
                                                "${OPTION_ALLOW_HTTP}" \
                                                "${updated}"
         then
            exekutor rm -rf "${tmp}"
            fail "Could not write stub '${stubfile}'"
         fi

         count=$((count + 1))
      done <<EOF
${notes_list}
EOF
   done < "${tmp}/toc.tsv"

   if [ ${count} -eq 0 ]
   then
      exekutor rm -rf "${tmp}"
      fail "TOC '${toc_url}' produced no howto stubs"
   fi

   sde::howto::r_brain_cache_dir "${brain}"
   cache="${RVAL}"

   if [ -d "${cache}" ] && [ "${OPTION_FORCE}" != 'YES' ]
   then
      exekutor rm -rf "${tmp}"
      fail "Brain '${brain}' is already subscribed (use --force to replace)"
   fi

   exekutor rm -rf "${cache}"
   exekutor mv "${tmp}" "${cache}" || fail "Could not install brain cache at '${cache}'"

   if ! sde::howto::_write_subscription_config "${brain}" \
                                                "${manifest_url}"
   then
      exekutor rm -rf "${cache}"
      fail "Could not write subscription for '${brain}'"
   fi

   log_info "Subscribed '${brain}' (${count} note(s)) from ${manifest_url}"
}

sde::howto::unsubscribe()
{
   log_entry "sde::howto::unsubscribe" "$@"

   local cache
   local name
   local url

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::unsubscribe_usage
         ;;

         -*)
            sde::howto::unsubscribe_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   [ $# -eq 0 ] && sde::howto::unsubscribe_usage "Missing brain name"
   [ $# -gt 1 ] && sde::howto::unsubscribe_usage "Unexpected argument \"$2\""

   name="$1"

   case "${name}" in
      ''|*[!A-Za-z0-9._-]*)
         sde::howto::unsubscribe_usage "Invalid brain name '${name}'"
      ;;
   esac

   cache=""
   url=""
   if sde::howto::r_subscription_brain_url "${name}"
   then
      url="${RVAL}"
      if sde::howto::r_brain_cache_dir_for_url "${url}"
      then
         cache="${RVAL}"
      fi
      sde::howto::_remove_subscription_url "${url}" || \
         fail "Could not remove subscription '${name}'"
   fi

   if [ -z "${cache}" ]
   then
      sde::howto::r_brain_cache_dir "${name}"
      cache="${RVAL}"
   fi

   if [ ! -d "${cache}" ] && [ -z "${url}" ]
   then
      fail "No subscription named '${name}'"
   fi

   [ -d "${cache}" ] && exekutor rm -rf "${cache}"

   log_info "Unsubscribed '${name}'"
}

sde::howto::subscriptions()
{
   log_entry "sde::howto::subscriptions" "$@"

   local brain
   local entries
   local manifest
   local summary
   local tags
   local updated
   local us

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::subscriptions_usage
         ;;

         -*)
            sde::howto::subscriptions_usage "Unknown option \"$1\""
         ;;

         *)
            sde::howto::subscriptions_usage "Unexpected argument \"$1\""
         ;;
      esac
   done

   us="$(printf '\037')"

   sde::howto::r_subscription_entries
   entries="${RVAL}"

   if [ -z "${entries}" ]
   then
      log_info "No subscriptions"
      return 0
   fi

   printf "%-24s %-12s %s\n" "NAME" "UPDATED" "SUMMARY"

   while IFS="${us}" read -r brain summary manifest tags updated _end
   do
      [ -z "${brain}" ] && continue

      printf "%-24s %-12s %s\n" "${brain}" "${updated:--}" "${summary}"
      if [ ! -z "${manifest}" ]
      then
         printf "%24s %-12s %s\n" "" "" "${manifest}"
      fi
   done <<EOF
${entries}
EOF
}

sde::howto::refresh()
{
   log_entry "sde::howto::refresh" "$@"

   local OPTION_NAME=""
   local allow_http
   local allow_local
   local flags
   local manifest
   local url
   local urls
   local us

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::refresh_usage
         ;;

         -*)
            sde::howto::refresh_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   [ $# -gt 1 ] && sde::howto::refresh_usage "Unexpected argument \"$2\""
   OPTION_NAME="${1:-}"

   us="$(printf '\037')"

   manifest=""
   if [ ! -z "${OPTION_NAME}" ]
   then
      sde::howto::r_subscription_brain_url "${OPTION_NAME}"
      manifest="${RVAL}"
      [ -z "${manifest}" ] && fail "No subscription named '${OPTION_NAME}'"
      urls="${manifest}"
   else
      sde::howto::r_subscription_urls
      urls="${RVAL}"

      if [ -z "${urls}" ]
      then
         log_info "No subscriptions"
         return 0
      fi
   fi

   while IFS= read -r url
   do
      [ -z "${url}" ] && continue

      set -- --force

      sde::howto::r_subscription_url_flags "${url}"
      flags="${RVAL}"
      allow_local="${flags%%${us}*}"
      allow_http="${flags#*${us}}"

      [ "${allow_local}" = 'YES' ] && set -- "$@" --allow-local
      [ "${allow_http}" = 'YES' ] && set -- "$@" --allow-http
      set -- "$@" "${url}"

      sde::howto::subscribe "$@" || return 1
   done <<EOF
${urls}
EOF
}


sde::howto::r_table_cell()
{
   local value="$1"

   RVAL="$(printf '%s' "${value}" | tr '\n\r\t' '   ' | sed 's/|/\\|/g')"
}

sde::howto::brain()
{
   log_entry "sde::howto::brain" "$@"

   local OPTION_OUTPUT=".mulle/var/howto"
   local OPTION_SOURCE=""
   local OPTION_NAME=""
   local OPTION_SUMMARY=""
   local OPTION_OUT_OF_SCOPE=""
   local OPTION_BASE_URL=""
   local OPTION_INCLUDE_DEPRECATED='NO'
   local OPTION_TOC_ONLY='NO'
   local entries
   local line
   local role
   local topic
   local member
   local filepath
   local key
   local bundles=""
   local bundle
   local bundle_role
   local bundle_topic
   local map
   local ordered
   local indexfile
   local entry
   local entry_member
   local entry_filepath
   local title
   local summary
   local keywords
   local updated
   local members
   local rows=""
   local brain_keywords=""
   local tags=""
   local max_updated=""
   local count=0
   local name
   local base_url
   local roots
   local root
   local first_root
   local today
   local outdir
   local brain_file
   local toc_file
   local us
   local cell_title
   local cell_summary
   local cell_members
   local cell_tags
   local row_id
   local row_title
   local row_summary
   local row_members
   local row_updated
   local row_tags

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::brain_usage
         ;;

         --source)
            shift
            [ $# -eq 0 ] && sde::howto::brain_usage "Missing value for --source"
            OPTION_SOURCE="$1"
         ;;

         --output)
            shift
            [ $# -eq 0 ] && sde::howto::brain_usage "Missing value for --output"
            OPTION_OUTPUT="$1"
         ;;

         --name)
            shift
            [ $# -eq 0 ] && sde::howto::brain_usage "Missing value for --name"
            OPTION_NAME="$1"
         ;;

         --summary)
            shift
            [ $# -eq 0 ] && sde::howto::brain_usage "Missing value for --summary"
            OPTION_SUMMARY="$1"
         ;;

         --out-of-scope)
            shift
            [ $# -eq 0 ] && sde::howto::brain_usage "Missing value for --out-of-scope"
            OPTION_OUT_OF_SCOPE="$1"
         ;;

         --base-url)
            shift
            [ $# -eq 0 ] && sde::howto::brain_usage "Missing value for --base-url"
            OPTION_BASE_URL="$1"
         ;;

         --include-deprecated)
            OPTION_INCLUDE_DEPRECATED='YES'
         ;;

         --toc-only)
            OPTION_TOC_ONLY='YES'
         ;;

         -*)
            sde::howto::brain_usage "Unknown option \"$1\""
         ;;

         *)
            sde::howto::brain_usage "Unexpected argument \"$1\""
         ;;
      esac
      shift
   done

   us="$(printf '\037')"

   if [ -z "${OPTION_SOURCE}" ] && [ -d "asset/howto" ]
   then
      OPTION_SOURCE="asset/howto"
   fi

   if [ ! -z "${OPTION_SOURCE}" ]
   then
      MULLE_SDE_HOWTO_ROOTS="${OPTION_SOURCE}"
   fi

   sde::howto::r_collect_bundle_entries
   entries="${RVAL}"

   if [ -z "${entries}" ]
   then
      fail "No howtos found to emit"
   fi

   while IFS= read -r line
   do
      [ -z "${line}" ] && continue
      filepath="${line##*;}"
      case "${filepath}" in
         .mulle/var/howto/brains/*|*/.mulle/var/howto/brains/*)
            continue
         ;;
      esac

      sde::howto::r_howto_meta "${filepath}" "updated"
      updated="${RVAL}"
      if [ -z "${updated}" ]
      then
         sde::howto::r_howto_meta "${filepath}" "date"
         updated="${RVAL}"
      fi
      if [ ! -z "${updated}" ]
      then
         if [ -z "${max_updated}" ] || [ "${updated}" \> "${max_updated}" ]
         then
            max_updated="${updated}"
         fi
      fi

      role="${line%%;*}"
      line="${line#*;}"
      topic="${line%%;*}"
      key="${role};${topic}"
      if ! find_line "${bundles}" "${key}"
      then
         r_add_line "${bundles}" "${key}"
         bundles="${RVAL}"
      fi
   done <<EOF
${entries}
EOF

   bundles="$(printf "%s\n" "${bundles}" | LC_ALL=C sort)"

   while IFS= read -r bundle
   do
      [ -z "${bundle}" ] && continue

      bundle_role="${bundle%%;*}"
      bundle_topic="${bundle#*;}"

      map=""
      while IFS= read -r entry
      do
         [ -z "${entry}" ] && continue
         role="${entry%%;*}"
         entry="${entry#*;}"
         topic="${entry%%;*}"
         [ "${role};${topic}" = "${bundle}" ] || continue
         entry="${entry#*;}"
         entry_member="${entry%%;*}"
         entry_filepath="${entry#*;}"
         case "${entry_filepath}" in
            .mulle/var/howto/brains/*|*/.mulle/var/howto/brains/*)
               continue
            ;;
         esac
         r_add_line "${map}" "${entry_member};${entry_filepath}"
         map="${RVAL}"
      done <<EOF
${entries}
EOF

      sde::howto::r_order_bundle_map "${map}"
      ordered="${RVAL}"

      indexfile=""
      while IFS= read -r entry
      do
         [ -z "${entry}" ] && continue
         entry_member="${entry%%;*}"
         entry_filepath="${entry#*;}"
         [ -z "${indexfile}" ] && indexfile="${entry_filepath}"
         if [ "${entry_member}" = 'index' ]
         then
            indexfile="${entry_filepath}"
            break
         fi
      done <<EOF
${ordered}
EOF

      [ -z "${indexfile}" ] && continue

      if [ "${OPTION_INCLUDE_DEPRECATED}" != 'YES' ] && \
         sde::howto::r_howto_is_deprecated "${indexfile}"
      then
         continue
      fi

      sde::howto::r_howto_title "${indexfile}"
      title="${RVAL}"
      [ -z "${title}" ] && title="${bundle_topic}"

      sde::howto::r_howto_summary "${indexfile}"
      summary="${RVAL}"
      [ -z "${summary}" ] && summary="${title}"

      sde::howto::r_collect_bundle_keywords "${ordered}"
      keywords="${RVAL}"
      if [ -n "${keywords}" ]
      then
         brain_keywords="${brain_keywords}${brain_keywords:+, }${keywords}"
      fi

      sde::howto::r_howto_meta "${indexfile}" "updated"
      updated="${RVAL}"
      if [ -z "${updated}" ]
      then
         sde::howto::r_howto_meta "${indexfile}" "date"
         updated="${RVAL}"
      fi

      members=""
      while IFS= read -r entry
      do
         [ -z "${entry}" ] && continue
         entry_member="${entry%%;*}"
         entry_filepath="${entry#*;}"
         [ "${entry_member}" = 'index' ] && continue
         if [ "${OPTION_INCLUDE_DEPRECATED}" != 'YES' ] && \
            sde::howto::r_howto_is_deprecated "${entry_filepath}"
         then
            continue
         fi
         r_comma_concat "${members}" "${entry_member}"
         members="${RVAL}"
      done <<EOF
${ordered}
EOF

      sde::howto::r_table_cell "${title}"
      cell_title="${RVAL}"
      sde::howto::r_table_cell "${summary}"
      cell_summary="${RVAL}"
      sde::howto::r_table_cell "${members}"
      cell_members="${RVAL}"
      sde::howto::r_table_cell "${keywords}"
      cell_tags="${RVAL}"

      r_add_line "${rows}" "${bundle_role}/${bundle_topic}${us}${cell_title}${us}${cell_summary}${us}${cell_members}${us}${updated}${us}${cell_tags}"
      rows="${RVAL}"
      count=$((count + 1))
   done <<EOF
${bundles}
EOF

   if [ ${count} -eq 0 ]
   then
      fail "No howtos found to emit"
   fi

   name="${OPTION_NAME}"
   if [ -z "${name}" ]
   then
      name="${PROJECT_NAME:-}"
   fi
   if [ -z "${name}" ]
   then
      r_basename "$(pwd -P)"
      name="${RVAL}"
   fi
   name="$(printf '%s' "${name}" | sed 's/[^A-Za-z0-9._-]/-/g')"
   [ -z "${name}" ] && name="brain"

   summary="${OPTION_SUMMARY}"
   if [ -z "${summary}" ]
   then
      if [ -f "asset/howto/index.md" ]
      then
         sde::howto::r_howto_summary "asset/howto/index.md"
         summary="${RVAL}"
      elif [ -f ".mulle/etc/howto/index.md" ]
      then
         sde::howto::r_howto_summary ".mulle/etc/howto/index.md"
         summary="${RVAL}"
      fi
   fi
   if [ -z "${summary}" ]
   then
      summary="Howto corpus for ${name}."
   fi
   if [ ! -z "${OPTION_OUT_OF_SCOPE}" ]
   then
      summary="${summary} Out of scope: ${OPTION_OUT_OF_SCOPE}."
   fi
   summary="$(printf '%s' "${summary}" | tr '\n\r' '  ')"

   base_url="${OPTION_BASE_URL}"
   if [ -z "${base_url}" ]
   then
      sde::howto::r_collect_howto_roots
      roots="${RVAL}"
      first_root=""
      for root in ${roots}
      do
         case "${root}" in
            .mulle/var/howto/brains/*|*/.mulle/var/howto/brains/*)
               continue
            ;;
         esac
         first_root="${root}"
         break
      done
      if [ -z "${first_root}" ]
      then
         first_root="."
      fi
      case "${first_root}" in
         /*)
            base_url="file://${first_root}/"
         ;;
         *)
            base_url="file://$(pwd -P)/${first_root}/"
         ;;
      esac
   fi
   case "${base_url}" in
      */)
      ;;
      *)
         base_url="${base_url}/"
      ;;
   esac

   [ -z "${max_updated}" ] && max_updated="$(date -u +%Y-%m-%d)"

   if [ -n "${brain_keywords}" ]
   then
      tags="$(printf '%s\n' "${brain_keywords}" \
         | tr ' ,' '\n' \
         | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' \
         | sed '/^$/d' \
         | LC_ALL=C sort -u \
         | paste -sd, -)"
      tags="${tags//,/, }"
   fi

   outdir="${OPTION_OUTPUT}"
   mkdir_if_missing "${outdir}" || fail "Could not create '${outdir}'"

   brain_file="${outdir}/BRAIN.md"
   toc_file="${outdir}/TOC.md"

   if [ "${OPTION_TOC_ONLY}" != 'YES' ]
   then
      {
         printf '%s\n' '---'
         printf 'x-brain-manifest: 1\n'
         printf 'brain: %s\n' "${name}"
         printf 'summary: %s\n' "${summary}"
         printf 'updated: %s\n' "${max_updated}"
         printf 'base_url: %s\n' "${base_url}"
         printf 'toc: TOC.md\n'
         printf 'id_scheme: role/topic[/member]\n'
         if [ -n "${tags}" ]
         then
            printf 'tags: %s\n' "${tags}"
         fi
         printf '%s\n' '---'
         printf '# %s\n\n' "${name}"
         printf '%s\n' "${summary}"
      } > "${brain_file}.tmp" || fail "Could not write '${brain_file}'"
   fi

   {
      printf '# Table of contents\n\n'
      printf '| ID | Title | What it covers | Members | Updated | Tags |\n'
      printf '|---|---|---|---|---|---|\n'

      rows="$(printf "%s\n" "${rows}" | LC_ALL=C sort)"
      while IFS="${us}" read -r row_id row_title row_summary row_members row_updated row_tags
      do
         [ -z "${row_id}" ] && continue
         printf '| %s | %s | %s | %s | %s | %s |\n' \
            "${row_id}" "${row_title}" "${row_summary}" "${row_members}" "${row_updated}" "${row_tags}"
      done <<EOF
${rows}
EOF
   } > "${toc_file}.tmp" || fail "Could not write '${toc_file}'"

   if [ "${OPTION_TOC_ONLY}" != 'YES' ]
   then
      exekutor mv -f "${brain_file}.tmp" "${brain_file}" || fail "Could not write '${brain_file}'"
   fi
   exekutor mv -f "${toc_file}.tmp" "${toc_file}" || fail "Could not write '${toc_file}'"

   if [ "${OPTION_TOC_ONLY}" = 'YES' ]
   then
      log_info "Wrote ${toc_file} (${count} bundle(s))"
   else
      log_info "Wrote ${brain_file} and ${toc_file} (${count} bundle(s))"
   fi
}


sde::howto::toc()
{
   log_entry "sde::howto::toc" "$@"

   sde::howto::brain --toc-only "$@"
}

sde::howto::r_sourcetree_fingerprint()
{
   log_entry "sde::howto::r_sourcetree_fingerprint" "$@"

   local dblist
   local format
   local list
   local nl
   local output
   local sourcetree
   local tab

   sourcetree="${MULLE_SOURCETREE:-mulle-sourcetree}"
   command -v "${sourcetree}" >/dev/null 2>&1 || return 1

   tab="$(printf '\t')"
   nl=$'\n'
   format="%a${tab}%u!${tab}%t!${tab}%b!${nl}"
   dblist="$("${sourcetree}" dblist \
                        --output-no-header \
                        --output-no-column \
                        --format "${format}" 2>/dev/null)" || dblist=""
   list="$("${sourcetree}" list \
                        --output-format raw \
                        --output-no-header \
                        --format "${format}" 2>/dev/null)" || list=""
   output="${dblist}${nl}${list}"
   [ -z "${output}" ] && return 1

   r_fnv1a_32 "${MULLE_SOURCETREE_CONFIG_NAME:-}:${MULLE_FETCH_SEARCH_PATH:-}:${output}"
}


sde::howto::r_sync_state_file()
{
   log_entry "sde::howto::r_sync_state_file" "$@"

   [ -z "${MULLE_SDE_VAR_DIR}" ] && return 1

   RVAL="${MULLE_SDE_VAR_DIR}/howto/sourcetree.fingerprint"
}


sde::howto::r_has_pending_subscriptions()
{
   local file
   local store

   store="${MULLE_BRAIN_HOME:-${HOME}/.mulle/etc/howto/brains}"
   file="${store}/PENDING.tsv"

   [ -s "${file}" ] || return 1
   grep -q -v '^[[:space:]]*\(#\|$\)' "${file}" 2>/dev/null
}


sde::howto::ensure_dependencies_synced()
{
   log_entry "sde::howto::ensure_dependencies_synced" "$@"

   local executable
   local fingerprint
   local statefile
   local stored

   [ "${MULLE_SDE_NO_HOWTO_SYNC:-}" = 'YES' ] && return 0
   [ "${MULLE_FLAG_EXEKUTOR_DRY_RUN:-}" = 'YES' ] && return 0

   if ! sde::howto::r_sourcetree_fingerprint
   then
      fingerprint="nosourcetree"
   else
      fingerprint="${RVAL}"
   fi

   if sde::howto::r_sync_state_file
   then
      statefile="${RVAL}"
      if [ -f "${statefile}" ] && ! sde::howto::r_has_pending_subscriptions
      then
         stored="$(cat "${statefile}" 2>/dev/null)"
         [ "${stored}" = "${fingerprint}" ] && return 0
      fi
   else
      statefile=""
   fi

   sde::howto::r_mulle_howto || return 0
   executable="${RVAL}"

   log_verbose "Synchronizing howto subscriptions with sourcetree..."
   if ! exekutor "${executable}" sync >&2
   then
      log_verbose "Could not synchronize howto subscriptions"
      return 0
   fi
   log_verbose "Howto subscriptions synchronized"

   [ -z "${statefile}" ] && return 0

   mkdir_if_missing "${statefile%/*}" >/dev/null 2>&1 || return 0
   redirect_exekutor "${statefile}" printf '%s\n' "${fingerprint}" || return 0
}


sde::howto::defer_extension_brains()
{
   local extension
   local extension_file
   local extension_name
   local type
   local vendor

   extension_file="${MULLE_SDE_SHARE_DIR}/extension"
   [ -f "${extension_file}" ] || return 0

   include "sde::init"
   include "sde::extension"

   while IFS=';' read -r extension type
   do
      case "${extension}" in
         ''|'#'*)
            continue
         ;;
      esac

      vendor="${extension%%/*}"
      extension_name="${extension#*/}"

      [ "${vendor}" = "${extension}" ] && continue

      if sde::extension::r_find "${vendor}" "${extension_name}"
      then
         sde::init::subscribe_extension_brain "${RVAL}"
      fi
   done < "${extension_file}"
}


sde::howto::run_mulle_howto()
{
   local executable

   if ! sde::howto::r_mulle_howto
   then
      fail "mulle-howto is not installed or not in PATH"
   fi

   executable="${RVAL}"
   exekutor "${executable}" "$@"
}


sde::howto::main()
{
   log_entry "sde::howto::main" "$@"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::howto::usage
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::howto::usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   local cmd

   if [ $# -ne 0 ]
   then
      cmd="$1"
      shift
   fi

   case "${cmd:-list}" in
      'help'|'brain'|'manifest'|'toc'|'subscribe'|'add'|'unsubscribe'|'remove'|'refresh'|'update'|'sync'|'store-dir'|'store-root')
      ;;

      *)
         sde::howto::ensure_dependencies_synced
      ;;
   esac

   case "${cmd:-list}" in
      'help')
         sde::howto::usage
      ;;

      'list')
         sde::howto::list "$@"
      ;;

      'show'|'cat')
         sde::howto::show "$@"
      ;;

      'roles')
         sde::howto::roles "$@"
      ;;

      'topics')
         sde::howto::topics "$@"
      ;;

      'files')
         sde::howto::files "$@"
      ;;

      'load')
         sde::howto::load "$@"
      ;;

      'export')
         sde::howto::export "$@"
      ;;

      'brain'|'manifest')
         sde::howto::brain "$@"
      ;;

      'toc')
         sde::howto::toc "$@"
      ;;

      'subscriptions'|'brains')
         sde::howto::run_mulle_howto subscriptions "$@"
      ;;

      'subscribe'|'add')
         sde::howto::run_mulle_howto subscribe "$@"
      ;;

      'unsubscribe'|'remove')
         sde::howto::run_mulle_howto unsubscribe "$@"
      ;;

      'refresh'|'update')
         sde::howto::run_mulle_howto refresh "$@"
      ;;

      'sync')
         sde::howto::defer_extension_brains
         sde::howto::run_mulle_howto sync "$@"
      ;;

      'store-dir'|'store-root')
         sde::howto::run_mulle_howto store-dir
      ;;

      'keywords')
         sde::howto::keywords "$@"
      ;;

      'grep')
         sde::howto::grep "$@"
      ;;

      'ask')
         sde::howto::ask "$@"
      ;;

      'apropos')
         sde::howto::apropos "$@"
      ;;

      'search')
         sde::howto::search "$@"
      ;;

      *)
         sde::howto::show "${cmd}" "$@"
      ;;
   esac
}
