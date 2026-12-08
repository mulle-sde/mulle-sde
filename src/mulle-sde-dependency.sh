# shellcheck shell=bash
#
#   Copyright (c) 2018 Nat! - Mulle kybernetiK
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
MULLE_SDE_DEPENDENCY_SH='included'


DEPENDENCY_MARKS='dependency,delete'  # with delete we filter out subprojects
DEPENDENCY_LIST_MARKS='dependency'
DEPENDENCY_LIST_NODETYPES='ALL'

#
# no-cmake-loader     : C code needs no ObjCLoader (if all-load is set)
# no-cmake-searchpath : We don't flatten C source headers by default
# no-all-load         : C libraries are cherrypicked for symbols
# no-import           : use #include instead of #import
# singlephase         : assume most C stuff is old fashioned
#
DEPENDENCY_C_MARKS='no-import,no-all-load,no-cmake-loader,no-cmake-searchpath'

#
# no-singlephase      : assume most ObjC stuff is mulle-objc
#
DEPENDENCY_OBJC_MARKS='no-singlephase'

# no-cmake-all-load   : need not and can't force load frameworks
# singlephase         : frameworks can't do multiphase
# no-cmake-add        : we don't need info from frameworks
# no-cmake-inherit    : we don't link against what a framework links (neccesarily)
# only-framework      : yes it's aframework
DEPENDENCY_FRAMEWORKS_MARKS='singlephase,no-cmake-add,no-cmake-all-load,no-cmake-inherit,only-framework'

DEPENDENCY_EXECUTABLE_MARKS='no-link,no-header,no-bequeath'
# enable some cmake flags, to "remove" them
DEPENDENCY_EMBEDDED_MARKS='no-build,no-header,no-link,no-share,no-readwrite,cmake-inherit,cmake-searchpath,cmake-all-load,cmake-loader'
DEPENDENCY_AMALGAMATED_MARKS='no-build,no-clobber,no-header,no-link,no-readwrite,no-share,no-share-shirk'
DEPENDENCY_STARTUP_MARKS='all-load,singlephase,no-intermediate-link,no-dynamic-link,no-header,no-cmake-inherit'


sde::dependency::usage()
{
   [ "$#" -ne 0 ] &&  log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency [command]

   A dependency is usually a third party package, that is fetched via an URL.
   It will be built ahead of your project to provide headers to include and
   libraries to link against. You can also embed remote source files with
   the dependency command. See the \`add\` for more details.

   See the \`set\` command if the project has problems locating the header
   or library. Use \`mulle-sde dependency list -- --output-format cmd\` for
   copying single entries between projects, or use \`mulle-sourcetree rcopy\`.

   Check out the Wiki for information on how to setup and tweak your
   dependencies:

      https://github.com/mulle-sde/mulle-sde/wiki

Commands:
   add        : add a dependency to the sourcetree
   insert     : like add, but move the new entry to the top of the sourcetree
   binaries   : list all binaries in the built dependencies folder
   comment    : add a comment above a dependency in the sourcetree
   config     : manage configuration of dependencies (list, get, set)
   doctor     : diagnose duplicate and superfluous dependencies
   duplicate  : duplicate a dependency, usually for OS specific settings
   craftinfo  : change build options for a dependency
   etcs       : list all etc files in the built dependencies folder
   export     : export dependency as script command
   find       : find library or header or symbol of a given name
   fetch      : fetch dependencies (same as mulle-sde fetch)
   freshen    : update a dependency from its local project
   get        : retrieve a dependency settings from the sourcetree
   headers    : list all headers in the built dependencies folder
   info       : for some dependencies there might be online help available
   insert     : like add, but move the new entry to the top of the sourcetree
   libraries  : list all libraries in the built dependencies folder
   list       : list dependencies in the sourcetree (default)
   mark       : add marks to a dependency in the sourcetree
   move       : reorder dependencies in the sourcetree
   rcopy      : copy a dependency from another project with a sourcetree
   remove     : remove a dependency from the sourcetree
   set        : change a dependency settings in the sourcetree
   shares     : list all share files in the built dependencies folder
   show       : show repositories available in MULLE_FETCH_SEARCH_PATH
   stashes    : list downloaded dependencies
   toc        : read table of contents for vibecoding
   source-dir : find the source location of a dependency
   unmark     : remove marks from a dependency in the sourcetree
         (use <command> -h for more help about commands)
EOF
   exit 1
}


sde::dependency::add_usage()
{
   [ "$#" -ne 0 ] &&  log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency add [options] <url>

   Add a dependency to your project. A dependency is usually a git repository
   or a tar/zip archive (more options may be available if additional
   mulle-fetch plugins are installed). But you can also embed remote source
   files into your source tree.

   The default dependency is a C library with header files. You need to use
   the appropriate options to build Objective-C libraries, header-less or
   header-only or purely embedded dependencies.

   See the Wiki for more information:
      https://github.com/mulle-sde/mulle-sde/wiki

Examples:
   Add a github repository as a dependency:
      ${MULLE_USAGE_NAME} dependency add --github madler --scm git zlib
   Add a tar archive as a dependency:
      ${MULLE_USAGE_NAME} dependency add https://foo.com/whatever.2.11.tar.gz
   Embed a clib project in your project (could be a tar archive as well):
      ${MULLE_USAGE_NAME} dependency add --embedded \\
                               --address src/fast-hash clib:mulle-c/fast-hash
   Add a remote hosted file to your project:
      ${MULLE_USAGE_NAME} dependency add --embedded --scm file \\
                               --address src/foo.c https://foo.com/foo_2.11.c
   Add an archive with flexible versioning to the project:
      ${MULLE_USAGE_NAME} dependency add --c --address postgres --tag 11.2 \\
                               --marks singlephase \\
'https://ftp.postgresql.org/pub/source/v\${MULLE_TAG}/postgresql-\${MULLE_TAG}.tar.bz2'
      ${MULLE_USAGE_NAME} environment set POSTGRES_TAG 11.1 # look in config

Options:
   --address <dst> : specify place in project for an embedded dependency
   --amalgamated   : embed dependency with amalgamated source marks
   --c             : used for C dependencies (default)
   --clean         : delete all previous dependencies and libraries
   --clibmode <m>  : clib fetch mode [copy, deep-copy, hardlink, symlink]
   --domain <name> : create an URL for a known domain, e.g. github
   --embedded      : the dependency becomes part of the local project
   --fetchoptions  : options for mulle-fetch --options
   --framework     : a MacOS framework (macOS only)
   --git           : short cut for --scm git
   --github <name> : a shortcut for --domain github --user <name>
                     works also for other known domains (e.g. --gitlab)
   --headerless    : has no headerfile
   --headeronly    : has no library
   --if-missing    : if a node with the same address is present, do nothing
   --multiphase    : the dependency can be crafted in three phases (default)
   --objc          : used for Objective-C dependencies
   --optional      : dependency is not required to exist by dependency owner
   --plain         : do not enhance URLs with environment variables
   --private       : headers are not visible to API consumers
   --repo <name>   : used in conjunction with --domain to specify an url
   --scm <name>    : specify remote format [clib, git, svn, tar, zip, file]
   --singlephase   : the dependency must be crafted in one phase
   --startup       : dependency is a ObjC startup library
   --tag <name>    : used in conjunction with --domain to specify an url
   --user <name>   : used in conjunction with --domain to specify an url

EOF
  exit 1
}


sde::dependency::fail_if_vibecoding_symlink_nodetype()
{
   log_entry "sde::dependency::fail_if_vibecoding_symlink_nodetype" "$@"

   local nodetype="$1"

   [ "${MULLE_VIBECODING}" = 'YES' ] || return 0

   case "${nodetype}" in
      symlink)
         fail "Using ${C_RESET_BOLD}--nodetype symlink${C_ERROR} is disabled in ${C_MAGENTA}${C_BOLD}vibecoding${C_ERROR}.
Use a regular nodetype (for example git or tar) instead.
If a matching local project is found through ${C_RESET_BOLD}MULLE_FETCH_SEARCH_PATH${C_ERROR}, it will be symlinked automatically unless symlink use has been explicitly disabled."
      ;;
   esac
}


sde::dependency::insert_usage()
{
   [ "$#" -ne 0 ] &&  log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency insert [options] <url>

   Like \`add\`, but moves the new entry to the top of the sourcetree so it
   is built and linked before existing dependencies.

   All options from \`add\` are supported. See:
      ${MULLE_USAGE_NAME} dependency add -h

EOF
  exit 1
}


sde::dependency::set_usage()
{
   [ "$#" -ne 0 ] &&  log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency set [options] <dep> <key> <value>

   Modify a dependency's sourcetree settings. The dependency is specified by
   url or address. It's a pretty common task to change the include header and
   the library name of a dependency. To change compile and link options use
   the \`${MULLE_USAGE_NAME} dependency craftinfo\" command.

Examples:
   Find a library named "pthreads" in addition to "pthread", which is the
   default name:

      ${MULLE_USAGE_NAME} dependency set --append pthreads aliases pthread

   Use <libdill.h> as the header to include, instead of <libdill/libdill.h>
   which is the default
      ${MULLE_USAGE_NAME} dependency set libdill include libdill.h

   Specifiying aliases works nicely in the generated cmake files. The
   'linkorder' command though will have a problem, as it doesn't use
   cmake's find_library to locate libraries.

   See the Wiki for more information:
      https://github.com/mulle-sde/mulle-sde/wiki

Options:
   --append          : append the value
   --remove          : remove the value

Keys:
   aliases           : names of library to search for, separated by comma.
                       You can prefix a name with a build type and a colon,
                       like "Debug:" or "Release:".
EOF
   (
      cat <<EOF
   include           : include filename to use
   platform-excludes : names of platforms to exclude, separated by comma
EOF
      "${MULLE_SOURCETREE:-mulle-sourcetree}" -s set --print-common-keys "   "
   ) | sort >&2

  echo "" >&2
  exit 1
}


sde::dependency::export_usage()
{
   [ "$#" -ne 0 ] &&  log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency export <dep>

   Create mulle-sde command statements to recreate the dependency as
   specified in the sourcetree. (This does not export the craftinfo,
   use the more global \`mulle-sde export\` for this).

EOF
  exit 1
}


sde::dependency::get_usage()
{
   [ "$#" -ne 0 ] &&  log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency get <dep> <key>

   Retrieve a dependency settings value given a key. Specify the dependency
   with its url or address.

   Examples:
      ${MULLE_USAGE_NAME} dependency get pthreads aliases

Keys:
   aliases           : names of library to search for, separated by comma
   include           : include filename to use
   platform-excludes : names of platform to exclude, separated by comma

EOF
  exit 1
}


sde::dependency::show_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency show [options]

   List repositories available in MULLE_FETCH_SEARCH_PATH that could be
   added as dependencies. Each entry is annotated with markers:

      [git] : has a .git directory
      [sde] : has a .mulle directory (mulle-sde project)
      [ai]  : has an AGENTS.md file

Options:
   --filter <marker> : only show entries with this marker (git, sde, ai)

Environment:
   MULLE_FETCH_SEARCH_PATH : colon-separated list of directories to search

EOF
   exit 1
}


sde::dependency::show_main()
{
   log_entry "sde::dependency::show_main" "$@"

   local filter=""

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::dependency::show_usage
         ;;

         --filter)
            [ $# -eq 1 ] && sde::dependency::show_usage "Missing argument to \"$1\""
            shift
            filter="$1"
         ;;

         -*)
            sde::dependency::show_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac
      shift
   done

   if [ -z "${MULLE_FETCH_SEARCH_PATH}" ]
   then
      log_warning "MULLE_FETCH_SEARCH_PATH is not set"
      return 0
   fi

   local directory
   local name
   local markers
   local line
   local printed_header
   local entries
   local entry
   local fullpath

   .foreachpath directory in ${MULLE_FETCH_SEARCH_PATH}
   .do
      if [ ! -d "${directory}" ]
      then
         .continue
      fi

      printed_header='NO'

      entries="$(ls -1 "${directory}" 2>/dev/null | sort)"

      .foreachline entry in ${entries}
      .do
         fullpath="${directory}/${entry}"

         [ -d "${fullpath}" ] || .continue

         markers=""

         if [ -d "${fullpath}/.git" ]
         then
            r_concat "${markers}" "[git]" " " && markers="${RVAL}"
         else
            r_concat "${markers}" "     " " " && markers="${RVAL}"
         fi
         [ -d "${fullpath}/.mulle" ]    && r_concat "${markers}" "[sde]" " " && markers="${RVAL}"
         [ -f "${fullpath}/AGENTS.md" ] && r_concat "${markers}" "[ai]"  " " && markers="${RVAL}"

         # apply filter
         if [ -n "${filter}" ]
         then
            case "${markers}" in
               *"[${filter}]"*)
               ;;
               *)
                  .continue
               ;;
            esac
         fi

         if [ "${printed_header}" = 'NO' ]
         then
            printf "%s:\n" "${directory}"
            printed_header='YES'
         fi

         printf "   %-40s %s\n" "${entry}" "${markers}"
      .done

      [ "${printed_header}" = 'YES' ] && echo
   .done
}


sde::dependency::freshen_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency freshen [options] [<name> ...]

   Refresh the URL, tag, branch and marks of a dependency from the project
   with the same name in MULLE_FETCH_SEARCH_PATH.

   This is what \`dependency add <name>\` would derive for a locally available
   project, but the node keeps its position in the sourcetree (and its UUID).
   Use it after a project moved to a new repository owner or got a new tag
   scheme.

   Without a name, every dependency in the local sourcetree that has a
   project in MULLE_FETCH_SEARCH_PATH is freshened; the others are skipped
   silently. A named dependency is only freshened if its project is found
   locally. If it is not, the node is left untouched and the command fails.

Examples:
   ${MULLE_USAGE_NAME} dependency freshen
   ${MULLE_USAGE_NAME} dependency freshen MulleObjCLinuxFoundation

EOF
   exit 1
}


#
#   Find "<name>" as a project directory in MULLE_FETCH_SEARCH_PATH. Returns
#   the matching search path entry (not the project directory), because
#   \`dependency add <name>\` uses its basename as the repository owner.
#
sde::dependency::r_freshen_search_path_entry()
{
   local name="$1"
   local directory

   RVAL=""

   IFS=":"
   for directory in ${MULLE_FETCH_SEARCH_PATH}
   do
      [ -z "${directory}" ] && continue

      r_filepath_concat "${directory}" "${name}"
      if [ -d "${RVAL}" ]
      then
         RVAL="${directory}"
         IFS="${DEFAULT_IFS}"
         return 0
      fi
   done
   IFS="${DEFAULT_IFS}"

   return 1
}


#
#   Derive the node fields that \`dependency add <name>\` would use for a
#   project found in MULLE_FETCH_SEARCH_PATH. Mirrors the single argument
#   special case of sde::dependency::add_main and sets the same
#   _address/_branch/_marks/_nodetype/_tag/_url variables as
#   sde::dependency::__enhance_url.
#
sde::dependency::r_freshen_node_fields()
{
   local name="$1"

   local entry
   local user
   local repo
   local nodetype
   local tag
   local branch
   local url
   local marks
   local dialect

   if ! sde::dependency::r_freshen_search_path_entry "${name}"
   then
      return 1
   fi
   entry="${RVAL}"

   r_simplified_absolutepath "${entry}"
   r_basename "${RVAL}"
   user="${RVAL}"

   repo="${name}"
   nodetype='tar'
   branch=''

   sde::dependency::r_compat_channel_tag "${user}/${repo}"
   tag="${RVAL}"

   #
   # mulle organizations always use github archive URLs, everything else goes
   # through mulle-domain. This is the same split as in add_main.
   #
   case "${user}" in
      mulle-c|mulle-cc|mulle-gfx|mulle-objc|mulle-core|\
mulle-concurrent|MulleEOF|MulleWeb|MulleFoundation|MulleUI)
         url="https://github.com/${user}/${repo}/archive/\${MULLE_TAG}.tar.gz"
      ;;

      *)
         url="`rexekutor "${MULLE_DOMAIN:-mulle-domain}" \
                        ${MULLE_TECHNICAL_FLAGS} \
                        ${MULLE_DOMAIN_FLAGS} \
                     compose-url \
                        --user "${user}" \
                        --tag "${tag}" \
                        --repo "${repo}" \
                        --scm "${nodetype}" \
                        github`" || return 1
      ;;
   esac

   #
   # Same dialect guess as add_main, so the marks come out identically.
   #
   case "${repo##*/}" in
      *_*)
         dialect='c'
      ;;

      [A-Z]*)
         dialect='objc'
      ;;

      *)
         dialect='c'
      ;;
   esac

   marks="${DEPENDENCY_MARKS}"

   case "${dialect}" in
      'c')
         #
         # add_main computes a "no-singlephase" for mulle_*/Mulle* C
         # dependencies but never assigns it, so add does not store it. Stay
         # identical to what add actually produces.
         #
         r_comma_concat "${DEPENDENCY_C_MARKS}" "${marks}"
         marks="${RVAL}"
      ;;

      'objc')
         r_comma_concat "${DEPENDENCY_OBJC_MARKS}" "${marks}"
         marks="${RVAL}"
      ;;
   esac

   sde::dependency::__enhance_url "${url}" \
                                  "${tag}" \
                                  "${branch}" \
                                  "${nodetype}" \
                                  "${repo}" \
                                  "${marks}"
}


sde::dependency::freshen_main()
{
   log_entry "sde::dependency::freshen_main" "$@"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::dependency::freshen_usage
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::dependency::freshen_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   local all
   local addresses
   local count
   local name
   local address
   local rc
   local skipped

   all='NO'

   #
   # Without a name, freshen everything that has a local project. Select the
   # same nodes as "dependency list": comments and "none" placeholders (which
   # only carry aliases and have no URL) are left out.
   #
   if [ $# -eq 0 ]
   then
      all='YES'

      if ! addresses="`rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                                 ${MULLE_TECHNICAL_FLAGS} \
                                 ${MULLE_SOURCETREE_FLAGS:-} \
                              list --nodetype no-none,no-comment,ALL \
                                   --output-format raw \
                                   --output-no-header`"
      then
         return 1
      fi

      if [ -z "${addresses}" ]
      then
         printf 'The local sourcetree has no dependencies.\n'
         return 0
      fi

      # shellcheck disable=SC2086
      set -- ${addresses}
   fi

   rc=0
   count=0
   skipped=0

   for name in "$@"
   do
      if [ "${all}" = 'NO' ]
      then
         #
         # Only touch a node that actually exists in the local sourcetree.
         #
         # Use printf instead of log_warning: these are the answers of the
         # command, so they must also appear with --silent.
         #
         if ! address="`rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                                    ${MULLE_TECHNICAL_FLAGS} \
                                    ${MULLE_SOURCETREE_FLAGS:-} \
                                 get --no-fuzzy --if-present "${name}" address`"
         then
            printf 'No dependency "%s" in the local sourcetree.\n' "${name}" >&2
            rc=1
            continue
         fi

         if [ "${address}" != "${name}" ]
         then
            printf '"%s" resolves to the node "%s", not freshening it.\n' \
                   "${name}" "${address}" >&2
            rc=1
            continue
         fi
      fi

      #
      # "if it cant be found then dont do it": no local project, no change.
      # When freshening all, that is the normal case for most dependencies,
      # so skip them quietly instead of failing the command.
      #
      if ! sde::dependency::r_freshen_node_fields "${name}"
      then
         if [ "${all}" = 'YES' ]
         then
            skipped=$((skipped + 1))
            continue
         fi

         printf 'No project "%s" in MULLE_FETCH_SEARCH_PATH, not freshening it.\n' \
                "${name}" >&2
         rc=1
         continue
      fi

      #
      # set changes the nodeline in place, so the position in the sourcetree
      # (and the UUID) stays the same.
      #
      if ! MULLE_USAGE_NAME="${MULLE_USAGE_NAME} dependency" \
         exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                        ${MULLE_TECHNICAL_FLAGS} \
                        ${MULLE_SOURCETREE_FLAGS:-} \
                     set --no-fuzzy "${name}" \
                        nodetype "${_nodetype}" \
                        url "${_url}" \
                        tag "${_tag}" \
                        branch "${_branch}" \
                        marks "${_marks}" \
                        fetchoptions ""
      then
         rc=1
      else
         printf 'Freshened "%s" in the local sourcetree.\n' "${name}"
         count=$((count + 1))
      fi
   done

   if [ "${all}" = 'YES' ]
   then
      if [ ${count} -eq 0 ]
      then
         printf 'No dependency has a project in MULLE_FETCH_SEARCH_PATH, nothing freshened.\n'
      else
         printf 'Freshened %d dependency(ies), skipped %d without a local project.\n' \
                "${count}" "${skipped}"
      fi
   fi

   return $rc
}


sde::dependency::list_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency list [options]

   List the dependencies of this project in (quasi) JSON format.
   Use \`${MULLE_USAGE_NAME} dependency list --eval\` to expand value variables.

   Use \`${MULLE_USAGE_NAME} dependency list -c\` for less detail and
   columnar output.

   Use \`${MULLE_USAGE_NAME} dependency list -- --output-format cmd\` for copying
   single entries between projects.

   See the subcommand help \`mulle-sourcetree -v list -h\` for even more
   options, that are available.

Options:
   -c               : output in the columnar format
   -l               : columnar output long information
   -ll              : columnar output full information
   -m               : columnar show marks output (overwrites other flags)
   -r               : columnar recursive list
   -g               : columnar output branch/tag information (use -G for raw)
   -u               : columnar output URL information  (use -U for raw output)
   --eval           : expand variables in JSON format
   --json           : output true JSON format, precludes other flags (default)
   --no-mark <mark> : remove mark from columnar output
   --url            : show URL in columnar output
   --               : pass remaining arguments to mulle-sourcetree list


EOF
   exit 1
}

sde::dependency::find_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency find <type> <name>

   Type can be one of 'api','library','symbol' which corresponds to a
   header file or a static/shared library file.

      mulle-sde dependency find 'api' zlib.h

   This will return the location of the zlib.h header if available. This
   command will not work well if you have files of the same name.

   The symbol finder is just a quick hack, and does not work well.
EOF
   exit 1
}


sde::dependency::headers_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency headers [tree arguments]

   Show the dependency headers using the "tree" command. The dependencies need
   to be crafted before the headers can be show,
   Use the "mulle-sde dependency find" to locate a header by name more
   conveniently.

EOF
   exit 1
}


sde::dependency::source_dir_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency source-dir <dep>

   Find the source location of the given dependency. Will return empty, if
   the dependency is unknown. The returned filename does not need to exist yet.

EOF
   exit 1
}



sde::dependency::toc_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency toc <dep>

   At the moment this merely searches for a TOC.md file in the "dox" folder of
   the "share" folder of the dependency or the "share" folder itself and prints
   it to stdout. This can be useful for AIs to quickly get a gist of whats
   available.

   E.g.
      mulle-sde dependency toc mulle-core

EOF
   exit 1
}



sde::dependency::r_upcaseid()
{
   include "case"

   r_smart_file_upcase_identifier "$1"
}


#
#
#
sde::dependency::set_main()
{
   log_entry "sde::dependency::set_main" "$@"

   local OPTION_OPERATION
   local OPTION_DIALECT=''
   local OPTION_ENHANCE='YES'
   local upcaseid
   local nodetype
   local address_for_id

   while [ $# -ne 0 ]
   do
      case "$1" in
         -a|--append)
            OPTION_OPERATION='APPEND'
         ;;

         -c|--c)
            OPTION_DIALECT='c'
         ;;

         -m|--objc)
            OPTION_DIALECT='objc'
         ;;

         -r|--remove)
            OPTION_OPERATION='REMOVE'
         ;;

         --enhance)
            OPTION_ENHANCE='YES'
         ;;

         --plain)
            OPTION_ENHANCE='NO'
         ;;

         -*)
            sde::dependency::set_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   local address="$1"
   [ -z "${address}" ] && sde::dependency::set_usage "missing address"
   shift

   local field="$1"

   if [ -z "${field}" ]
   then
      if [ -z "${OPTION_DIALECT}" ]
      then
         sde::dependency::set_usage "missing field"
      fi
   else
      if [ ! -z "${OPTION_DIALECT}" ]
      then
         sde::dependency::set_usage "superfluous field"
      fi
      shift
   fi

   # make sure its really a library, less surprising for the user (i.e. me)
   local marks

   if ! marks="`rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" get "${address}" marks`"
   then
      return 1
   fi

   if ! sde::common::marks_compatible_with_marks "${marks}" "${DEPENDENCY_MARKS}"
   then
      if [ "${field}" != "marks" ]
      then
         fail "${address} is not a dependency"
      fi
      if ! sde::common::marks_compatible_with_marks "${value}" "${DEPENDENCY_MARKS}"
      then
         fail "${address} would not be a dependency anymore.
${C_INFO}Use \`mulle-sourcetree mark\`, if you want this to happen."
      fi
   fi

   local value="$1"
   local cmd

   if [ ! -z "${OPTION_DIALECT}" ]
   then
      cmd="mark"
      case "${OPTION_DIALECT}"  in
         c)
            cmd="unmark"
         ;;
      esac

      MULLE_USAGE_NAME="${MULLE_USAGE_NAME} dependency" \
         exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                       ${MULLE_TECHNICAL_FLAGS} \
                   "${cmd}" "${address}" "all-load" &&
      MULLE_USAGE_NAME="${MULLE_USAGE_NAME} dependency" \
         exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                       ${MULLE_TECHNICAL_FLAGS} \
                   "${cmd}" "${address}" "cmakeloader" &&
      MULLE_USAGE_NAME="${MULLE_USAGE_NAME} dependency" \
         exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                        ${MULLE_TECHNICAL_FLAGS} \
                   "${cmd}" "${address}" "import"
      return $?
   fi


   case "${field}" in
      platform-excludes)
         sde::common::_set_platform_excludes "${address}" \
                                             "${value}" \
                                             "${DEPENDENCY_MARKS}" \
                                             "${OPTION_OPERATION}"
         return $?
      ;;

      aliases|include)
         sde::common::_set_userinfo_field "${address}" \
                                          "${field}" \
                                          "${value}" \
                                          "${OPTION_OPERATION}"
         return $?
      ;;

      url)
         if [ "${OPTION_ENHANCE}" = 'YES' ]
         then
            if [ -z "${nodetype}" ]
            then
               nodetype="`rexekutor "${MULLE_DOMAIN:-mulle-domain}" \
                                          ${MULLE_TECHNICAL_FLAGS} \
                                          ${MULLE_DOMAIN_FLAGS} \
                                       typeguess \
                                          "${value}"`" || exit 1
               log_debug "Nodetype guessed as \"${nodetype}\""
            fi

            sde::dependency::__enhance_url "${value}" \
                                           "${tag}" \
                                           "" \
                                           "${nodetype}" \
                                           "${address}" ""

            value="${_url}"
         fi
      ;;

      tag|branch|nodetype)
         if [ "${OPTION_ENHANCE}" = 'YES' ]
         then
            address_for_id="${address}"
            if [[ "${_marks}" == *"no-share-shirk"* ]]
            then
               r_basename "${address}"
               address_for_id="${RVAL}"
            fi

            sde::dependency::r_upcaseid "${address_for_id}" || return 1
            upcaseid="${RVAL}"

            r_uppercase "${field}"
            
            # Don't wrap if already wrapped
            case "${value}" in
               \$\{*\})
                  # Already wrapped, use as-is
               ;;
               *)
                  value="\${${upcaseid}_${RVAL}:-${value}}"
               ;;
            esac
         fi
      ;;
   esac

   MULLE_USAGE_NAME="${MULLE_USAGE_NAME} dependency" \
      exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                     ${MULLE_TECHNICAL_FLAGS} \
                     ${MULLE_SOURCETREE_FLAGS:-} \
                  set "${address}" "${field}" "${value}"
}


sde::dependency::get_main()
{
   log_entry "sde::dependency::get_main" "$@"

   local address="$1"

   [ -z "${address}" ]&& sde::dependency::get_usage "missing address"
   shift

   local field="$1"

   [ -z "${field}" ] && sde::dependency::get_usage "missing field"
   shift

   [ $# -ne 0 ] && sde::dependency::get_usage "Superflous arguments $*"

   case "${field}" in
      platform-excludes)
         sde::common::get_platform_excludes "${address}"
      ;;

      aliases|include)
         sde::common::get_sourcetree_userinfo_field "${address}" "${field}"
      ;;

      *)
         rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                        ${MULLE_TECHNICAL_FLAGS} \
                        ${MULLE_SOURCETREE_FLAGS:-} \
                     get --marks "${DEPENDENCY_MARKS}" \
                        "${address}" \
                        "${field}"
      ;;
   esac
}


sde::dependency::export_main()
{
   log_entry "sde::dependency::export_main" "$@"

   [ $# -eq 0 ] && sde::dependency::export_usage

   local address="$1"

   [ -z "${address}" ] && sde::dependency::export_usage "empty address"
   shift

   [ $# -ne 0 ] && sde::dependency::export_usage "superflous arguments $*"

   include "sde::common"

   sde::common::export_sourcetree_node 'dependency' "${address}" "${DEPENDENCY_MARKS}"
}


sde::dependency::json_filter()
{
   sde::common::json_filter "$@"
}


sde::dependency::pretty_filtered_json()
{
   sde::common::pretty_filtered_json "$@"
}


sde::dependency::pretty_filtered_list()
{
   local text="$1"
   local line

   .foreachline line in ${text}
   .do
      if [ -z "${line}" ]
      then
         continue
      fi

      # Check if it's a comment by looking at the next line
      if [[ "${line}" =~ ^#\  ]]
      then
         printf "${C_INFO}%s${C_RESET}\n\n" "${line}"
      else
         printf "${C_CYAN}${C_BOLD}%s${C_RESET}\n\n" "${line}"
      fi
   .done
}


sde::dependency::list_main()
{
   log_entry "sde::dependency::list_main" "$@"

   local no_marks
   local qualifier
   local formatstring

   formatstring="%a;%s;%i={aliases,,-------};%i={include,,-------}"
   # with supermarks we don't filter stuff out anymore a priori
   no_marks=

   local OPTION_OUTPUT_COMMAND='NO'
   local OPTIONS
   local OPTION_JSON='DEFAULT'
   local JSON_ARGS

   # First pass: get all nodes (comments + deps) in order
   local ALL_NODES
   ALL_NODES="`rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
            --virtual-root \
            ${MULLE_TECHNICAL_FLAGS} \
             --silent-but-warn \
         list \
            --output-format raw \
            --output-no-header 2>/dev/null || true`"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::dependency::list_usage
         ;;

         -c|--columnar|--no-json)
            [ "${OPTION_JSON}" = 'YES' ] && fail "You can't mix --json with \"$1\""
            OPTION_JSON='NO'
         ;;

         --expand|--eval)
            r_concat_unique "${JSON_ARGS}" '--expand'
            JSON_ARGS="${RVAL}"
         ;;

         --json)
            [ "${OPTION_JSON}" = 'NO' ] && fail "You can't set $1 as previous options disabled JSON"
            OPTION_JSON='YES'
         ;;

         --raw)
            [ "${OPTION_JSON}" = 'NO' ] && fail "You can't set $1 as previous options disabled JSON"

            r_concat_unique "${JSON_ARGS}" '--raw'
            JSON_ARGS="${RVAL}"
         ;;

         --json-raw|--raw-json)
            [ "${OPTION_JSON}" = 'NO' ] && fail "You can't set $1 as previous options disabled JSON"
            OPTION_JSON='YES'

            r_concat_unique "${JSON_ARGS}" '--raw'
            JSON_ARGS="${RVAL}"
         ;;

         --url)
            [ "${OPTION_JSON}" = 'YES' ] && fail "You can't mix --json with \"$1\""
            OPTION_JSON='NO'
            formatstring="${formatstring};%u"
         ;;

         -m)
            [ "${OPTION_JSON}" = 'YES' ] && fail "You can't mix --json with \"$1\""
            OPTION_JSON='NO'
            formatstring="%a;%m;%i={aliases,,-------};%i={include,,-------}"
         ;;

         --no-mark|--no-marks)
            [ "$#" -eq 1 ] && sde::dependency::list_usage "Missing argument to \"$1\""
            shift

            r_comma_concat "${no_marks}" "$1"
            no_marks="${RVAL}"
         ;;

         --name-only)
            [ "${OPTION_JSON}" = 'YES' ] && fail "You can't mix --json with \"$1\""
            OPTION_JSON='NO'
            formatstring="%a"
         ;;

         --qualifier)
            [ "$#" -eq 1 ] && sde::dependency::list_usage "Missing argument to \"$1\""
            shift

            qualifier="$1"
         ;;

         --output-format)
            [ "${OPTION_JSON}" = 'YES' ] && fail "You can't mix --json with \"$1\""
            OPTION_JSON='NO'
            shift
            OPTION_OUTPUT_COMMAND='YES'
         ;;

         -r)
            [ "${OPTION_JSON}" = 'YES' ] && fail "You can't mix --json with \"$1\""
            OPTION_JSON='NO'
            r_concat "${OPTIONS}" "$1"
            OPTIONS="${RVAL}"
            formatstring="%a;%s"
         ;;

         -l|-ll|-r|-g|-u|-G|-U)
            [ "${OPTION_JSON}" = 'YES' ] && fail "You can't mix --json with \"$1\""
            OPTION_JSON='NO'
            r_concat "${OPTIONS}" "$1"
            OPTIONS="${RVAL}"
         ;;

         --)
            # this is actually "good", if one still wants JSON though you
            # can pass this after --, but usually its an error
            [ "${OPTION_JSON}" = 'YES' ] && fail "You can't mix --json with \"$1\""
            OPTION_JSON='NO'
            # pass rest to mulle-sourcetree
            shift
            break
         ;;

         -*)
            sde::dependency::list_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   if [ "${OPTION_JSON}" != 'NO' ]
   then
      local text
      local merged
      local prev_line

      # Get full JSON for dependencies
      if ! text="`rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
               --virtual-root \
               ${MULLE_TECHNICAL_FLAGS} \
                --silent-but-warn \
            json \
               --marks "${DEPENDENCY_LIST_MARKS}" \
               --nodetypes "${DEPENDENCY_LIST_NODETYPES}" \
               --qualifier "${qualifier}" \
               ${JSON_ARGS} | sde::dependency::json_filter "${OPTION_JSON}" `"
      then
         return $?
      fi

      # Merge comments: find comment lines that precede dependencies
      if [ ! -z "${ALL_NODES}" ]
      then
         merged="${text}"
         prev_line=""
         .foreachline node in ${ALL_NODES}
         .do
            # Check if current node is a dependency (exists in our output)
            if printf '%s' "${text}" | grep -q "^${node}\$"
            then
               # If previous line was a comment, insert it
               if [ ! -z "${prev_line}" ] && ! printf '%s' "${text}" | grep -q "^${prev_line}\$"
               then
                  merged="`printf '%s' "${merged}" | sed "s|^${node}\$|# ${prev_line}\n\n&|"`"
               fi
            fi
            prev_line="${node}"
         .done
         text="${merged}"
      fi

      sde::dependency::pretty_filtered_json "${text}"
      return
   fi

   if [ "${OPTION_OUTPUT_COMMAND}" = 'YES' ]
   then
      MULLE_USAGE_NAME="${MULLE_USAGE_NAME} dependency" \
         rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
               --virtual-root \
               ${MULLE_TECHNICAL_FLAGS} \
                --silent-but-warn \
            list \
               --marks "${DEPENDENCY_LIST_MARKS}" \
               --nodetypes "${DEPENDENCY_LIST_NODETYPES}" \
               --qualifier "${qualifier}" \
               --output-eval \
               --output-format cmd2 \
               --output-no-url \
               --output-no-column \
               --output-no-header \
               --output-no-marks "${no_marks}" \
               --output-cmdline "${MULLE_USAGE_NAME} dependency add" \
               --verbatim \
               ${OPTIONS} \
               "$@"
   else
      MULLE_USAGE_NAME="${MULLE_USAGE_NAME} dependency" \
         rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
               --virtual-root \
               ${MULLE_TECHNICAL_FLAGS} \
            list \
               --format "${formatstring}\\n" \
               --marks "${DEPENDENCY_LIST_MARKS}" \
               --qualifier "${qualifier}" \
               --nodetypes "${DEPENDENCY_LIST_NODETYPES}" \
               --output-no-marks "${no_marks}" \
               --verbatim \
               ${OPTIONS} \
               "$@"
   fi
}


#
# return values in globals
#
#    _address
#    _branch
#    _marks
#    _nodetype
#    _tag
#    _url
#
sde::dependency::__enhance_url()
{
   log_entry "sde::dependency::__enhance_url" "$@"

   local url="$1"
   local tag="$2"
   local branch="$3"
   local nodetype="$4"
   local address="$5"
   local marks="$6"

   local rc
   local changes

   if [ -z "${address}" ]
   then
      address="`rexekutor "${MULLE_DOMAIN:-mulle-domain}" \
                                 ${MULLE_TECHNICAL_FLAGS} \
                                 ${MULLE_DOMAIN_FLAGS} \
                              nameguess \
                                 --scm "${nodetype}" \
                                 "${url}"`"
      rc=$?
      [ $rc = 127 ] && exit 1

      log_debug "Address guessed as \"${address}\""

      if [ -z "${address}" ]
      then
         if [ ! -e "${url}" ]
         then
            fail "Specify --address with this kind of URL"
         fi

         r_basename "${url}"
         address="${RVAL}"

         url="file://${url}"
         nodetype="git"
      else
         changes='address'
      fi
   fi

   _address=""
   _branch=""
   _marks=""
   _nodetype=""
   _tag=""
   _url=""

   #
   # create a convenient URL that can be substituted with env
   # variables.
   #
   local upcaseid

   local address_for_id="${address}"
   if [[ "${marks}" == *"no-share-shirk"* ]]
   then
      r_basename "${address}"
      address_for_id="${RVAL}"
   fi

   sde::dependency::r_upcaseid "${address_for_id}" || return 1
   upcaseid="${RVAL}"

   if [ -z "${tag}" ]
   then
      _tag="\${${upcaseid}_TAG}"
      r_concat "${changes}" 'tag'
      changes="${RVAL}"
   else
      case "${tag}" in
         \$\{*)
            # already wrapped
            _tag="${tag}"
         ;;

         *)
            _tag="\${${upcaseid}_TAG:-${tag}}"

            r_concat "${changes}" 'tag'
            changes="${RVAL}"
         ;;
      esac
   fi


   if [ -z "${branch}" ]
   then
      _branch="\${${upcaseid}_BRANCH}"
      r_concat "${changes}" 'branch'
      changes="${RVAL}"
   else
      case "${branch}" in
         \$\{*)
            # already wrapped
            _branch="${branch}"
         ;;

         *)
            _branch="\${${upcaseid}_BRANCH:-${branch}}"
            r_concat "${changes}" 'branch'
            changes="${RVAL}"
         ;;
      esac
   fi

   #
   # so if we have a tag, we replace this in the URL with MULLE_TAG
   # that makes our URL flexible (hopefully)
   #
   if [ ! -z "${tag}" ]
   then
      # one of the major pain points. I can't get this right and I am
      # constantly adjusting this. And I can't figure out a better way.
      case "${BASH_VERSION:-}" in
         [01236].*|5.1*)
            r_escaped_sed_pattern "${tag}"
            url="$(sed -e "s/${RVAL}/\\\${MULLE_TAG}/g" <<< "${url}" )"
            r_concat "${changes}" 'url'
            changes="${RVAL}"
         ;;

         *)
            if [[ -n "$ZSH_VERSION" ]]; then
                # zsh version
                url="${url//${tag}/\${MULLE_TAG\}}"
            else
                # bash version
                url="${url//${tag}/\$\{MULLE_TAG\}}"
            fi
            r_concat "${changes}" 'url'
            changes="${RVAL}"
         ;;
      esac
   fi

   log_setting "url: ${url}"

   case "${url}" in
      \$\{*)
         # already wrapped
         _url="${url}"
      ;;

      *)
         _url="\${${upcaseid}_URL:-${url}}"
         r_concat "${changes}" 'url'
         changes="${RVAL}"
      ;;
   esac

   # common wrapper for archive and repository
   _marks="${marks}"
   #
   # WRAPPING MARKS DOESN'T WORK YET asthe marks adding code bails
   #
   # remedy: autogenerate let sourcetree autogenerate environment checks
   #         for MULLE_URL, MULLE_MARKS etc.
   #
   #  Maybe also allow changes based on UUID ?
   #
   # _marks="\${${upcaseid}_MARKS:-${marks}}"
   case "${nodetype}" in
      \$\{*)
         # already wrapped
         _nodetype="${nodetype}"
      ;;

      *)
         _nodetype="\${${upcaseid}_NODETYPE:-${nodetype}}"
         r_concat "${changes}" 'nodetype'
         changes="${RVAL}"
      ;;
   esac

   if [ ! -z "${changes}" ]
   then
      log_verbose "Enhanced node fields: ${C_MAGENTA}${C_BOLD}${changes}"
   fi

   _address="${address}"
}


# like mulle_sde_init sde::init::add_to_sourcetree but no templating
sde::dependency::add_to_sourcetree()
{
   log_entry "sde::dependency::add_to_sourcetree" "$@"

   local filename="$1"

   [ -z "${filename}" ] && _internal_fail "filename is empty"

   local line
   local lines

   lines="`rexekutor grep -E -v '^#' "${filename}"`"
   if [ -z "${lines}" ]
   then
      log_warning "\"${filename}\" contains no dependency information"
      return
   fi

   MULLE_VIRTUAL_ROOT="${MULLE_VIRTUAL_ROOT}" \
   MULLE_VIRTUAL_ROOT_ID="${MULLE_VIRTUAL_ROOT_ID}" \
      exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                           -N \
                           ${MULLE_TECHNICAL_FLAGS} \
                           ${MULLE_SOURCETREE_FLAGS:-} \
                        eval-add --filename "${filename}" "${lines}" || exit 1
}

# parse into global
#
#   local branch
#   local address
#   local fetchoptions
#   local marks
#   local nodetype
#   local tag
#   local url
#   local raw_userinfo
#
sde::dependency::__parse_json()
{
   log_entry "sde::dependency::__parse_json" "$@"

  local key
  local value
  local line
  local failed

   # Use a while/read loop over the JSON content
   while IFS= read -r line
   do
      # dont output errors multiple times
      if [ "${failed}" = 'YES' ]
      then
         continue
      fi

      # Clean up whitespace and trailing commas
      line="${line#"${line%%[![:space:]]*}"}" # Remove leading spaces
      line="${line%"${line##*[![:space:]]}"}" # Remove trailing spaces
      line="${line%,}"                        # Remove trailing commas

      # Only process lines with a colon (key-value)
      [[ "$line" == *:* ]] || continue

      # Extract key and value
      key="${line%%:*}"
      key="${key//\"/}"
      key="${key//[[:space:]]/}"
      value="${line#*:}"
      value="${value//\"/}"
      value="${value//[[:space:]]/}"

      # Assign to variable if key matches
      case "$key" in
         '['*|']'*|'{'*|'}'*)  : ;; # just skip
         'address')      eval address="$value" ;;
         'branch')       eval branch="$value" ;;
         'fetchoptions') eval fetchoptions="$value" ;;
         'marks')        eval marks="$value" ;;
         'nodetype')     eval nodetype="$value" ;;
         'tag')          eval tag="$value" ;;
         'url')          eval url="$value" ;;
         'raw_userinfo') eval raw_userinfo="${value}" ;;
         'userinfo')
            _log_error "You need to use the --raw option to prepare the list JSON output
${C_RESET_BOLD}Example: mulle-sde dep list --json --raw"
            # but snarf up copy/paste info till the end
            failed='YES'
         ;;
         'uuid')
            log_fluff "Ignore UUID ${value} which must NOT be copied"
         ;;
         *)
            log_warning "Unknown key \"${key}\" ignored"
         ;;
      esac
   done

   if [ "${failed}" = 'YES' ]
   then
      exit 1
   fi
}




#   r_compat_channel_tag <repo-spec>
#
#   Resolve the given repository's current release once and derive the moving
#   compatibility channel tag (the "epoch") from it. This mirrors the MAX
#   boundary rule used by mulle-project-versioncheck, so that the tag a consumer
#   pins agrees with the tag a producer moves:
#
#      0.x.y  -> latest-0.x        a.b.c  -> latest-a   (a != 0)
#
#   <repo-spec> may be a full URL or a bare github "user/repo" pair. The tag is
#   returned in RVAL. On any failure this falls back to plain "latest" (the
#   historical behaviour), so an add is never failed by resolution problems.
#
sde::dependency::r_compat_channel_tag()
{
   log_entry "sde::dependency::r_compat_channel_tag" "$@"

   local spec="$1"
   local latest_url
   local version
   local major
   local minor

   RVAL="latest"

   case "${spec}" in
      ""|*://*)
      ;;

      */*)
         spec="https://github.com/${spec}"
      ;;

      *)
         return 0
      ;;
   esac

   if ! latest_url="`rexekutor "${MULLE_DOMAIN:-mulle-domain}" \
                             ${MULLE_TECHNICAL_FLAGS} \
                             ${MULLE_DOMAIN_FLAGS} \
                          resolve --latest "${spec}" '*' `"
   then
      log_verbose "Could not resolve a latest version for \"${spec}\""
      return 0
   fi

   # harvest the tag from e.g. .../archive/<tag>.tar.gz (or /refs/tags/<tag>)
   version="${latest_url##*/archive/}"
   version="${version#refs/tags/}"
   version="${version%.tar.gz}"
   version="${version%.tgz}"
   version="${version%.zip}"
   version="${version##*/}"

   major="${version%%.*}"
   minor="${version#*.}"
   minor="${minor%%.*}"

   case "${major}" in
      ""|*[!0-9]*)
         log_verbose "Could not derive an epoch from \"${version}\""
         return 0
      ;;
   esac

   if [ "${major}" -eq 0 ]
   then
      RVAL="latest-${major}.${minor}"
   else
      RVAL="latest-${major}"
   fi
   return 0
}




sde::dependency::add_main()
{
   log_entry "sde::dependency::add_main" "$@"

   local OPTION_AMALGAMATED='NO'
   local OPTION_CLEAN='NO'
   local OPTION_DIALECT=
   local OPTION_EMBEDDED='NO'
   local OPTION_ENHANCE='YES'     # enrich URL
   local OPTION_EXECUTABLE='NO'
   local OPTION_LATEST='NO'
   local OPTION_MARKS
   local OPTION_OPTIONAL='NO'
   local OPTION_PRIVATE='NO'
   local OPTION_SINGLEPHASE=
   local OPTION_STARTUP='DEFAULT'
   local OPTION_JSON='NO'

   local OPTION_ADDRESS
   local OPTION_BRANCH
   local OPTION_BRANCH_SET
   local OPTION_DOMAIN
   local OPTION_HOST
   local OPTION_NODETYPE
   local OPTION_FETCHOPTIONS
   local OPTION_CLIBMODE
   local OPTION_REPO
   local OPTION_TAG
   local OPTION_TAG_SET
   local OPTION_USER

   local OPTION_OPTIONS

   local argc

   argc=$#

   local domain
   local repo
   local domains

   #
   # grab options for mulle-sourcetree
   # interpret sde options
   #
   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::dependency::add_usage
         ;;

         --address)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to \"$1\""
            shift

            OPTION_ADDRESS="$1"
         ;;

         --branch)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to \"$1\""
            shift

            OPTION_BRANCH="$1"
            OPTION_BRANCH_SET='YES'
         ;;

         --clean)
            OPTION_CLEAN='YES'
         ;;

         -c|--c)
            OPTION_DIALECT='c'
         ;;

         --amalgamated)
            OPTION_AMALGAMATED='YES'
            OPTION_EMBEDDED='YES'
         ;;

         --embedded)
            OPTION_EMBEDDED='YES'
         ;;

         --executable)
            OPTION_EXECUTABLE='YES'
         ;;

         --domain)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to \"$1\""
            shift

            OPTION_DOMAIN="$1"
         ;;

         --host)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to \"$1\""
            shift

            OPTION_HOST="$1"
         ;;

         --repo)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to \"$1\""
            shift

            OPTION_REPO="$1"
         ;;

         --fetchoptions)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to \"$1\""
            shift

            OPTION_FETCHOPTIONS="$1"
         ;;

         --clibmode)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to \"$1\""
            shift

            case "$1" in
               copy|deep-copy|hardlink|symlink)
                  OPTION_CLIBMODE="$1"
               ;;

               *)
                  sde::dependency::add_usage "Unknown clib mode \"$1\""
               ;;
            esac
         ;;

         --json|--raw-json|--json-raw)
            OPTION_JSON='YES'
         ;;

         --tag)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to \"$1\""
            shift

            OPTION_TAG="$1"
            OPTION_TAG_SET='YES'
         ;;

         --user)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to \"$1\""
            shift

            OPTION_USER="$1"
         ;;

         --framework)
            r_comma_concat "${OPTION_MARKS}" "${DEPENDENCY_FRAMEWORKS_MARKS}"
            OPTION_MARKS="${RVAL}"
         ;;

         --header-less|--headerless)
            r_comma_concat "${OPTION_MARKS}" "no-header"
            OPTION_MARKS="${RVAL}"
         ;;

         --header-only|--headeronly)
            r_comma_concat "${OPTION_MARKS}" "no-link"
            OPTION_MARKS="${RVAL}"
         ;;

         --if-missing)
            r_concat "${OPTION_OPTIONS}" "--if-missing"
            OPTION_OPTIONS="${RVAL}"
         ;;

         --latest)
            OPTION_LATEST='YES'
         ;;

         --marks)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to \"$1\""
            shift

            r_comma_concat "${OPTION_MARKS}" "$1"
            OPTION_MARKS="${RVAL}"
         ;;

         --startup)
            OPTION_STARTUP='YES'
         ;;

         --multiphase|--no-singlephase)
            OPTION_SINGLEPHASE='NO'
         ;;

         --singlephase)
            OPTION_SINGLEPHASE='YES'
         ;;

         --mulle-c)
            OPTION_SINGLEPHASE='NO'
            OPTION_DIALECT='c'
         ;;

         --mulle-objc)
            OPTION_SINGLEPHASE='NO'
            OPTION_DIALECT='objc'
         ;;

         --git|--zip|--tar)
            OPTION_NODETYPE="${1:2}"
         ;;

         --nodetype|--scm)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to \"$1\""
            shift

            OPTION_NODETYPE="$1"
         ;;

         --objc|-m)
            OPTION_DIALECT='objc'
         ;;

         --optional)
            OPTION_OPTIONAL='YES'
         ;;

         --enhance)
            OPTION_ENHANCE='YES'
         ;;

         --plain)
            OPTION_ENHANCE='NO'
         ;;

         --private)
            OPTION_PRIVATE='YES'
         ;;

         --public)
            OPTION_PRIVATE='NO'
         ;;

         --url)
            fail "Can't have --url here. Specify the URL as the last argument"
         ;;

         --*)
            [ "$#" -eq 1 ] && sde::dependency::add_usage "Missing argument to domain \"$1\" (or unknown option)"

            domain="${1#--}"
            shift

            domains="${domains:-`rexekutor ${MULLE_DOMAIN:-mulle-domain} -s list `}"

            if find_line "${domains}" "${domain}"
            then
               OPTION_DOMAIN="${domain}"
               OPTION_USER="${1%/*}"
               case "$1" in
                  */*)
                     OPTION_REPO="${OPTION_REPO:-"${1##*/}"}"
                  ;;
               esac
            else
               # unknown domain, must be some other option
               r_concat "${OPTION_OPTIONS}" "--${domain} '$1'"
               OPTION_OPTIONS="${RVAL}"
            fi

            log_setting "OPTION_DOMAIN:   ${OPTION_DOMAIN}"
            log_setting "OPTION_USER:      ${OPTION_USER}"
            log_setting "OPTION_REPO:      ${OPTION_REPO}"
            log_setting "OPTION_OPTIONS:   ${OPTION_OPTIONS}"
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   local url="${1:-}"

   local nodetype
   local address
   local branch
   local tag
   # local domain
   local fetchoptions
   local raw_userinfo
   local originalurl

   if [ "${OPTION_JSON}" = 'YES' ]
   then
      sde::dependency::__parse_json
   else
      # huge else coming up
      if [ -z "${url}" ]
      then
         if [ -z "${OPTION_USER}" -o -z "${OPTION_REPO}" -o "${OPTION_DEMO}" ]
         then
            if [ -z "${OPTION_USER}" -a -z "${OPTION_REPO}" -a "${OPTION_DEMO}" ]
            then
               sde::dependency::add_usage "URL argument is missing ($*)"
            else
               sde::dependency::add_usage "URL argument is missing or incomplete options given"
            fi
         fi
      else
         shift
         [ "$#" -eq 0 ] || sde::dependency::add_usage "Superflous arguments \"$*\""
      fi

      local host
      local user

      originalurl="${url}"

      nodetype="${OPTION_NODETYPE}"
      tag="${OPTION_TAG}"
      branch="${OPTION_BRANCH}"
      address="${OPTION_ADDRESS}"
      fetchoptions="${OPTION_FETCHOPTIONS}"

      user="${OPTION_USER}"
      domain="${OPTION_DOMAIN}"
      host="${OPTION_HOST}"
      repo="${OPTION_REPO}"

      case "${originalurl}" in
         comment:*)
            scm="comment"
            url="${originalurl#*:}"
         ;;

         *:*)
            eval `rexekutor mulle-domain parse-url "${originalurl}"`

            # remap scm to nodetype, nodetype is misnomer through out this file
            # it should be scm
            # Don't override nodetype if it's already set for mulle organizations
            if [ -z "${nodetype}" ]
            then
               nodetype="${scm:-}"
            fi
         ;;
      esac

      local found_local

      #
      # Special case, if we just get a name, we check if this is a project
      # which is in MULLE_FETCH_SEARCH_PATH. If yes we pick its location and
      # use the name of the parent directory as the user.
      #
      if [ $argc -eq 1 ]  # but already consumed!
      then
         local directory

         log_debug "Single argument special case search of MULLE_FETCH_SEARCH_PATH"

         include "path"

         IFS=":"
         for directory in ${MULLE_FETCH_SEARCH_PATH}
         do
            r_filepath_concat "${directory}" "${originalurl}"
            if [ ! -d "${RVAL}" ]
            then
               continue
            fi

            log_verbose "Found local \"${RVAL}\", assume github tar project"
            found_local='YES'

            r_simplified_absolutepath "${directory}"
   #         r_dirname "${RVAL}"
            r_basename "${RVAL}"
            user="${RVAL}"

            nodetype="tar"
            domain="${domain:-github}"

            r_basename "${originalurl}"
            repo="${repo:-${RVAL}}"

            sde::dependency::r_compat_channel_tag "${user}/${repo}"
            tag="${RVAL}"
            break
         done
         IFS="${DEFAULT_IFS}"
      fi

      local skip_this

      if [ -z "${found_local}" -a "${OPTION_LATEST}" = 'YES' ]
      then
         if ! latest_url="`rexekutor mulle-domain resolve --latest "${url}" '*' `"
         then
            log_warning "Could not figure out latest tag for \"${url}\""
         else
            # re-evaluate to fill values
            eval `rexekutor mulle-domain parse-url "${latest_url}"`

            # remap scm to nodetype, nodetype is misnomer through out this file
            # it should be scm, here though nodetype must be available
            # Don't override nodetype if it's already set for mulle organizations
            if [ -z "${nodetype}" ]
            then
               nodetype="${scm}"
            fi
            domain="${domain:-github}"
         fi
      fi

      log_setting "address      : ${address}"
      log_setting "branch       : ${branch}"
      log_setting "domain       : ${domain}"
      log_setting "fetchoptions : ${fetchoptions}"
      log_setting "host         : ${host}"
      log_setting "nodetype     : ${nodetype}"
      log_setting "repo         : ${repo}"
   #   log_setting "scm          : ${scm}"
      log_setting "tag          : ${tag}"
      log_setting "url          : ${url}"
      log_setting "user         : ${user}"

      #
      # if domain is given, we compose from what's on the command line
      #
      case "${domain}" in
         "")
         ;;

         'generic')
            # keep URL as is
            url="${originalurl}"
         ;;

         *)
            case "${nodetype}" in
               'file')
                  url="${originalurl}"
               ;;

               *)
                  # Force mulle organizations to use tar with archive URLs
                  case "${user}" in
                     mulle-c|mulle-cc|mulle-gfx|mulle-objc|mulle-core|\
mulle-concurrent|MulleEOF|MulleWeb|MulleFoundation|MulleUI)
                        if [ "${nodetype}" = "clib" ]
                        then
                           # user explicitly requested clib, keep original URL
                           url="${originalurl}"
                        else
                           nodetype="tar"
                           if [ -z "${tag}" ]
                           then
                              sde::dependency::r_compat_channel_tag "${user}/${repo}"
                              tag="${RVAL}"
                           fi
                           url="https://github.com/${user}/${repo:-$url}/archive/\${MULLE_TAG}.tar.gz"
                        fi
                     ;;
                     *)
                        nodetype="${nodetype:-tar}"
                        url="`rexekutor "${MULLE_DOMAIN:-mulle-domain}" \
                                 ${MULLE_TECHNICAL_FLAGS} \
                                 ${MULLE_DOMAIN_FLAGS} \
                              compose-url \
                                 --user "${user}" \
                                 --tag "${tag}" \
                                 --repo "${repo:-$url}" \
                                 --scm "${nodetype}" \
                                 "${domain}" `" || exit 1
                     ;;
                  esac
               ;;
            esac
         ;;
      esac

      log_setting "url (now)    : ${url}"

      #
      # Lets mulle-domain guess us some of the stuff, if none were given
      #
      if [ -z "${tag}" -a -z "${branch}" ]
      then
         local guessed_scheme
         local guessed_domain
         local guessed_repo
         local guessed_user
         local guessed_branch
         local guessed_scm
         local guessed_tag

         eval "`rexekutor "${MULLE_DOMAIN:-mulle-domain}" \
               ${MULLE_TECHNICAL_FLAGS} \
               ${MULLE_DOMAIN_FLAGS} \
               -s \
             parse-url \
               --prefix "guessed_" \
               "${url}" `"

         if [ ! -z "${guessed_repo}" -a -z "${address}" ]
         then
            log_debug "Address guessed as \"${guessed_repo}\""
            address="${guessed_repo}"
         fi

         if [ ! -z "${guessed_scm}" -a -z "${scm}" ]
         then
            log_debug "Nodetype guessed as \"${guessed_scm}\""
            # Don't override nodetype for mulle organizations that should use tar
            case "${guessed_user}" in
               mulle-c|mulle-cc|mulle-gfx|mulle-objc|mulle-core|\
mulle-concurrent|MulleEOF|MulleWeb|MulleFoundation|MulleUI)
                  if [ "${nodetype}" = "tar" ]
                  then
                     log_debug "Preserving tar nodetype for mulle organization \"${guessed_user}\""
                     scm="${nodetype}"
                  else
                     scm="${guessed_scm}"
                  fi
               ;;
               *)
                  scm="${guessed_scm}"
               ;;
            esac
         fi

         if [ ! -z "${guessed_tag}" ]
         then
            log_debug "Tag guessed as \"${guessed_tag}\""
            tag="${guessed_tag}"
         else
            if [ ! -z "${guessed_branch}" ]
            then
               log_debug "Branch guessed as \"${guessed_branch}\""
               branch="${guessed_branch}"
            fi
         fi

         case "${guessed_user}" in
            mulle*)
               case "${scm}" in
                  tar|zip)
                     if [ -z "${tag}" ]
                     then
                        sde::dependency::r_compat_channel_tag "${guessed_user}/${guessed_repo}"
                        tag="${RVAL}"
                     fi
                  ;;
               esac
            ;;
         esac
      fi

      if [ -z "${nodetype}" ]
      then
         nodetype="`rexekutor "${MULLE_DOMAIN:-mulle-domain}" \
                                    ${MULLE_TECHNICAL_FLAGS} \
                                    ${MULLE_DOMAIN_FLAGS} \
                                 typeguess "${url}"`" || exit 1

         log_debug "Nodetype guessed as \"${nodetype}\""

         #
         # want to support just saying "add x" and it means a sister project in
         # the same directory. So we make it a fake git project that will get
         # symlinked.
         #
         if [ "${nodetype}" = "none" ]
         then
            nodetype="tar"  # nodetype none is only valid for libraries
            address="${originalurl}"
            tag="${latest:-latest}"
            url="https://github.com/${user:-${MULLE_USERNAME}}/${originalurl}/archive/${tag}.tar.gz"
            log_verbose "Adding this as a fake github project ${url} for symlink fetch"
         fi
      fi

      local marks

      marks="${DEPENDENCY_MARKS}"

      if [ "${OPTION_ENHANCE}" = 'YES' ]
      then
         case "${nodetype}" in
            'comment'|'error'|'local'|'symlink'|'file')
               # no embellishment here
            ;;

            'clib')
               sde::dependency::__enhance_url "${url}" \
                                              "${tag}" \
                                              "${branch}" \
                                              "${nodetype}" \
                                              "${address}" \
                                              "${marks}"

               #
               # Insert "@${MULLE_BRANCH:-*}" before the closing brace of the
               # wrapped url, e.g.
               #    ${PKG_URL:-clib:example/pkg}
               # becomes
               #    ${PKG_URL:-clib:example/pkg@${MULLE_BRANCH:-*}}
               #
               # Do NOT use the ${var/pat/repl} form here: the escaping rules
               # for backslashes in the replacement half differ between bash and
               # zsh, which leaks literal backslashes into the stored config
               # (e.g. "@$\{MULLE_BRANCH:-\*}"). Strip the trailing brace and
               # append a single-quoted literal suffix instead, which is
               # portable across both shells.
               #
               local _branch_suffix

               _branch_suffix='@${MULLE_BRANCH:-*}}'
               url="${_url%\}}${_branch_suffix}"
               if [ "${OPTION_BRANCH_SET}" != 'YES' ]
               then
                  branch="${_branch}"
               fi
               if [ "${OPTION_TAG_SET}" != 'YES' ]
               then
                  tag="${_tag}"
               fi
               nodetype="${_nodetype}"
               address="${_address}"
               if [ "${OPTION_AMALGAMATED}" = 'YES' -a \
                    -z "${OPTION_ADDRESS}" ]
               then
                  address="${PROJECT_SOURCE_DIR:-src}/${address}"
               fi
               if [ ! -z "${OPTION_CLIBMODE}" ]
               then
                  [ ! -z "${fetchoptions}" ] && \
                     fail "--clibmode cannot be combined with --fetchoptions"
                  fetchoptions="clibmode=${OPTION_CLIBMODE}"
               elif [ -z "${fetchoptions}" ]
               then
                  if [ "${OPTION_AMALGAMATED}" = 'YES' ]
                  then
                     fetchoptions='clibmode=copy'
                  else
                     fetchoptions='clibmode=hardlink'
                  fi
               fi
               # copied from an existing entry <ahem>
               marks="${_marks},no-clobber,no-share-shirk"
            ;;

            *)
               sde::dependency::__enhance_url "${url}" \
                                              "${tag}" \
                                              "${branch}" \
                                              "${nodetype}" \
                                              "${address}" \
                                              "${marks}"

               url="${_url}"
               if [ "${OPTION_BRANCH_SET}" != 'YES' ]
               then
                  branch="${_branch}"
               fi
               if [ "${OPTION_TAG_SET}" != 'YES' ]
               then
                  tag="${_tag}"
               fi
               nodetype="${_nodetype}"
               address="${_address}"
               marks="${_marks}"
            ;;
         esac
      fi
   fi

   sde::dependency::fail_if_vibecoding_symlink_nodetype "${nodetype}"

   local options

   options="${OPTION_OPTIONS}"
   log_setting "options      : ${options}"

   include "sde::library"

   sde::library::warn_stupid_name "${address}"

   # is a good idea for test though
   # if [ "${address}" = "${PROJECT_NAME}" ]
   # then
   #    fail "Adding your own project as a dependency is not a good idea"
   # fi

   if [ -z "${OPTION_DIALECT}" ]
   then
      # order is important here!
      case "${address##*/}" in
         *_*)
            log_info "C dependency assumed from name (if wrong use --objc )"
            OPTION_DIALECT='c'
         ;;

         [A-Z]*)
            log_info "Objective-C dependency assumed from name (if wrong use --c)"
            OPTION_DIALECT='objc'
         ;;

         *)
            log_info "C dependency assumed from name (if wrong use --objc )"
            OPTION_DIALECT='c'
         ;;
      esac
   fi

   #
   # singlephase might flip-flop around a bit in the marks, but that's not
   # a problem
   #
   case "${OPTION_DIALECT}" in
      'c')
         # prepend is better in this case
         r_comma_concat "${DEPENDENCY_C_MARKS}" "${marks}"
         marks="${RVAL}"

         case "${address##*/}" in
            mulle_*|Mulle*)
               r_comma_concat "${DEPENDENCY_C_MARKS}" "no-singlephase"
            ;;
         esac
      ;;

      'objc')
         # prepend is better in this case
         r_comma_concat "${DEPENDENCY_OBJC_MARKS}" "${marks}"
         marks="${RVAL}"
      ;;
   esac

   if [ "${nodetype}" = "clib" -a "${OPTION_EMBEDDED}" != 'YES' ]
   then
      log_warning "clib nodes are always embedded"
      OPTION_EMBEDDED='YES'
   fi

   #
   # force user selection
   #
   case "${OPTION_SINGLEPHASE}" in
      'NO')
         r_comma_concat "${marks}" "no-singlephase"
         marks="${RVAL}"
      ;;

      'YES')
         r_comma_concat "${marks}" "singlephase"
         marks="${RVAL}"
      ;;
   esac

   if [ "${OPTION_PRIVATE}" = 'YES' ]
   then
      r_comma_concat "${marks}" "no-public"
      marks="${RVAL}"
   fi

   if [ "${OPTION_OPTIONAL}" = 'YES' ]
   then
      r_comma_concat "${marks}" "no-require"
      marks="${RVAL}"
   fi

   if [ "${OPTION_EMBEDDED}" = 'YES' ]
   then
      r_comma_concat "${marks}" "${DEPENDENCY_EMBEDDED_MARKS}"
      marks="${RVAL}"
   fi

   if [ "${OPTION_AMALGAMATED}" = 'YES' ]
   then
      r_comma_concat "${marks}" "${DEPENDENCY_AMALGAMATED_MARKS}"
      marks="${RVAL}"
   fi

   if [ "${OPTION_EXECUTABLE}" = 'YES' ]
   then
      r_comma_concat "${marks}" "${DEPENDENCY_EXECUTABLE_MARKS}"
      marks="${RVAL}"
   fi

   if [ "${OPTION_STARTUP}" = 'DEFAULT' ]
   then
      case "${address}" in
         *Start[Uu]p|*-[Ss]tart[Uu]p)
            log_verbose "Determined \"${address}\" to be a startup library by name"
            OPTION_STARTUP='YES'
         ;;
      esac
   fi

   if [ "${OPTION_STARTUP}" = 'YES' ]
   then
      r_comma_concat "${marks}" "${DEPENDENCY_STARTUP_MARKS}"
      marks="${RVAL}"
   fi

   r_comma_concat "${marks}" "${OPTION_MARKS}"
   marks="${RVAL}"

   if [ ! -z "${nodetype}" ]
   then
      r_concat "${options}" "--nodetype '${nodetype}'"
      options="${RVAL}"
   fi

   if [ ! -z "${address}" ]
   then
      r_concat "${options}" "--address '${address}'"
      options="${RVAL}"
   fi

   case "${nodetype}" in
      'comment'|'error')
      ;;

      *)
         if [ ! -z "${branch}" ]
         then
            r_concat "${options}" "--branch '${branch}'"
            options="${RVAL}"
         fi
         if [ ! -z "${tag}" ]
         then
            r_concat "${options}" "--tag '${tag}'"
            options="${RVAL}"
         fi
            if [ ! -z "${marks}" ]
         then
            r_concat "${options}" "--marks '${marks}'"
            options="${RVAL}"
         fi
      ;;
   esac

   if [ ! -z "${fetchoptions}" ]
   then
      r_concat "${options}" "--fetchoptions '${fetchoptions}'"
      options="${RVAL}"
   fi

   if [ ! -z "${raw_userinfo}" ]
   then
      r_concat "${options}" "--raw-userinfo '${raw_userinfo}'"
      options="${RVAL}"
   fi

   if [ "${OPTION_CLEAN}" = 'YES' ]
   then
      rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                     --virtual-root \
                     "${MULLE_TECHNICAL_FLAGS}" \
                  clean --config
   fi

   if ! eval_rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                        --virtual-root \
                    "${MULLE_TECHNICAL_FLAGS}" \
                        add "${options}" "'${url}'"
   then
      return 1
   fi

   local dependency

   dependency="${address:-${originalurl}}"
   r_extensionless_basename "${dependency}"

   local name

   name="${address:-${RVAL}}"

   if [ "${OPTION_EMBEDDED}" = 'YES' ]
   then
      _log_info "${C_VERBOSE}After \`mulle-sde fetch\` check for boring embedded files with \`mulle-sde fetch\` and ignore them with:
${C_RESET_BOLD}   mulle-sde ignore <gitignore-like-pattern>"
   else
      _log_info "${C_VERBOSE}You can change the library search names with:
${C_RESET_BOLD}   mulle-sde dependency set ${name} aliases ${name#lib},${name#lib}2
${C_VERBOSE}You can change the header include with:
${C_RESET_BOLD}   mulle-sde dependency set ${name} include ${name#lib}/${name#lib}.h"

      case "${OPTION_DIALECT}" in
         c)
            if [ "${OPTION_PRIVATE}" = 'YES' ]
            then
               case "${MULLE_SOURCETREE_TO_C_PRIVATEINCLUDE_FILE}" in
                  'NONE'|'DISABLE')
                     _log_warning "MULLE_SOURCETREE_TO_C_PRIVATEINCLUDE_FILE is set to DISABLE.
${C_INFO}The library header of ${dependency} may not be available automatically.
To enable:
${C_RESET_BOLD}mulle-sde environment --global set MULLE_SOURCETREE_TO_C_PRIVATEINCLUDE_FILE ON"
                  ;;
               esac
            else
               case "${MULLE_SOURCETREE_TO_C_INCLUDE_FILE}" in
                  'NONE'|'DISABLE')
                     _log_warning "MULLE_SOURCETREE_TO_C_INCLUDE_FILE is set to DISABLE.
${C_INFO}The library header of ${dependency} may not be available automatically.
To enable:
${C_RESET_BOLD}mulle-sde environment --global set MULLE_SOURCETREE_TO_C_INCLUDE_FILE ON"
                  ;;
               esac
            fi
         ;;
      esac
   fi
}


sde::dependency::insert_main()
{
   log_entry "sde::dependency::insert_main" "$@"

   local arg
   local prev=""
   local found_address=""
   local last_positional=""

   for arg in "$@"
   do
      case "${prev}" in
         --address)
            found_address="${arg}"
         ;;
      esac
      case "${arg}" in
         -h|--help|help)
            sde::dependency::insert_usage
         ;;
         -*)
         ;;
         *)
            last_positional="${arg}"
         ;;
      esac
      prev="${arg}"
   done

   local name

   if [ -n "${found_address}" ]
   then
      name="${found_address}"
   else
      r_extensionless_basename "${last_positional}"
      name="${RVAL}"
   fi

   sde::dependency::add_main "$@"
   local rc=$?

   if [ $rc -eq 0 ] && [ -n "${name}" ]
   then
      exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                     --virtual-root \
                     ${MULLE_TECHNICAL_FLAGS} \
               move "${name}" top
   fi
   return $rc
}


sde::dependency::comment_usage()
{
   [ "$#" -ne 0 ] &&  log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency comment [options] <dep> <text>

   Add a comment above a dependency in the sourcetree.

Examples:
      ${MULLE_USAGE_NAME} dependency comment zlib "Windows specific libraries"
      ${MULLE_USAGE_NAME} dependency comment mulle-freetype "TODO: check if still needed"

Options:
   -h  : show this help
EOF
  exit 1
}


sde::dependency::comment_main()
{
   log_entry "sde::dependency::comment_main" "$@"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::dependency::comment_usage
         ;;

         -*)
            sde::dependency::comment_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   local dependency="$1"
   local text="$2"

   if [ -z "${dependency}" ]
   then
      sde::dependency::comment_usage "Missing dependency name"
   fi

   if [ -z "${text}" ]
   then
      sde::dependency::comment_usage "Missing comment text"
   fi

   exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                  --virtual-root \
                  ${MULLE_TECHNICAL_FLAGS} \
                  --silent-but-warn \
               add \
                  --nodetype comment \
                  "${text}" || return 1

   exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                  --virtual-root \
                  ${MULLE_TECHNICAL_FLAGS} \
                  --silent-but-warn \
               move \
                  "${text}" before "${dependency}" || return 1
}


sde::dependency::get_sourcetree_node_value()
{
   log_entry "sde::dependency::get_node_value" "$@"

   local address="$1"
   local key="$2"

   local escaped

   r_escaped_shell_string "${address}"
   escaped="${RVAL}"

   rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                           ${MULLE_TECHNICAL_FLAGS} \
                           ${MULLE_SOURCETREE_FLAGS:-} \
                  walk \
                     --lenient \
                     --qualifier 'MATCHES dependency' \
                     --verbatim \
                     '[ "${NODE_ADDRESS}" = "'${escaped}'" ] && printf "%s\n" "${'${key}'}"'
}


sde::dependency::source_dir_main()
{
   log_entry "sde::dependency::source_dir_main" "$@"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::dependency::source_dir_usage
         ;;

         -*)
            sde::dependency::source_dir_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   local address=$1

   [ -z "${address}" ] && sde::dependency::source_dir_usage "Missing argument"
   shift
   [ $# -ne 0 ]        && sde::dependency::source_dir_usage "Superflous arguments \"$*\""

   sde::dependency::get_sourcetree_node_value "${address}" NODE_FILENAME
}


sde::dependency::toc_main()
{
   log_entry "sde::dependency::toc_main" "$@"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::dependency::toc_usage
         ;;

         -*)
            sde::dependency::toc_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   local address=$1

   [ -z "${address}" ] && sde::dependency::toc_usage "Missing argument"
   shift
   [ $# -ne 0 ]        && sde::dependency::toc_usage "Superflous arguments \"$*\""

   local url
   local repo

   url="$(sde::dependency::get_sourcetree_node_value "${address}" NODE_EVALED_URL)"
   if [ ! -z "${url}" ]
   then
      local scheme domain host scm user branch tag
      local remote

      eval "`rexekutor mulle-domain -s parse-url "${url}"`"
   else
      repo="${address}"
   fi


   if [ -z "${repo}" ]
   then
      fail "Unknown dependency \"${address}\""
   fi


   local dependency_dir

   dependency_dir="$(rexekutor mulle-sde ${MULLE_TECHNICAL_FLAGS} dependency-dir)"

   log_setting "url            : ${url}"
   log_setting "repo           : ${repo}"
   log_setting "dependency_dir : ${dependency_dir}"

   local subdir
   # Shitty code
   local searchpath=':Release:Debug:RelDebug'

   .foreachpath subdir in ${searchpath}
   .do
      log_setting "subdir         : ${dependency_dir}"

      r_filepath_concat "${dependency_dir}" "${subdir}" 'share' "${repo}" 'dox' 'TOC.md'
      log_setting "TOC path       : ${RVAL}"
      if exekutor cat "${RVAL}" 2> /dev/null
      then
         .break
      fi

      r_filepath_concat "${dependency_dir}" "${subdir}" 'share' "${repo}" 'TOC.md'
      log_setting "TOC path       : ${RVAL}"
      if exekutor cat "${RVAL}" 2> /dev/null
      then
         .break
      fi
   .done
}

sde::dependency::contains_numeric_arguments()
{
   log_entry "sde::dependency::contains_numeric_arguments" "$@"

   while [ $# -ne 0 ]
   do
      case "$1" in
         [0-9]*)
            return 0
         ;;
      esac
      shift
   done
   return 1
}


# ------------------------------------------------------------
# find-symbol.sh
#   Search C/Objective-C headers for a symbol (macro, var, func,
#   or Obj-C method).
#
# Usage:
#   ./find-symbol.sh <symbol> [path]
#   <symbol>  – the identifier you are looking for (case-sensitive)
#   [path]    – optional root directory (default: current dir)
#
# Example:
#   ./find-symbol.sh myFunction src/
# ------------------------------------------------------------
sde::dependency::r_find_symbol()
{
   log_entry "sde::dependency::r_find_symbol" "$@"
   local dir="$1"
   local symbol="$2"
   local follow="${3:-}"

   # Escape for regex
   local SYM_REGEX=$(printf '%s' "$symbol" | sed 's/[][\.|$(){}?+*^]/\\&/g')

   # Patterns ----------------------------------------------------
   # 1) Macro definition
   local MACRO_PAT="^[ \t]*#define[ \t]+${SYM_REGEX}[ \t]*(\(|[^)]|$)"
   # 2) Global variable / extern (your strict rule)
   local VAR_PAT="^[ \t]*(const[ \t]+)?((struct|union|enum)[ \t]+)?[A-Za-z_][A-Za-z0-9_]*[ \t]*\*+[ \t]*${SYM_REGEX}\b([ \t]*\[.*\])?[ \t]*;"
   # 3) C function prototype – '(' at end of line
   local FUNC_PAT="^[ \t]*[^#;{}]*\b${SYM_REGEX}\b[ \t]*\("
   # 4) Obj-C method (class or instance)
   local OBJC_PAT="^[ \t]*[-+][ \t]*\([^)]*\)[ \t]*${SYM_REGEX}\b"

   # Combine all patterns (grep -E extended regex)
   local ALL_PAT="${MACRO_PAT}|${VAR_PAT}|${FUNC_PAT}|${OBJC_PAT}"

   log_debug "ALL_PAT=\"$(printf %q "${ALL_PAT}")\""

   local match
   local file

   # Find only header files
   while IFS= read -r file
   do
       # ---- NEW PIPELINE -------------------------------------------------
       # 1. cat the file
       # 2. awk removes /* … */, // … and lone * lines
       # 3. grep the symbol patterns (with line numbers, file name, colour)
       match=$(cat "$file" |
               awk '
                   # skip /* … */ (anywhere) and // … (anywhere)
                   /^\s*\/\*/ || /\*\// || /^\s*\/\// { next }
                   # skip middle-of-block-comment lines that are just *
                   /^\s*\*\s*$/ { next }
                   { print }
               ' |
               grep -E -n -H "$ALL_PAT")
       # ------------------------------------------------------------------

       if [[ -n "$match" ]]; then
           RVAL="${file}"
           return 0
       fi
   done < <(rexekutor find ${follow} "$dir" -type f \( -name "*.h" \) -print)

   RVAL=
   return 1
}


sde::dependency::find_main()
{
   log_entry "sde::dependency::source_dir_main" "$@"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::dependency::find_usage
         ;;

         -*)
            sde::dependency::find_usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done


   [ $# -eq 0 ] && sde::dependency::find_usage "Missing type argument"

   local type=$1

   shift

   [ $# -eq 0 ] && sde::dependency::find_usage "Missing name argument"

   local name=$1

   shift

   [ $# -ne 0 ] && sde::dependency::find_usage "Superflous arguments $*"

   [ -z "${MULLE_SOURCETREE_STASH_DIR}" ] && _internal_fail "MULLE_SOURCETREE_STASH_DIR empty ?"

   local dependency_dir
   dependency_dir="${MULLE_CRAFT_DEPENDENCY_UNQUALIFIED_DIR:-${MULLE_CRAFT_DEPENDENCY_DIR:-${DEPENDENCY_DIR}}}"
   [ -z "${dependency_dir}" ] && _internal_fail "dependency directory empty ?"

   if [ ! -d "${dependency_dir}" ]
   then
      rexekutor mulle-sde ${MULLE_TECHNICAL_FLAGS} craft
   fi

   if [ ! -d "${dependency_dir}" ]
   then
      fail "Need to craft dependencies, to list available headers"
   fi

   (
      eval `mulle-platform env`

      # local suffixes
      # local prefixes
      local follow
      local paths

      case "${type}" in
         'a'|'api'|'s'|'symbol')
            prefixes=
            suffixes=".h"
            paths="`rexekutor "${MULLE_CRAFT:-mulle-craft}" \
                              ${MULLE_TECHNICAL_FLAGS} \
                              --dependency-dir "${dependency_dir}" \
                           searchpath \
                              --no-addiction \
                              --configurations "Debug:Release" \
                              header`"
         ;;

#         'h'|'header')
#            follow=-L
#            prefixes=
#            suffixes=".h"
#            paths="${MULLE_SOURCETREE_STASH_DIR}"
#         ;;
#
#         's'|'source')
#            paths="${MULLE_SOURCETREE_STASH_DIR}"
#         ;;

         'l'|'library')
            # prefixes="${MULLE_PLATFORM_LIBRARY_PREFIX}"
            # suffixes="${MULLE_PLATFORM_LIBRARY_SUFFIX_STATIC}:${MULLE_PLATFORM_LIBRARY_SUFFIX_DYNAMIC}"
            paths="`rexekutor "${MULLE_CRAFT:-mulle-craft}" \
                              ${MULLE_TECHNICAL_FLAGS} \
                              --dependency-dir "${dependency_dir}" \
                           searchpath \
                              --no-addiction \
                              --configurations "Debug:Release" \
                              library`"
         ;;

         *)
            sde::dependency::find_usage "Unknown type \"${type}\""
         ;;
      esac


      local dir
      local abs_dir

      .foreachpath dir in ${paths}
      .do
         r_absolutepath "${dir}"
         abs_dir="${RVAL}"

         if [ ! -d "${abs_dir}" ]
         then
            .continue
         fi

         case "${type}" in
            's'|'symbol')
               sde::dependency::r_find_symbol  "${abs_dir}" "${name}" ${follow}
               found="${RVAL}"
            ;;

            *)
               found="$(rexekutor find ${follow} "${abs_dir}" -name "${name}" -print 2> /dev/null)"
            ;;
         esac

         if [ ! -z "${found}" ]
         then
            printf "%s\n" "${found}"
            return
         fi
      .done

      log_warning "Nothing found"
   )
}


sde::dependency::r_product_searchpath()
{
   log_entry "sde::dependency::r_product_searchpath" "$@"

   local type="$1"
   local dependency_dir

   dependency_dir="${MULLE_CRAFT_DEPENDENCY_UNQUALIFIED_DIR:-${MULLE_CRAFT_DEPENDENCY_DIR:-${DEPENDENCY_DIR}}}"
   [ -z "${dependency_dir}" ] && return 1

   RVAL="`rexekutor "${MULLE_CRAFT:-mulle-craft}" \
                     ${MULLE_TECHNICAL_FLAGS} \
                     --dependency-dir "${dependency_dir}" \
                  searchpath \
                     --no-addiction \
                     --if-exists \
                     --configurations "Debug:Release" \
                     "${type}"`"
   [ -n "${RVAL}" ]
}


sde::dependency::headers_main()
{

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::dependency::headers_usage
         ;;

         *)
            break
         ;;
      esac

      shift
   done


   local type=$1
   local dependency_dir

   log_entry "sde::dependency::headers_main" "$@"

   dependency_dir="${MULLE_CRAFT_DEPENDENCY_UNQUALIFIED_DIR:-${MULLE_CRAFT_DEPENDENCY_DIR:-${DEPENDENCY_DIR}}}"
   if [ ! -d "${dependency_dir}" ]
   then
      rexekutor mulle-sde ${MULLE_TECHNICAL_FLAGS} craft
   fi

   if [ ! -d "${dependency_dir}" ]
   then
      fail "Need to craft dependencies, to list available headers"
   fi

   local directories

   directories=""
   if sde::dependency::r_product_searchpath header
   then
      directories="${RVAL}"
   fi

   if [ -z "${directories}" ]
   then
      log_warning "Apparently there are no headers available, recraft dependencies ?"
      return
   fi

   # Note: the exclude pattern must be double-quoted ("'*.cmake'") so that it
   # survives eval_rexekutor as a quoted literal and reaches `tree` verbatim.
   # Writing it as '*.cmake' lets eval glob-expand it, which aborts with
   # "no matches found" under zsh (and bash via mulle-bashfunctions options)
   # when no *.cmake file happens to exist in the current directory.
   eval_rexekutor tree -I "'*.cmake'" --prune --noreport "${directories}" "$@"
}


sde::dependency::libraries_main()
{
   log_entry "sde::dependency::libraries_main" "$@"

   local dependency_dir
   dependency_dir="${MULLE_CRAFT_DEPENDENCY_UNQUALIFIED_DIR:-${MULLE_CRAFT_DEPENDENCY_DIR:-${DEPENDENCY_DIR}}}"

   if [ ! -d "${dependency_dir}" ]
   then
      fail "Need to build dependencies, to list linkable libraries"
   fi

   local directories

   directories=""
   if sde::dependency::r_product_searchpath library
   then
      directories="${RVAL}"
   fi

   if [ -z "${directories}" ]
   then
      log_warning "Apparently there are no libraries available, recraft dependencies ?"
      return
   fi

   # See the note in sde::dependency::headers_main: double-quote the exclude
   # pattern so eval_rexekutor passes it to `tree` literally instead of
   # glob-expanding it.
   eval_rexekutor tree -I "'*.cmake'" --prune --noreport "${directories}"
}


sde::dependency::binaries_main()
{
   log_entry "sde::dependency::binaries_main" "$@"

   local dependency_dir
   dependency_dir="${MULLE_CRAFT_DEPENDENCY_UNQUALIFIED_DIR:-${MULLE_CRAFT_DEPENDENCY_DIR:-${DEPENDENCY_DIR}}}"

   if [ ! -d "${dependency_dir}" ]
   then
      fail "Need to build dependencies, to list binaries"
   fi

   local directories

   directories=""
   if sde::dependency::r_product_searchpath binary
   then
      directories="${RVAL}"
   fi

   if [ -z "${directories}" ]
   then
      log_warning "Apparently there are no binaries available"
      return
   fi

   eval_rexekutor tree --prune --noreport "${directories}"
}


sde::dependency::r_qualified_dependency_subdir_searchpath()
{
   log_entry "sde::dependency::r_qualified_dependency_subdir_searchpath" "$@"

   local subdir="$1"
   local dependency_dir
   local configurations
   local configuration
   local qualified_dir
   local directory
   local directories

   dependency_dir="${MULLE_CRAFT_DEPENDENCY_UNQUALIFIED_DIR:-${MULLE_CRAFT_DEPENDENCY_DIR:-${DEPENDENCY_DIR}}}"
   [ -z "${dependency_dir}" ] && return 1

   configurations="${MULLE_CRAFT_CONFIGURATIONS:-Debug:Release}"

   .foreachpath configuration in ${configurations}
   .do
      qualified_dir="`rexekutor "${MULLE_CRAFT:-mulle-craft}" \
                                ${MULLE_TECHNICAL_FLAGS} \
                                --dependency-dir "${dependency_dir}" \
                                --configuration "${configuration}" \
                             dependency-dir 2>/dev/null`"
      [ -z "${qualified_dir}" ] && .continue

      r_filepath_concat "${qualified_dir}" "${subdir}"
      directory="${RVAL}"

      if [ -d "${directory}" ]
      then
         r_concat "${directories}" "'${directory}'"
         directories="${RVAL}"
      fi
   .done

   RVAL="${directories}"
   [ -n "${RVAL}" ]
}


sde::dependency::etcs_main()
{
   log_entry "sde::dependency::etcs_main" "$@"

   local dependency_dir
   dependency_dir="${MULLE_CRAFT_DEPENDENCY_UNQUALIFIED_DIR:-${MULLE_CRAFT_DEPENDENCY_DIR:-${DEPENDENCY_DIR}}}"
   if [ ! -d "${dependency_dir}" ]
   then
      fail "Need to build dependencies, to list etc files"
   fi

   local directories

   directories=""
   if sde::dependency::r_qualified_dependency_subdir_searchpath etc
   then
      directories="${RVAL}"
   fi

   if [ -z "${directories}" ]
   then
      log_warning "Apparently there are no etc files"
      return
   fi

   eval_rexekutor tree --prune --noreport "${directories}"
}


sde::dependency::shares_main()
{
   log_entry "sde::dependency::shares_main" "$@"

   local dependency_dir
   dependency_dir="${MULLE_CRAFT_DEPENDENCY_UNQUALIFIED_DIR:-${MULLE_CRAFT_DEPENDENCY_DIR:-${DEPENDENCY_DIR}}}"
   if [ ! -d "${dependency_dir}" ]
   then
      fail "Need to build dependencies, to list share files"
   fi

   local directories

   directories=""
   if sde::dependency::r_qualified_dependency_subdir_searchpath share
   then
      directories="${RVAL}"
   fi

   if [ -z "${directories}" ]
   then
      log_warning "Apparently there are no share files"
      return
   fi

   eval_rexekutor tree --prune --noreport "${directories}"
}


sde::dependency::downloads_main()
{
   log_entry "sde::dependency::downloads_main" "$@"

   if [ ! -d "${MULLE_SOURCETREE_STASH_DIR:-stash}" ]
   then
      fail "Need to fetch dependencies, to list stashed files"
   fi

   if [ ! -d "${MULLE_SOURCETREE_STASH_DIR:-stash}" ]
   then
      log_warning "Apparently there are no share files"
      return
   fi

   eval_rexekutor tree --noreport "${MULLE_SOURCETREE_STASH_DIR:-stash}"
}


sde::dependency::stashes_main()
{
   sde::dependency::downloads_main "$@"
}


sde::dependency:reflect_on_demand()
{
   if [ "${MULLE_VIBECODING}" = 'YES' ]
   then
      include "sde::reflect"

      sde::reflect::main
   fi
}


sde::dependency::doctor_usage()
{
   [ "$#" -ne 0 ] &&  log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} dependency doctor [options] [-- <walk options>]

   Diagnose the sourcetree for duplicate and superfluous dependencies.

   The doctor walks the complete sourcetree, including the sourcetrees of
   the dependencies. When the walk finds dependencies that are not fetched
   yet, it fetches them and walks again, so that the diagnosis is
   authoritative. It reports:

      * direct dependencies that are also inherited from another dependency
        (the direct entry is usually superfluous). An embedded or header-only
        dependency (marked no-actual-build or no-actual-link) is exempt,
        because declaring it directly is what embeds it.
      * inherited dependencies that different parents define differently.
        A definition that is excluded on this platform (only-platform-* /
        no-platform-*) is not part of the diagnosis, and a clib URL whose
        @version is already selected by the branch is not a difference.
      * duplicate direct entries
      * a direct dependency order that breaks a build rule: mulle-objc-tools
        is the ObjC compiler and must be the last dependency (only
        mulle-testallocator may follow it), a project must not use more than
        one "*-startup" library, that library must come before
        mulle-objc-tools, and mulle-testallocator must be the very last
        dependency
      * UUIDs that are used by more than one nodeline. A UUID is supposed to
        be unique, otherwise `mulle-sourcetree remove` and the merge of the
        share and etc configurations act on the wrong node.
      * duplicate library names where a no-share-shirk amalgamation does not
        come first (it must come first, or the wrong library may be linked)
      * dependencies that an amalgamation squats. Sourcetree never fetches
        those, because the amalgamation provides them, but the consumer must
        alias the amalgamation or its generated build will look for a
        standalone library that does not exist.

   A project without dependencies (or without a sourcetree at all) has
   nothing to fetch and is diagnosed as-is. A dependency that is excluded on
   this platform (such as dlfcn-win32 on Linux) is never fetched, so it is
   not mistaken for an unfetched dependency. A dependency that is squatted
   by an amalgamation is not unfetched either: fetching it would not change
   anything.

   If dependencies could not be fetched, the doctor says so and does not
   claim a clean bill of health, because the diagnosis would be incomplete.

   The doctor is read-only with respect to the sourcetree, unless a fix
   option is given. The fix options only ever touch the local sourcetree,
   never the sourcetrees of dependencies.

Options:
   --strict      : exit with a non-zero status if any issue is found
   --fix-uuid    : give duplicate UUIDs in the local sourcetree a fresh UUID,
                   then report what is left. Exits non-zero if issues remain
   --no-fetch    : do not fetch missing dependencies (the diagnosis may then
                   be incomplete)
   --no-tips     : do not print the tips (tips only appear in vibecoding mode
                   and only when issues were found)
   --no-uuid     : do not print UUIDs in the report
   -h            : show this help

   Anything after -- is passed to \`mulle-sourcetree walk\`.

Examples:
   ${MULLE_USAGE_NAME} dependency doctor
   ${MULLE_USAGE_NAME} dependency doctor --strict
   ${MULLE_USAGE_NAME} dependency doctor --fix-uuid
   ${MULLE_USAGE_NAME} dependency doctor --no-fetch
   ${MULLE_USAGE_NAME} dependency doctor -- --configuration Release
EOF
   exit 1
}


#
#   Remove the walk output.
#
sde::dependency::doctor_remove_walk_files()
{
   remove_file_if_present "$1"
}


#
#   Walk the sourcetree for the doctor and write the tab-separated node
#   records to <tmpfile>. Extra arguments are passed through to
#   `mulle-sourcetree walk` (from the user's `-- ...`).
#
#   The walk deliberately disables `mulle-sourcetree`'s nodeline dedupe: a
#   nodeline that is listed twice (or copied from one sourcetree into another)
#   must be seen twice to diagnose a duplicate UUID. Deduplicating here would
#   hide exactly the duplicates the doctor is looking for. The records are
#   deduplicated again in the analysis, so the rest of the diagnosis is
#   unchanged.
#
#   Without a guard `--no-dedupe` explodes combinatorially, because the same
#   sourcetree is re-entered along every path that leads to it. The
#   will-descend callback therefore remembers the sourcetrees it has already
#   entered and refuses to enter one twice. A sourcetree config that lists its
#   own node is stopped the same way; the node itself is still visited (and
#   therefore reported), only the descent into its own subtree is stopped.
#
sde::dependency::doctor_walk()
{
   log_entry "sde::dependency::doctor_walk" "$@"

   local tmpfile="$1"

   shift

   local callback
   local will_descend_callback

   #
   # Field 15 is the complete nodeline and field 16 is the config file the
   # walk actually read. Both come from mulle-sourcetree, so the doctor never
   # parses a config file itself and automatically follows the same
   # "etc supplants share" resolution as every other sourcetree command.
   #
   callback='printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" "${WALK_LEVEL}" "${WALK_PARENT}" "${NODE_ADDRESS}" "${NODE_UUID}" "${WALK_DATASOURCE}" "${NODE_FILENAME}" "${NODE_EVALED_NODETYPE:-${NODE_TYPE}}" "${NODE_EVALED_URL:-${NODE_URL}}" "${NODE_EVALED_TAG:-${NODE_TAG}}" "${NODE_EVALED_BRANCH:-${NODE_BRANCH}}" "${NODE_EVALED_FETCHOPTIONS:-${NODE_FETCHOPTIONS}}" "${NODE_MARKS}" "${NODE_RAW_USERINFO}" "$([ -e "${NODE_FILENAME}" ] && echo 1 || echo 0)" "${WALK_NODE}" "${SOURCETREE_CONFIG_DIR}/${SOURCETREE_CONFIG_NAME}"'

   will_descend_callback='sde_dependency_doctor_will_descend() {
   local datasource

   if [ "${_address}" = "${WALK_PARENT}" ]
   then
      return 1
   fi

   datasource="${1%/}"
   [ -z "${datasource}" ] && datasource="/"

   case "${SDE_DOCTOR_DESCENDED}" in
      *"|${datasource}|"*)
         return 1
      ;;
   esac

   SDE_DOCTOR_DESCENDED="${SDE_DOCTOR_DESCENDED}|${datasource}|"
   return 0
}'

   "${MULLE_SOURCETREE:-mulle-sourcetree}" \
      --virtual-root \
      ${MULLE_TECHNICAL_FLAGS} \
      --silent-but-warn \
      walk \
         --no-dedupe \
         --pre-order \
         --no-bequeath \
         --walk-config \
         --no-comments \
         --no-callback-trace \
         --lenient \
         --eval-node \
         --declare-function "${will_descend_callback}" \
         --will-descend-callback sde_dependency_doctor_will_descend \
         "$@" \
         "${callback}" \
      > "${tmpfile}"
}


#
#   Emit awk helper functions (to be prepended to an awk program) that decide
#   whether a sourcetree node would be fetched on the platforms this project
#   cares about. This mirrors `sourcetree::marks::r_enable` and
#   `sourcetree::action::r_is_fetchable`, so that the doctor does not mistake a
#   dependency that is excluded on this platform (say `dlfcn-win32` on Linux,
#   which carries `only-platform-mingw,only-platform-windows`) for one that
#   simply was not fetched.
#
#   Expects the awk variables `uname` (the host OS) and `platforms` (the colon
#   separated cross-compile platform list).
#
sde::dependency::doctor_awk_marks_functions()
{
   cat <<'EOF'
      function doctor_mark_contain(marks, mark,   n, a, i)
      {
         n = split(marks, a, ",")
         for (i = 1; i <= n; i++)
            if (a[i] == mark)
               return 1
         return 0
      }

      function doctor_mark_enable(marks, key,   prefix, n, a, i)
      {
         if (doctor_mark_contain(marks, "only-" key))
            return 1
         if (doctor_mark_contain(marks, "no-" key))
            return 0

         prefix = key
         sub(/-[^-]*$/, "", prefix)

         n = split(marks, a, ",")
         for (i = 1; i <= n; i++)
            if (a[i] ~ ("^only-" prefix "-"))
               return 0
         return 1
      }

      function doctor_mark_disabled_multi(marks, keys,   n, a, i)
      {
         n = split(keys, a, " ")
         for (i = 1; i <= n; i++)
            if (!doctor_mark_enable(marks, a[i]))
               return 1
         return 0
      }

      #
      # A node is part of this platform's dependency graph when its
      # platform-* marks enable it. This mirrors the ENABLES platform-<uname>
      # clause that mulle-craft uses to build the craftorder, and is broader
      # than doctor_is_fetchable (a no-fetch node is still part of the graph).
      # A node excluded here (only-platform-mingw, only-platform-windows on
      # Linux, say) must not take part in the diagnosis at all.
      #
      function doctor_is_platform_enabled(marks)
      {
         return doctor_mark_enable(marks, "platform-" uname)
      }

      function doctor_is_fetchable(marks,   n, a, i, p)
      {
         if (!doctor_mark_enable(marks, "fetch"))
            return 0

         if (doctor_mark_disabled_multi(marks, "platform-" uname " fetch-platform-" uname))
         {
            n = split(platforms, a, ":")
            for (i = 1; i <= n; i++)
            {
               p = a[i]
               if (p == "")
                  continue
               if (doctor_mark_contain(marks, "only-platform-" p))
                  return 1
               if (doctor_mark_contain(marks, "only-fetch-platform-" p))
                  return 1
               if (!doctor_mark_disabled_multi(marks, "platform-" p " fetch-platform-" p))
                  return 1
            }
            return 0
         }
         return 1
      }
EOF
}


#
#   Print the dependencies the walk found but could not descend into, one
#   "address<TAB>parent" line per dependency, deduplicated by address. Those
#   are exactly the nodes a fetch could still provide. A self-referential or
#   `no-dependency` node is ignored, as is a `none` nodetype, because none of
#   them need a stash. A node that is excluded on this platform (and therefore
#   never fetched) is ignored too.
#
#   A dependency whose share space is squatted by a `no-share-shirk`
#   amalgamation is not missing: sourcetree deliberately never fetches it,
#   because the amalgamation provides it. Fetching could not change anything,
#   so it is not reported here.
#
#   Returns 0 if there is at least one such dependency, 1 otherwise.
#
sde::dependency::unfetched_dependencies()
{
   log_entry "sde::dependency::unfetched_dependencies" "$@"

   local tmpfile="$1"

   local platforms
   platforms="${MULLE_SOURCETREE_PLATFORMS:-${MULLE_CRAFT_PLATFORMS}}"

   awk -F '\t' \
      -v uname="${MULLE_UNAME}" \
      -v platforms="${platforms}" \
      "$(sde::dependency::doctor_awk_marks_functions)"'
      {
         n = ++total
         rec_level[n] = $1
         rec_parent[n] = $2
         rec_address[n] = $3
         rec_nodetype[n] = $7
         rec_marks[n] = $12
         rec_exists[n] = $14

         name = $3
         sub(/.*\//, "", name)
         rec_name[n] = name
      }

      END {
         #
         # A no-share-shirk node squats the share space that is named after
         # its basename. Any other node with that name is therefore never
         # fetched, it is provided by the amalgamation instead.
         #
         for (i = 1; i <= total; i++)
         {
            if (rec_nodetype[i] == "" || rec_nodetype[i] == "none")
               continue
            if (rec_marks[i] !~ /(^|,)no-share-shirk(,|$)/)
               continue
            if (rec_exists[i] != "1")
               continue
            if (!doctor_is_platform_enabled(rec_marks[i]))
               continue
            if (!(rec_name[i] in squatted))
               squatted[rec_name[i]] = i
         }

         for (i = 1; i <= total; i++)
         {
            if (rec_nodetype[i] == "" || rec_nodetype[i] == "none")
               continue
            if (rec_marks[i] ~ /(^|,)no-dependency(,|$)/)
               continue
            if (rec_address[i] == rec_parent[i])
               continue
            if (rec_exists[i] == "1")
               continue
            if (!doctor_is_fetchable(rec_marks[i]))
               continue
            if (rec_name[i] in squatted)
               continue
            if (!(rec_address[i] in seen))
            {
               seen[rec_address[i]] = 1
               print rec_address[i] "\t" rec_parent[i]
               found = 1
            }
         }
         exit(found ? 0 : 1)
      }
   ' "${tmpfile}"
}


sde::dependency::has_unfetched_dependencies()
{
   log_entry "sde::dependency::has_unfetched_dependencies" "$@"

   sde::dependency::unfetched_dependencies "$@" > /dev/null
}


#
#   Apply the fix directives that the analysis wrote, one per line, as
#   "<command><TAB><argument><TAB><description>". Only the local sourcetree is
#   ever touched: the analysis emits no directive for a nodeline that lives in
#   the sourcetree of a dependency.
#
sde::dependency::doctor_fix()
{
   log_entry "sde::dependency::doctor_fix" "$@"

   local fixfile="$1"

   local command
   local argument
   local description
   local rc

   rc=0

   while IFS="	" read -r command argument description
   do
      case "${command}" in
         remove|reuuid)
            printf '   %s\n' "${description}"

            if ! exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                           --virtual-root \
                           ${MULLE_TECHNICAL_FLAGS} \
                           "${command}" "${argument}"
            then
               log_warning "Could not ${command} \"${argument}\""
               rc=1
            fi
         ;;

         "")
            # empty line
         ;;

         *)
            log_warning "Unknown fix command \"${command}\""
            rc=1
         ;;
      esac
   done < "${fixfile}"

   return $rc
}


sde::dependency::doctor_main()
{
   log_entry "sde::dependency::doctor_main" "$@"

   local OPTION_FETCH='YES'
   local OPTION_FIX_UUID='NO'
   local OPTION_NO_TIPS='NO'
   local OPTION_NO_UUID='NO'
   local OPTION_STRICT='NO'
   local WALK_ARGS

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::dependency::doctor_usage
         ;;

         --strict)
            OPTION_STRICT='YES'
         ;;

         --fix-uuid)
            OPTION_FIX_UUID='YES'
         ;;

         --no-fetch)
            OPTION_FETCH='NO'
         ;;

         --no-tips)
            OPTION_NO_TIPS='YES'
         ;;

         --no-uuid)
            OPTION_NO_UUID='YES'
         ;;

         --)
            shift
            WALK_ARGS="$*"
            break
         ;;

         -*)
            sde::dependency::doctor_usage "Unknown option \"$1\""
         ;;

         *)
            sde::dependency::doctor_usage "Superfluous argument \"$1\""
         ;;
      esac

      shift
   done

   local analysis
   local fetch_rc
   local rc
   local show_uuid
   local tmpfile
   local unfetched
   local address
   local parent

   show_uuid='1'
   if [ "${OPTION_NO_UUID}" = 'YES' ]
   then
      show_uuid='0'
   fi

   r_make_tmp_file "mulle-sde-dependency-doctor" || return 1
   tmpfile="${RVAL}"

   log_info "Walking the complete sourcetree, including the sourcetrees of fetched dependencies,"
   log_info "to diagnose duplicate and conflicting dependencies. This can take a while"

   sde::dependency::doctor_walk "${tmpfile}" ${WALK_ARGS}
   rc=$?

   if [ $rc -ne 0 ]
   then
      sde::dependency::doctor_remove_walk_files "${tmpfile}"
      return $rc
   fi

   #
   # Fetch missing dependencies, so that the walk can descend into their
   # sourcetrees and the diagnosis is authoritative. Only fetch when the walk
   # actually found a dependency that is not there yet: for an absent or empty
   # sourcetree there is nothing to fetch, and fetching would only produce
   # noise (or, worse, an error). Run the fetch in a subshell, so that a
   # failing fetch (offline, bad URL) does not abort the doctor: the unfetched
   # dependencies are reported below instead.
   #
   if [ "${OPTION_FETCH}" = 'YES' -a "${MULLE_FLAG_EXEKUTOR_DRY_RUN:-}" != 'YES' ]
   then
      if sde::dependency::has_unfetched_dependencies "${tmpfile}"
      then
         unfetched="`sde::dependency::unfetched_dependencies "${tmpfile}"`"

         if [ "${MULLE_SDE_FETCH:-}" = 'NO' ]
         then
            log_verbose "Fetching is disabled by environment MULLE_SDE_FETCH"
         else
            include "sde::fetch"

            log_info "The walk cannot descend into dependencies that are not fetched yet:"

            while IFS="	" read -r address parent
            do
               if [ "${parent}" = "." ]
               then
                  log_info "   ${address} (from the project)"
               else
                  log_info "   ${address} (from \"${parent}\")"
               fi
            done <<< "${unfetched}"

            log_info "Dependencies are missing, fetching them first so their sourcetrees can be diagnosed too"

            fetch_rc=0
            ( sde::fetch::main --quick-check --no-reflect ) || fetch_rc=$?

            if [ ${fetch_rc} -ne 0 ]
            then
               log_warning "Could not fetch all dependencies; the diagnosis may be incomplete"
            fi

            #
            # Walk again, now that the dependencies are (hopefully) present.
            #
            log_info "Walking the complete sourcetree again, now with the fetched dependencies"

            sde::dependency::doctor_walk "${tmpfile}" ${WALK_ARGS}
            rc=$?

            if [ $rc -ne 0 ]
            then
               sde::dependency::doctor_remove_walk_files "${tmpfile}"
               return $rc
            fi
         fi
      fi
   fi

   printf '%s\n' "mulle-sde dependency doctor"

   local platforms

   platforms="${MULLE_SOURCETREE_PLATFORMS:-${MULLE_CRAFT_PLATFORMS}}"

   local fixed
   local fixfile
   local fix
   local fix_round

   fixed='NO'
   fixfile=""
   fix='0'
   fix_round=0

   if [ "${OPTION_FIX_UUID}" = 'YES' ]
   then
      r_make_tmp_file "mulle-sde-dependency-doctor-fix" || return 1
      fixfile="${RVAL}"
      fix='1'
   fi

   #
   # Analyse, fix what the local sourcetree allows, and analyse again. Only
   # the first analysis is printed as the diagnosis, the last one shows what is
   # left after fixing. Fixing converges in one round for the usual case; the
   # round limit only guards against a pathological config.
   #
   while :
   do
      if [ ! -z "${fixfile}" ]
      then
         : > "${fixfile}"
      fi

      analysis="$(awk -F '\t' \
         -v show_uuid="${show_uuid}" \
         -v fix="${fix}" \
         -v fixfile="${fixfile}" \
         -v uname="${MULLE_UNAME}" \
         -v platforms="${platforms}" \
         "$(sde::dependency::doctor_awk_marks_functions)"'
      BEGIN {
         FS = "\t"
         issue_count = 0
         address_count = 0
         bname_count = 0
         self_count = 0
         unfetched_count = 0
         squatted_count = 0
         external_count = 0
         uuid_count = 0
         direct_order_count = 0
         tools_pos = 0
         testalloc_pos = 0
         startup_count = 0
      }

      #
      # The effective source of a clib node is "repo@<branch>": the clib
      # fetchers replace the version embedded in the URL with the branch as
      # soon as a branch is given (fetch::plugin::clib::checkout_project and
      # checkout_project_copy both do this). So "clib:user/repo@mulle" and
      # "clib:user/repo" with branch "mulle" fetch exactly the same source.
      # Compare them through this normal form, so a merely redundant @version
      # does not look like a conflict.
      #
      function doctor_source_url(nodetype, url, branch) {
         if (nodetype == "clib" && branch != "")
            sub(/@[^@]*$/, "", url)
         return url
      }

      function describe(i,   s) {
         s = rec_nodetype[i]
         if (rec_url[i] != "")
            s = s " " rec_url[i]
         if (rec_tag[i] != "")
            s = s " tag " rec_tag[i]
         if (rec_branch[i] != "")
            s = s " branch " rec_branch[i]
         if (rec_fetchoptions[i] != "")
            s = s " fetchoptions " rec_fetchoptions[i]
         if (rec_marks[i] != "")
            s = s " marks " rec_marks[i]
         return s
      }

      function describe_amalgamated(i) {
         return "from \"" rec_parent[i] "\": " rec_address[i] " (" describe(i) ")"
      }

      #
      # Userinfo is an assoc array ("key=value" lines) and is base64 encoded
      # by sourcetree as soon as it contains a linefeed or a semicolon. The
      # raw value is all the walk gives us, so decode it when necessary.
      #
      function doctor_userinfo_text(raw,   cmd, line, text) {
         if (substr(raw, 1, 7) != "base64:")
            return raw
         cmd = "printf %s " substr(raw, 8) " | mulle_base64 --decode 2>/dev/null"
         text = ""
         while ((cmd | getline line) > 0)
            text = text (text == "" ? "" : "\n") line
         close(cmd)
         return text
      }

      function doctor_aliases_include(raw, name,   text, lines, n, i, line, aliases, m, j) {
         text = doctor_userinfo_text(raw)
         n = split(text, lines, "\n")
         for (i = 1; i <= n; i++)
         {
            line = lines[i]
            if (line !~ /^aliases=/)
               continue
            sub(/^aliases=/, "", line)
            m = split(line, aliases, ",")
            for (j = 1; j <= m; j++)
            {
               # aliases may carry a "Debug:" / "Release:" prefix
               sub(/^[^:]*:/, "", aliases[j])
               if (aliases[j] == name)
                  return 1
            }
         }
         return 0
      }

      function doctor_share_name(address,   name) {
         name = address
         sub(/.*\//, "", name)
         return name
      }

      #
      # A datasource is the directory of a sourcetree config, as reported by
      # the walk. The root of the walk is "/" (the project), everything else
      # is absolute. Strip the trailing slash (the walk uses both forms) and
      # map the root to "." so that its config can be opened.
      #
      function doctor_config_base(path,   base) {
         base = path
         sub(/\/+$/, "", base)
         if (base == "" || base == "/")
            base = "."
         return base
      }

      #
      # The local sourcetree is the one of the project itself, which the walk
      # reports as "/" (the config base therefore is "."). Everything else is
      # a dependency, whose sourcetree a fix option must never modify.
      #
      function doctor_config_base_is_local(base) {
         return base == "."
      }

      function doctor_nodeline_address(line,   n, fields) {
         n = split(line, fields, ";")
         return n >= 1 ? fields[1] : ""
      }

      #
      # Name the node that declares a config, so the report says where to
      # look instead of printing a stash path.
      #
      function doctor_declared_in(base,   owner) {
         owner = ds_owner[base]
         if (owner == "" || owner == ".")
            return "the project"
         return "\"" owner "\""
      }

      #
      # Name a config file relative to its datasource, so a report can point
      # at the file when two nodelines of one sourcetree share a UUID.
      #
      function doctor_config_relative(base, file) {
         if (base == "." && substr(file, 1, 2) == "./")
            return substr(file, 3)
         if (base != "." && substr(file, 1, length(base) + 1) == base "/")
            return substr(file, length(base) + 2)
         return file
      }

      #
      # The address of a duplicated node carries a "#<n>" suffix (see
      # `mulle-sourcetree duplicate`), so that the platform specific copies
      # of one dependency have different addresses. The ordering rules care
      # about the dependency, not the copy.
      #
      function doctor_order_name(address) {
         sub(/#[0-9]+$/, "", address)
         return address
      }

      #
      # Print the occurrences of one duplicated UUID (the "occ" array was
      # filled by the caller) and return 1 if all of them are identical.
      #
      function doctor_print_uuid_occurrences(uuid, n_occ,   k, i, address, same_base, same_address, identical) {
         address = doctor_nodeline_address(uuid_line[uuid, occ[1]])
         same_base = 1
         same_address = 1
         identical = 1

         for (k = 2; k <= n_occ; k++) {
            i = occ[k]
            if (uuid_line[uuid, i] != uuid_line[uuid, occ[1]])
               identical = 0
            if (uuid_base[uuid, i] != uuid_base[uuid, occ[1]])
               same_base = 0
            if (doctor_nodeline_address(uuid_line[uuid, i]) != address)
               same_address = 0
         }

         if (same_base && same_address) {
            #
            # One node is defined more than once in the same sourcetree (and
            # therefore in the same config file). The etc over share rule
            # means a published copy is not seen twice.
            #
            if (identical)
               print "   The same nodeline is listed more than once in the"
            else
               print "   The same node is defined more than once in the"
            print "   sourcetree of " doctor_declared_in(uuid_base[uuid, occ[1]]) ":"
            for (k = 1; k <= n_occ; k++) {
               i = occ[k]
               print "      " address " (in " doctor_config_relative(uuid_base[uuid, i], uuid_file[uuid, i]) ")"
            }
         } else {
            print "   A UUID identifies one nodeline and must be unique, but this"
            if (same_base)
               print "   one is used by more than one nodeline:"
            else
               print "   one is used in more than one sourcetree:"
            for (k = 1; k <= n_occ; k++) {
               i = occ[k]
               print "      " doctor_nodeline_address(uuid_line[uuid, i]) " (from " doctor_declared_in(uuid_base[uuid, i]) ")"
            }
            if (identical)
               print "   The nodelines are identical, so a sourcetree config was copied."
         }

         return identical
      }

      #
      # The walk deduplicates by nodeline, so the same definition is visited
      # once, but a node that several parents define differently is visited
      # once per definition. Only print each distinct parent/definition pair
      # once, otherwise the report becomes an unreadable wall of identical
      # lines.
      #
      function print_unique_inherited(addr, i,   key) {
         key = addr "|" rec_parent[i] "|" describe(i)
         if (key in printed_inherited)
            return
         printed_inherited[key] = 1
         print "      from \"" rec_parent[i] "\": " describe(i)
      }

      {
         level = $1
         parent = $2
         address = $3
         uuid = $4
         datasource = $5
         filename = $6
         nodetype = $7
         url = $8
         tag = $9
         branch = $10
         fetchoptions = $11
         marks = $12
         userinfo = $13
         exists = $14
         nodeline = $15
         configfile = $16

         #
         # Remember every config the walk has visited, so that a report can
         # name the dependency that declares a nodeline.
         #
         if (datasource != "")
         {
            base = doctor_config_base(datasource)
            if (!(base in ds_owner))
               ds_owner[base] = parent
         }

         #
         # Collect one occurrence per nodeline the walk has seen. This happens
         # before the platform filter: a UUID must be unique regardless of the
         # platform a node is enabled on. It also happens before the dedupe
         # below, because a nodeline that the report shows only once may still
         # be declared twice in one or more sourcetrees.
         #
         if (uuid != "")
         {
            if (!(uuid in uuid_occ_count))
            {
               uuid_occ_count[uuid] = 0
               uuid_uuids[++uuid_count] = uuid
            }

            k = ++uuid_occ_count[uuid]
            uuid_line[uuid, k] = nodeline
            uuid_base[uuid, k] = base
            uuid_file[uuid, k] = configfile
            uuid_address[uuid, k] = address
         }

         #
         # Remember the order in which the project itself lists its
         # dependencies. This must happen before the nodeline dedupe, because
         # a dependency that is also inherited from an earlier dependency was
         # already visited at a deeper level and would otherwise be skipped
         # here. Only nodes that are actually built take part in the order:
         # "none" (system library), "local" (craftinfo) and "file" nodes are
         # not dependencies, and a "no-dependency" node is not one either.
         #
         if (level == 0 && parent == "." &&
             nodetype != "" && nodetype != "none" &&
             nodetype != "local" && nodetype != "file" &&
             !(marks ~ /(^|,)no-dependency(,|$)/) &&
             doctor_is_platform_enabled(marks) &&
             doctor_mark_enable(marks, "os-" uname))
         {
            if (!(address in direct_order_seen))
            {
               direct_order_seen[address] = 1
               direct_order[++direct_order_count] = address
            }
         }

         #
         # The walk visits every nodeline, so that duplicate declarations are
         # visible. The diagnosis itself wants each distinct nodeline only
         # once, exactly as if the walk had deduplicated it itself.
         #
         if (nodeline != "")
         {
            if (nodeline in seen_nodeline)
               next
            seen_nodeline[nodeline] = 1
         }

         if (nodetype == "" || nodetype == "none")
            next
         if (marks ~ /(^|,)no-dependency(,|$)/)
            next

         #
         # A node that is excluded on this platform is not part of the
         # dependency graph here (think of the tar "dlfcn-win32" with
         # only-platform-mingw,only-platform-windows on Linux), so it must not
         # be diagnosed either. Otherwise its definition looks like a conflict
         # with the definition that actually applies.
         #
         if (!doctor_is_platform_enabled(marks))
            next

         n = ++total
         rec_level[n] = level
         rec_parent[n] = parent
         rec_address[n] = address
         rec_uuid[n] = uuid
         rec_datasource[n] = datasource
         rec_filename[n] = filename
         rec_nodetype[n] = nodetype
         rec_url[n] = url
         rec_tag[n] = tag
         rec_branch[n] = branch
         rec_fetchoptions[n] = fetchoptions
         rec_marks[n] = marks
         rec_userinfo[n] = userinfo
         rec_exists[n] = exists
         rec_sig[n] = nodetype "|" doctor_source_url(nodetype, url, branch) "|" tag "|" branch "|" fetchoptions

         #
         # A dependency whose source is not present in the stash could not be
         # walked, so its own dependencies are invisible to the analysis.
         # Classifying them happens in the END block, because a dependency
         # that is squatted by an amalgamation is not missing at all.
         #

         #
         # a node whose address equals its parent is listed in its own
         # sourcetree config: a malformed or stale configuration
         #
         if (level > 0 && address == parent)
            self_list[++self_count] = n

         if (filename != "")
            bname = filename
         else
            bname = address
         sub(/.*\//, "", bname)

         rec_bname[n] = bname
         rec_shirk[n] = (marks ~ /(^|,)no-share-shirk(,|$)/) ? 1 : 0

         #
         # An embedded or header-only dependency is not actually built or
         # linked (see no-actual-build / no-actual-link). Such nodes are
         # deliberately declared directly, even when they are also reachable
         # transitively, so they must not be reported as superfluous.
         #
         rec_embedded[n] = (marks ~ /(^|,)no-actual-build(,|$)/ ||
                            marks ~ /(^|,)no-actual-link(,|$)/) ? 1 : 0

         if (!(address in seen)) {
            seen[address] = 1
            addresses[++address_count] = address
         }
         recs[address, ++count[address]] = n

         if (!(bname in bname_seen)) {
            bname_seen[bname] = 1
            bnames[++bname_count] = bname
         }
         bname_recs[bname, ++bname_rec_count[bname]] = n
      }

      END {
         #
         # A UUID identifies one nodeline and is expected to be unique. The
         # occurrences were collected from every nodeline the walk visited
         # (`--no-dedupe`), so a UUID that another nodeline reuses is visible
         # even when the two nodelines are identical.
         #
         # The walk resolves configuration files like every other
         # mulle-sourcetree command: ".mulle/etc/sourcetree/config" supplants
         # ".mulle/share/sourcetree/config" when both exist. The published
         # copy of a node is therefore seen once, not twice.
         #
         #
         # A no-share-shirk node squats the share space that is named after
         # its basename. Any other node with that name is deliberately never
         # fetched, the amalgamation provides it instead.
         #
         for (i = 1; i <= total; i++) {
            if (rec_nodetype[i] == "" || rec_nodetype[i] == "none")
               continue
            if (!rec_shirk[i])
               continue
            if (rec_exists[i] != "1")
               continue

            name = doctor_share_name(rec_address[i])
            if (!(name in squatter))
               squatter[name] = i
         }

         #
         # Classify the dependencies whose source is not present: either a
         # fetch could still provide them (unfetched) or an amalgamation
         # squats them (squatted). Only count each address once, so the report
         # stays readable when the tree is shared.
         #
         for (i = 1; i <= total; i++) {
            if (rec_nodetype[i] == "" || rec_nodetype[i] == "none")
               continue
            if (rec_address[i] == rec_parent[i])
               continue
            if (rec_exists[i] == "1")
               continue
            if (!doctor_is_fetchable(rec_marks[i]))
               continue
            if (rec_address[i] in unfetched_seen || rec_address[i] in squatted_seen)
               continue

            name = doctor_share_name(rec_address[i])
            if (name in squatter) {
               squatted_seen[rec_address[i]] = 1
               squatted_list[++squatted_count] = i
            } else {
               unfetched_seen[rec_address[i]] = 1
               unfetched_list[++unfetched_count] = i
            }
         }

         for (a = 1; a <= address_count; a++) {
            addr = addresses[a]
            direct_count = 0
            inherited_count = 0

            for (k = 1; k <= count[addr]; k++) {
               i = recs[addr, k]
               if (rec_level[i] == 0)
                  direct[++direct_count] = i
               else
                  inherited[++inherited_count] = i
            }

            if (direct_count > 1) {
               issue_count++
               print ""
               print "Duplicate direct dependency \"" addr "\":"
               for (k = 1; k <= direct_count; k++) {
                  i = direct[k]
                  print "   " describe(i)
                  if (show_uuid)
                     print "      uuid: " rec_uuid[i]
               }
               print "   Remove the duplicate entries with `mulle-sourcetree remove <uuid>`."
            }

            #
            # An embedded or header-only dependency (no-actual-build or
            # no-actual-link) is deliberately declared directly, even when it is
            # also reachable transitively. Reporting it as superfluous would
            # advise removing the very entry that embeds it.
            #
            embedded_direct = 0
            for (k = 1; k <= direct_count; k++) {
               if (rec_embedded[direct[k]])
                  embedded_direct = 1
            }

            if (direct_count >= 1 && inherited_count >= 1 && !embedded_direct) {
               issue_count++
               print ""
               print "Superfluous direct dependency \"" addr "\":"
               print "   The project lists \"" addr "\" directly, but it is also inherited:"
               for (k = 1; k <= inherited_count; k++) {
                  i = inherited[k]
                  print_unique_inherited(addr, i)
               }
               for (k = 1; k <= direct_count; k++) {
                  i = direct[k]
                  print "   direct: " describe(i)
                  if (show_uuid)
                     print "      uuid: " rec_uuid[i]
               }

               differs = 0
               for (k = 1; k <= direct_count; k++) {
                  di = direct[k]
                  for (j = 1; j <= inherited_count; j++) {
                     ii = inherited[j]
                     if (rec_sig[di] != rec_sig[ii])
                        differs = 1
                  }
               }
               if (differs) {
                  print "   The direct entry differs from an inherited entry. If this is"
                  print "   intentional, note that dependency order matters: a direct"
                  print "   entry that comes after its parent may not have its marks applied."
               }
               if (show_uuid) {
                  print "   Remove the direct entry with:"
                  for (k = 1; k <= direct_count; k++) {
                     i = direct[k]
                     print "      mulle-sourcetree remove " rec_uuid[i]
                  }
               } else {
                  print "   Find the UUID with `mulle-sourcetree list -l -_` and remove it."
               }
            }

            if (inherited_count > 1) {
               agree = 1
               first_sig = rec_sig[inherited[1]]
               for (k = 2; k <= inherited_count; k++) {
                  if (rec_sig[inherited[k]] != first_sig)
                     agree = 0
               }
               if (!agree) {
                  issue_count++
                  print ""
                  print "Conflicting inherited dependency \"" addr "\":"
                  print "   Different parents request different definitions:"
                  for (k = 1; k <= inherited_count; k++) {
                     i = inherited[k]
                     print_unique_inherited(addr, i)
                  }
                  print "   Align the definitions with `mulle-sde dependency set` or"
                  print "   `mulle-sde dependency mark`."
               }
            }
         }

         for (b = 1; b <= bname_count; b++) {
            bn = bnames[b]
            first_shirk = 0
            first_regular = 0
            shirk_rec = 0
            regular_rec = 0

            for (k = 1; k <= bname_rec_count[bn]; k++) {
               i = bname_recs[bn, k]
               if (rec_shirk[i]) {
                  if (first_shirk == 0 || i < first_shirk) {
                     first_shirk = i
                     shirk_rec = i
                  }
               } else {
                  if (first_regular == 0 || i < first_regular) {
                     first_regular = i
                     regular_rec = i
                  }
               }
            }

            if (first_shirk != 0 && first_regular != 0 && first_regular < first_shirk) {
               issue_count++
               print ""
               print "Amalgamation ordering \"" bn "\":"
               print "   Duplicate library name. The no-share-shirk entry must come"
               print "   first, but a regular entry comes before it:"
               print "      regular: " describe_amalgamated(regular_rec)
               print "      amalgamated: " describe_amalgamated(shirk_rec)
               print "   Move the amalgamation (or the dependency that brings it) before"
               print "   \"" rec_parent[regular_rec] "\", so that it can squat the shared"
               print "   space (no-share-shirk). Otherwise the wrong library may be"
               print "   fetched and linked."
            }
         }

         #
         # Two orderings that a sourcetree config cannot express. mulle-sde
         # builds the dependencies from top to bottom, so:
         #
         #   * mulle-objc-tools is the ObjC compiler and is crafted last. It
         #     must therefore be the last dependency. Only
         #     mulle-testallocator, which overrides the memory allocator and
         #     must be linked last, is allowed to follow it.
         #   * a project uses at most one "*-startup" library, and it must
         #     come before mulle-objc-tools. Otherwise the compiler is built
         #     against a startup library that is not there yet.
         #
         for (o = 1; o <= direct_order_count; o++) {
            nm = doctor_order_name(direct_order[o])
            if (nm == "mulle-objc-tools") {
               tools_pos = o
               tools_name = direct_order[o]
            } else if (nm == "mulle-testallocator") {
               testalloc_pos = o
               testalloc_name = direct_order[o]
            } else if (nm ~ /-startup$/) {
               startup_addr[++startup_count] = direct_order[o]
            }
         }

         if (startup_count > 1) {
            issue_count++
            print ""
            print "Multiple startup dependencies:"
            print "   The project lists more than one \"*-startup\" dependency:"
            for (s = 1; s <= startup_count; s++)
               print "      \"" startup_addr[s] "\""
            print "   A project can only use one startup library. Remove the others."
         }

         if (tools_pos > 0) {
            follow_count = 0
            for (o = tools_pos + 1; o <= direct_order_count; o++) {
               if (doctor_order_name(direct_order[o]) != "mulle-testallocator")
                  follow[++follow_count] = o
            }
            if (follow_count > 0) {
               issue_count++
               print ""
               print "Dependency order of \"" tools_name "\":"
               print "   \"" tools_name "\" is the ObjC compiler and must be the last"
               print "   dependency. Only \"mulle-testallocator\" may follow it, but"
               print "   these come after it:"
               for (f = 1; f <= follow_count; f++) {
                  o = follow[f]
                  if (doctor_order_name(direct_order[o]) ~ /-startup$/)
                     print "      \"" direct_order[o] "\" (a startup dependency must come first)"
                  else
                     print "      \"" direct_order[o] "\""
               }
               print "   Move it to the bottom with"
               print "      mulle-sde dependency move " tools_name " to bottom"
            }
         }

         if (testalloc_pos > 0 && testalloc_pos != direct_order_count) {
            follow_count = 0
            for (o = testalloc_pos + 1; o <= direct_order_count; o++) {
               if (doctor_order_name(direct_order[o]) != "mulle-testallocator")
                  follow[++follow_count] = o
            }
            if (follow_count > 0) {
               issue_count++
               print ""
               print "Dependency order of \"" testalloc_name "\":"
               print "   \"" testalloc_name "\" overrides memory allocation and must be"
               print "   the very last dependency, but these come after it:"
               for (f = 1; f <= follow_count; f++)
                  print "      \"" direct_order[follow[f]] "\""
               print "   Move it to the bottom with"
               print "      mulle-sde dependency move " testalloc_name " to bottom"
            }
         }

         for (s = 1; s <= self_count; s++) {
            i = self_list[s]
            issue_count++
            print ""
            print "Self-referential dependency \"" rec_address[i] "\":"
            print "   The sourcetree config of \"" rec_address[i] "\" lists its own node:"
            print "      " describe(i)
            if (show_uuid)
               print "      uuid: " rec_uuid[i]
            print "   This is a malformed or stale sourcetree config and should be fixed."
         }

         #
         # A squatted dependency is not missing: sourcetree never fetches it
         # because the amalgamation provides it. That only works if the
         # generated build of the consumer knows about the amalgamation. If
         # the consumer does not alias the owning library, it will search for
         # a standalone library that is never built.
         #
         for (s = 1; s <= squatted_count; s++) {
            i = squatted_list[s]

            name = doctor_share_name(rec_address[i])
            sq = squatter[name]
            owner = rec_parent[sq]
            if (owner == ".")
               owner = ""

            #
            # An alias that mentions the owning library makes the generated
            # build find the amalgamation, so there is nothing to report.
            #
            if (owner != "" && doctor_aliases_include(rec_userinfo[i], owner))
               continue

            issue_count++
            print ""
            print "Squatted dependency \"" name "\":"
            print "   \"" rec_parent[i] "\" lists \"" name "\", but the amalgamation"
            if (owner != "")
               print "   \"" rec_address[sq] "\" from \"" owner "\" squats its share space"
            else
               print "   \"" rec_address[sq] "\" squats its share space"
            print "   (no-share-shirk), so \"" name "\" is never fetched or built on"
            print "   its own. Generated builds that look for a standalone \"" name "\""
            print "   library will not find it."
            if (owner != "") {
               print "   Let them look for the amalgamation instead:"
               print "      mulle-sde dependency set " name " aliases " owner "," name
               print "   (run inside \"" rec_parent[i] "\", which declares the dependency)"
               if (rec_parent[i] != ".")
                  print "   There it is a dependency of this project, so the proper fix" \
                        " belongs in the sourcetree of \"" rec_parent[i] "\" itself."
            } else {
               print "   Let them look for the library of this project instead, or remove"
               print "   the dependency that requests it."
            }
         }

         #
         # Report UUIDs that identify more than one nodeline. The owner of a
         # config is the node that was walked to reach it, which is how the
         # user knows where to look.
         #
         for (u = 1; u <= uuid_count; u++) {
            uuid = uuid_uuids[u]

            #
            # Every occurrence is a real declaration: the walk resolves
            # ".mulle/etc" over ".mulle/share" and reports every nodeline it
            # reads. A UUID that only one nodeline uses is fine.
            #
            n_occ = uuid_occ_count[uuid]
            if (n_occ < 2)
               continue

            for (k = 1; k <= n_occ; k++)
               occ[k] = k

            identical = 1
            all_same_base = 1
            same_address = 1
            local_count = 0
            for (k = 1; k <= n_occ; k++) {
               i = occ[k]
               if (uuid_line[uuid, i] != uuid_line[uuid, occ[1]])
                  identical = 0
               if (uuid_base[uuid, i] != uuid_base[uuid, occ[1]])
                  all_same_base = 0
               if (uuid_address[uuid, i] != uuid_address[uuid, occ[1]])
                  same_address = 0
               if (doctor_config_base_is_local(uuid_base[uuid, i]))
                  local_count++
            }

            #
            # When every nodeline lives in the sourcetree of a dependency,
            # this project cannot fix anything. Warn, but do not count it as
            # a problem of this project.
            #
            if (local_count == 0) {
               external_count++
               print ""
               print "Duplicate UUID \"" uuid "\" in dependency sourcetrees:"
               doctor_print_uuid_occurrences(uuid, n_occ)
               print "   This is a property of those dependencies, not of this project,"
               print "   so there is nothing to fix here."
               continue
            }

            issue_count++
            print ""
            print "Duplicate UUID \"" uuid "\":"
            doctor_print_uuid_occurrences(uuid, n_occ)
            print "   Commands like `mulle-sourcetree remove` and the merge of share"
            print "   and etc configurations then act on the wrong node."

            #
            # A fix only ever touches the local sourcetree. Give each local
            # nodeline that takes part in the collision a fresh UUID, which
            # resolves the collision even when a dependency keeps its copy.
            #
            if (fix && fixfile != "") {
               if (all_same_base && same_address) {
                  #
                  # `mulle-sourcetree remove` deletes every nodeline with that
                  # address, and `reuuid <address>` cannot tell two nodelines
                  # of the same address apart. Leave this to the user, who has
                  # to decide which entry to keep.
                  #
                  print "   Not fixed: remove the unwanted entry by hand and add it again."
               } else {
                  for (k = 1; k <= n_occ; k++) {
                     i = occ[k]
                     if (!doctor_config_base_is_local(uuid_base[uuid, i]))
                        continue
                     print "   Fixing: giving \"" doctor_nodeline_address(uuid_line[uuid, i]) "\" a fresh UUID."
                     print "reuuid\t" doctor_nodeline_address(uuid_line[uuid, i]) "\tgive \"" doctor_nodeline_address(uuid_line[uuid, i]) "\" a fresh UUID" > fixfile
                  }
               }
            } else {
               print "   Give the node a fresh UUID with"
               print "      mulle-sourcetree reuuid <node>"
               print "   and reset the database afterwards."
            }
         }

         if (unfetched_count > 0) {
            print ""
            print "Unfetched dependencies (their subtrees could not be walked):"
            for (s = 1; s <= unfetched_count; s++) {
               i = unfetched_list[s]
               if (rec_parent[i] == ".")
                  print "   " rec_address[i] " (from the project)"
               else
                  print "   " rec_address[i] " (from \"" rec_parent[i] "\")"
            }
            print "   Fetch them with `mulle-sde fetch` and run the doctor again,"
            print "   otherwise this diagnosis is not authoritative."
         }

         if (issue_count > 0 || unfetched_count > 0 || external_count > 0)
            print ""

         if (issue_count == 0 && unfetched_count == 0) {
            if (external_count > 0)
               print "No issues found in this project."
            else
               print "No issues found."
         } else {
            if (issue_count > 0)
               print "Found " issue_count " issue(s)."
            if (unfetched_count > 0)
               print "The diagnosis is incomplete: " unfetched_count " dependency(ies) could not be fetched."
         }

         if (external_count > 0) {
            print "Note: " external_count " duplicate UUID(s) in dependency sourcetrees,"
            print "which this project cannot fix."
         }

         if (issue_count > 0 || unfetched_count > 0)
            exit 1
         exit 0
      }
   ' "${tmpfile}")"
      rc=$?

      #
      # Only the diagnosis is printed. The fixed state is printed below.
      #
      if [ "${fix_round}" -eq 0 ]
      then
         printf '%s\n' "${analysis}"
      fi

      if [ "${fix}" != '1' -o -z "${fixfile}" -o ! -s "${fixfile}" ]
      then
         break
      fi

      if [ "${fix_round}" -eq 0 ]
      then
         printf '\nFixing the local sourcetree:\n'
      fi

      fix_round=$(( fix_round + 1 ))
      fixed='YES'

      sde::dependency::doctor_fix "${fixfile}"

      #
      # With --dry-run the config does not change, so a second analysis would
      # only repeat the first. Show the commands and stop.
      #
      if [ "${MULLE_FLAG_EXEKUTOR_DRY_RUN:-}" = 'YES' ]
      then
         fix='0'
         break
      fi

      if [ "${fix_round}" -ge 5 ]
      then
         log_warning "Stopped fixing after ${fix_round} rounds"
         fix='0'
      fi

      #
      # The walk records still carry the old UUIDs and nodelines. Walk again,
      # so the next analysis sees the fixed sourcetree.
      #
      sde::dependency::doctor_remove_walk_files "${tmpfile}"

      if ! sde::dependency::doctor_walk "${tmpfile}" ${WALK_ARGS}
      then
         sde::dependency::doctor_remove_walk_files "${tmpfile}"
         remove_file_if_present "${fixfile}"
         return 1
      fi
   done

   sde::dependency::doctor_remove_walk_files "${tmpfile}"

   if [ ! -z "${fixfile}" ]
   then
      remove_file_if_present "${fixfile}"
   fi

   if [ "${fixed}" = 'YES' ]
   then
      printf '\nAfter fixing:\n%s\n' "${analysis}"
      if [ "${MULLE_FLAG_EXEKUTOR_DRY_RUN:-}" != 'YES' ]
      then
         printf 'Reset the database afterwards: mulle-sde clean all\n'
      fi
   fi

   if [ "${OPTION_NO_TIPS}" != 'YES' -a "${MULLE_VIBECODING}" = 'YES' -a $rc -ne 0 ]
   then
      local tips

      case "${analysis}" in
         *"Duplicate direct dependency"*|*"Superfluous direct dependency"*|*"Amalgamation ordering"*)
            tips="   ${C_INFO}mulle-sde dependency list -c${C_RESET}   : show the direct dependencies in order
   ${C_INFO}mulle-sourcetree list -l -_${C_RESET}    : show the sourcetree with UUIDs"
         ;;
      esac

      case "${analysis}" in
         *"Dependency order of"*|*"Multiple startup dependencies"*)
            tips="${tips}
   ${C_INFO}mulle-sde dependency move <name> to bottom${C_RESET} : reorder a dependency"
         ;;
      esac

      case "${analysis}" in
         *"Duplicate direct dependency"*|*"Superfluous direct dependency"*)
            tips="${tips}
   ${C_INFO}mulle-sourcetree remove <uuid>${C_RESET} : remove a dependency"
         ;;
      esac

      case "${analysis}" in
         *"Duplicate UUID"*)
            tips="${tips}
   ${C_INFO}mulle-sourcetree reuuid <node>${C_RESET} : give a node a fresh UUID"
         ;;
      esac

      case "${analysis}" in
         *"Conflicting inherited dependency"*)
            tips="${tips}
   ${C_INFO}mulle-sde dependency set${C_RESET}       : align the conflicting definitions"
         ;;
      esac

      case "${analysis}" in
         *"Unfetched dependenc"*)
            tips="${tips}
   ${C_INFO}mulle-sde fetch${C_RESET}               : fetch the missing dependencies"
         ;;
      esac

      case "${analysis}" in
         *"Squatted dependenc"*)
            tips="${tips}
   ${C_INFO}mulle-sde dependency set${C_RESET}       : alias the amalgamation that provides it"
         ;;
      esac

      if [ ! -z "${tips}" ]
      then
         cat <<EOF

Tips:
${tips}
EOF
      fi
   fi

   if [ "${OPTION_FIX_UUID}" = 'YES' -a $rc -ne 0 ]
   then
      printf '\nOnly duplicate UUIDs in the local sourcetree are fixed automatically.\n'
      printf 'The remaining issues need attention, so the exit status is non-zero.\n'
   fi

   if [ "${OPTION_STRICT}" = 'YES' ]
   then
      return $rc
   fi

   #
   # A fix run that could not fix everything must not look successful: the
   # caller has to notice that manual work is left.
   #
   if [ "${OPTION_FIX_UUID}" = 'YES' -a $rc -ne 0 ]
   then
      return 1
   fi

   return 0
}


###
### parameters and environment variables
###
sde::dependency::main()
{
   log_entry "sde::dependency::main" "$@"

   local cmd

   #
   # handle options
   #
   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::dependency::usage
         ;;

         -*)
            cmd="list" # assume its for list
            break
         ;;

         --)
            # pass rest to mulle-sourcetree
            shift
            break
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   if [ -z "${cmd}" ]
   then
      cmd="${1:-list}"

      [ $# -ne 0 ] && shift
   fi

   # shellcheck source=src/mulle-sde-common.sh
   include "sde::common"
   # shellcheck source=src/mulle-sde-craftinfo.sh
   include "sde::craftinfo"

   local rc 

   case "${cmd}" in
      add)
         # shellcheck source=src/mulle-sde-common.sh
         include "sde::common"

         sde::dependency::add_main "$@"
         rc=$?

         sde::dependency:reflect_on_demand $rc
         return $rc
      ;;

      insert)
         # shellcheck source=src/mulle-sde-common.sh
         include "sde::common"

         sde::dependency::insert_main "$@"
         rc=$?

         sde::dependency:reflect_on_demand $rc
         return $rc
      ;;

      comment)
         sde::dependency::comment_main "$@"
         return $?
      ;;

      commands)
         echo "\
add
binaries
comment
config
craftinfo
doctor
duplicate
downloads
etcs
export
fetch
freshen
get
headers
insert
libraries
list
help
info
map
mark
move
rcopy
remove
set
shares
show
source-dir
unmark"
      ;;

      config)
         include "sde::config"
         sde::config::dependency "$@"
         return $?
      ;;

      craftinfo)
         sde::craftinfo::main "$@"
         return $?
      ;;

      doctor)
         sde::dependency::doctor_main "$@"
         return $?
      ;;

      duplicate|mark|unmark|rcopy)
         MULLE_USAGE_NAME="${MULLE_USAGE_NAME}" \
            exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                           --virtual-root \
                           ${MULLE_TECHNICAL_FLAGS} \
                           --silent-but-warn \
                        "${cmd}" \
                           "$@"
         rc=$?

         sde::dependency:reflect_on_demand $rc
         return $rc
      ;;

      fetch)
         include "sde::fetch"

         sde::fetch::main "$@"
      ;;

      freshen)
         sde::dependency::freshen_main "$@"
         return $?
      ;;

      get|export)
         # shellcheck source=src/mulle-sde-common.sh
         include "sde::common"

         sde::dependency::${cmd}_main "$@"
         return $?
      ;;

      binaries|downloads|etcs|find|headers|libraries|shares|stashes)
         sde::dependency::${cmd}_main "$@"
      ;;


      keys)
         echo "\
aliases
include
platform-excludes"
         return 0
      ;;

      list)
         sde::dependency::list_main "$@"
      ;;

      move|mv)
         if sde::dependency::contains_numeric_arguments "$@"
         then
            fail "Only move dependencies by name, as the sourcetree is shared with libraries"
         fi
         MULLE_USAGE_NAME="${MULLE_USAGE_NAME}" \
            exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                           --virtual-root \
                           ${MULLE_TECHNICAL_FLAGS} \
                           --silent-but-warn \
                        'move' \
                           "$@"
         rc=$?

         sde::dependency:reflect_on_demand $rc
         return $rc
      ;;

      remove|rm)
         MULLE_USAGE_NAME="${MULLE_USAGE_NAME}" \
             exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                           --virtual-root \
                           ${MULLE_TECHNICAL_FLAGS} \
                        "remove" \
                           "$@"
         rc=$?

         if [ $rc -eq 0 ]
         then
            MULLE_USAGE_NAME="${MULLE_USAGE_NAME}" \
            exekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                           --virtual-root \
                           ${MULLE_TECHNICAL_FLAGS} \
                        "remove" \
                           --if-present \
                           "craftinfo/$1-craftinfo"
         fi

         sde::dependency:reflect_on_demand $rc
         return $rc
      ;;

      set)
         # shellcheck source=src/mulle-sde-common.sh
         include "sde::common"

         sde::dependency::set_main "$@"
         rc="$?"

         sde::dependency:reflect_on_demand $rc
         return $rc
      ;;

      show)
         sde::dependency::show_main "$@"
      ;;

      source-dir)
         sde::dependency::source_dir_main "$@"
      ;;

      toc)
         sde::dependency::toc_main "$@"
      ;;

      "")
         sde::dependency::usage
      ;;

      *)
         sde::dependency::usage "Unknown command \"${cmd}\""
      ;;
   esac
}
