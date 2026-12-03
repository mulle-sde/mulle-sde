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
MULLE_SDE_CRAFT_SH='included'


sde::craft::usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} craft [options] [target] [-- ...]

   Build the dependency folder and/or the project according to target. The
   remaining arguments after target are passed to mulle-craft. See
   \`mulle-craft <project|craftorder> help\` for all the options available.

   The dependency folder is crafted in order of \`mulle-sde craftorder\`.
   The default target is \"${MULLE_SDE_CRAFT_TARGET:-all}\"

Tip:
   Try ${MULLE_USAGE_NAME} -v craft --serial, if you get compile errors.

   To push flags to the build process you can do it like this:
      ${MULLE_USAGE_NAME} -DCFLAGS=-H -v craft --clean --serial
      ${MULLE_USAGE_NAME} -DCMAKEFLAGS='-DMULLE_TRACE_INCLUDE=ON' craft
   (You need to clean as cmake caches)

Options:
   -h                      : show this usage
   -v                      : show tool output inline
   -C                      : clean all before crafting
   -g                      : clean gravetidy before crafting
   -q                      : skip uptodate checks
   --                      : pass remaining flags to mulle-craft
   --analyze               : run clang analyzer when crafting the project
   --build-style <style>   : known configurations: Debug/Release/Test/RelDebug
   --c-build-style <style> : set separate configuration for dependencies
   --check                 : syntax-only compile of project sources (fast)
   --clean                 : clean before crafting (see: mulle-sde clean)
   --cppcheck              : run cppcheck after crafting the project
   --from <domain>         : clean specific depenency before crafting (s.a)
   --platform <name>       : craft for this platform
   --reflect               : reflect before crafting (default, see --no-reflect)
   --run                   : attempt to run produced executable
   --sdk <name>            : craft with this sdk
   --serial                : compile one file at a time

Targets:
   all                     : build dependency folder, then project
   craftorder              : build dependency folder
   <name>                  : name of a single entry in the craftorder
   project                 : build the project

Environment: (see \`mulle-craft build -h\` for more)
   CPPCHECKAUXFLAGS               : pass additional flags to cppcheck
   CPPCHECKPLATFORMS              : use "all" for multiple platforms (native)
   MULLE_SCAN_BUILD               : tool to use for --analyze (mulle-scan-build)
   MULLE_SCAN_BUILD_DIR           : output directory (${KITCHEN_DIR:-kitchen}/analyzer)
   MULLE_SDE_MAKE_FLAGS           : flags to pass to mulle-make via mulle-craft
   MULLE_SDE_SUPPORTED_PLATFORMS  : hosts this project can be built on (all)
   MULLE_SDE_UNSUPPORTED_PLATFORMS : hosts this project must not be built on
   MULLE_SDE_TARGET               : default target (all)
   MULLE_SDE_CRAFT_STYLE          : configuration to build (Debug)
   MULLE_SDE_CRAFTORDER_STYLE     : configuration to build for dependencies
   MULLE_SDE_REFLECT_CALLBACKS    : callbacks called during reflect
   MULLE_SDE_REFLECT_BEFORE_CRAFT : force reflect before craft (${MULLE_SDE_REFLECT_BEFORE_CRAFT:-NO})
EOF
   exit 1
}


sde::craft::perform_fetch_if_needed()
{
   log_entry "sde::craft::perform_fetch_if_needed" "$@"

   local dbrval="$1"

   #
   # This could fetch dependencies if required.
   # A 1 here means we have no sourcetree.
   # A 3 means the stash directory changed, so we need to clean the database first.
   #
   if [ ${dbrval} -eq 3 ]
   then
      include "sde::clean"

      log_info "Stash directory changed, cleaning database"
      sde::clean::db
   fi

   if [ ${dbrval} -ge 2 ]
   then
      include "sde::fetch"

      sde::fetch::do_sync_sourcetree "${OPTION_SERIAL}"
   fi
}


sde::craft::r_perform_craftorder_reflects_if_needed()
{
   log_entry "sde::craft::r_perform_craftorder_reflects_if_needed" "$@"

   local craftorderfile="$1"

   if [ ! -f "${craftorderfile}" ]
   then
      log_fluff "No craftorderfile, so no dependencies to reflect"
      RVAL=""
      return 0
   fi

   local repository
   local filename
   local previous
   local changes
   local actual
   local configname
   local key
   local dependencyname

   changes=""

   include "case"

   local lines

   local reason
   local projectname

   lines="`sed -e 's/^\([^;]*\).*/\1/' "${craftorderfile}" `"
   .foreachline repository in ${lines}
   .do
      filename="${repository}/${MULLE_SDE_ETC_DIR#"${MULLE_VIRTUAL_ROOT}/"}/reflect"

      # if the file does not exist, this means
      # a) it's not a multi sourcetree project
      # if the file exists, we implicitly know its a mulle-sde project
      if [ ! -f "${filename}" ]
      then
         log_debug "${repository} has only a single sourcetree"
         .continue
      fi

      #
      # If the dependency has a reflect-configs marker, all configs are
      # pre-reflected. No need to check or switch — the consumer just picks
      # which config to use at build time via MULLE_SOURCETREE_CONFIG_NAME.
      #
      if [ -f "${repository}/.mulle/etc/sde/reflect-configs" ]
      then
         log_fluff "${repository#"${MULLE_USER_PWD}/"} has multi-config reflection, skip config check"
         .continue
      fi

      r_basename "${repository}"
      dependencyname="${RVAL}"

      r_smart_file_upcase_identifier "${dependencyname}"
      key="MULLE_SOURCETREE_CONFIG_NAME_${RVAL}"

      r_shell_indirect_expand "${key}"
      configname="${RVAL:-config}"

      # if we are in sync, we don't need to reflect
      previous="`grep -E -v '^#' "${filename}" 2> /dev/null `"

      if [ "${previous}" = "${configname}" ]
      then
         log_fluff "${repository#"${MULLE_USER_PWD}/"} is already reflected for sourcetree \"${configname}\""
         .continue
      fi

      # check if the config switch is still around
      actual="`(
         MULLE_VIRTUAL_ROOT=
         MULLE_VIRTUAL_ROOT_ID=
         rexekutor cd "${repository}" &&
         rexekutor "${MULLE_SDE:-mulle-sde}" ${MULLE_TECHNICAL_FLAGS} \
                                             env get MULLE_SOURCETREE_CONFIG_NAME
      )`"

      if [ -z "${actual}" ]
      then
         actual="config"
      fi

      if [ "${actual}" != "${configname}" ]
      then
         projectname="${PROJECT_NAME:-current project}"
         availableconfigs="`(
            MULLE_VIRTUAL_ROOT=
            MULLE_VIRTUAL_ROOT_ID=
            rexekutor cd "${repository}" &&
            rexekutor ls -1 .mulle/etc/sourcetree 2> /dev/null |
            grep -E -v '^graph$' |
            paste -sd ',' -
         )`"

         case ",${availableconfigs}," in
            *,"${configname}",*)
               reason="project \"${projectname}\" sets \"${configname}\" via ${key}, but dependency is currently on \"${actual}\""
               remedy="mulle-sde config switch -d ${dependencyname} ${configname}"
            ;;
            *)
               reason="project \"${projectname}\" sets \"${configname}\" via ${key}, but this is not a valid config name for this dependency"
               remedy="Check ${key} and set it to one of: ${availableconfigs:-config}"
            ;;
         esac

         fail "Need config switch for ${repository#"${MULLE_USER_PWD}/"}
${C_ERROR}   ${reason}
${C_ERROR}   dependency current config : \"${actual}\"
${C_ERROR}   dependency config names   : ${availableconfigs:-unknown}
${C_INFO}Suggested remedy:
${C_RESET_BOLD}   ${remedy}
${C_INFO}Valid values:
${C_RESET_BOLD}   ${availableconfigs:-unknown}"
      fi

      log_fluff "${repository#"${MULLE_USER_PWD}/"} may need reflection"

      include "sde::reflect"

      # can easily parallelize, we need to reflect with our settings though
      # but not too many settings.
      (
        MULLE_VIRTUAL_ROOT=
        MULLE_VIRTUAL_ROOT_ID=
        exekutor cd "${repository}" &&
        rexekutor "${MULLE_SDE:-mulle-sde}" ${MULLE_TECHNICAL_FLAGS} \
                                            reflect
      )

      case $? in
         0)
         ;;

         1)
            RVAL=""
            return 1
         ;;

         2)
            r_colon_concat "${changes}" "${repository}"
            changes="${RVAL}"
         ;;
      esac
   .done

   RVAL="${changes}"
   return 0
}


sde::craft::perform_mainproject_reflect_if_needed()
{
   log_entry "sde::craft::perform_mainproject_reflect_if_needed" "$@"

   local target="$1"
   local dbrval="$2"

   local reflectflags
   local tasks

   tasks=""
   reflectflags="--if-needed"

   case ":${MULLE_SDE_REFLECT_CALLBACKS:-}:" in
      *:filesystem:*)
         tasks="filesystem"
      ;;
   esac

   #
   # Make a quick estimate if this is a virgin checkout scenario, by checking
   # if the craftorder file exists.
   # If yes, then lets reflect once. If there is no craftorder file, let's
   # do it
   #
   if [ "${MULLE_SDE_REFLECT_BEFORE_CRAFT:-}" = 'YES' ]
   then
      log_debug "MULLE_SDE_REFLECT_BEFORE_CRAFT forces reflect"
      reflectflags="" # "force" reflect
   fi

   #
   # Check if we need to reflect the sourcetree.
   # This could fetch dependencies if required.
   # A 1 here means we have no sourcetree.
   #
   if [ ${dbrval} -ge 2 ]
   then
      reflectflags='' # db "force" reflect
   fi

   # run task sourcetree, if present (0) or was dirty (2)
   if [ ${dbrval} -ne 1 ]
   then
      case ":${MULLE_SDE_REFLECT_CALLBACKS:-}:" in
         *:sourcetree:*)
            r_concat "${tasks}" "sourcetree"
            tasks="${RVAL}"
         ;;
      esac
   fi

   if [ "${target}" = 'all' -o "${target}" = 'project' ]
   then
      include "sde::reflect"

      sde::reflect::main ${reflectflags} ${tasks} || fail "reflect fail" 1
   fi
}


#
# TODO: option to make a deep check on sourcetrees in addition to shallow
#       only, clean all if an inferior sourcetree is dirty (though this
#       won't catch sourcechanges), so maybe pointless
#
sde::craft::perform_clean_if_needed()
{
   log_entry "sde::craft::perform_clean_if_needed" "$@"

   local dbrval="$1"
   local mode="${2:-DEFAULT}"

   local cleandomain

   #
   # at this point, it's better to clean, because cmake caches might
   # get outdated (sourcetree syncs don't run this often)
   #
   case "${mode}" in
      'DEFAULT')
         if [ "${MULLE_SDE_CLEAN_BEFORE_CRAFT}" != 'YES' ]
         then
            if [ "${dbrval}" -lt 2  ]
            then
               return $dbrval
            fi
         fi
      ;;

      'NO')
         return $dbrval
      ;;

      'ALL')
         cleandomain='all'
      ;;

      'TIDY')
         cleandomain='tidy'
         dbrval=3
      ;;

      'GRAVETIDY')
         cleandomain='gravetidy'
         dbrval=3
      ;;

      'YES')
      ;;

      *)
         cleandomain="${mode}"
      ;;
   esac

   include "sde::clean"

   cleandomain="${cleandomain:-${MULLE_SDE_CLEAN_DEFAULT:-default}}"

   log_info "Clean ${C_RESET_BOLD}${cleandomain}"
   sde::clean::main --no-test ${cleandomain}
   return $dbrval
}


sde::craft::create_craftorder_if_needed()
{
   log_entry "sde::craft::create_craftorder_if_needed" "$@"

   local target="$1"
   local craftorderfile="$2"
   local cachedir="$3"
   local dbrval="$4"

   include "sde::craftorder"

   #
   # Possibly build a new craftorder file for sourcetree changes
   #
   case "${target}" in
      'craftorder'|'all')
         case ${dbrval} in
            0)
               sde::craftorder::create_file_if_needed "${craftorderfile}" "${cachedir}"
               return $?
            ;;

            1)
            ;;

            *)
               sde::craftorder::create_file "${craftorderfile}" "${cachedir}"
               return $?
            ;;
         esac
      ;;
   esac
}


sde::craft::_target()
{
   log_entry "sde::craft::_target" "$@"

   local target="$1"
   local project_cmdline="$2"
   local craftorder_cmdline="$3"
   local craftorderfile="$4"
   local flags="$5"
   local project_arguments="$6"
   local craftorder_arguments="$7"

   [ $# -eq 7 ] || _internal_fail "API error"

   # uses rexekutor because -n flag should be passed down
   case "${target}" in
      'all')
         if [ -f "${craftorderfile}" ]
         then
            eval_rexekutor "${craftorder_cmdline}" \
                                 --craftorder-file "'${craftorderfile}'" \
                              craftorder \
                                 --no-memo-makeflags "'${flags}'" \
                                 "${craftorder_arguments}" || return 1
         else
            log_fluff "No craftorderfile so skipping craftorder craft step"
         fi
      ;;

      'craftorder')
         if [ -f "${craftorderfile}" ]
         then
            eval_rexekutor "${craftorder_cmdline}" \
                                 --craftorder-file "'${craftorderfile}'" \
                              craftorder \
                                 --no-memo-makeflags "'${flags}'" \
                                 "${craftorder_arguments}"  || return 1
         else
            log_info "There are no dependencies or libraries to build"
            log_fluff "${craftorderfile} does not exist"
            log_fluff "Target is \"craftorder\" so no attempt to build project"
         fi
      ;;

      "")
         _internal_fail "target is empty"
      ;;

      *)
         if [ -f "${craftorderfile}" ]
         then
            eval_rexekutor "${craftorder_cmdline}" \
                                 --craftorder-file "'${craftorderfile}'" \
                              "${target}" \
                                 --no-memo-makeflags "'${flags}'" \
                                 "${craftorder_arguments}"  || return 1
         else
            log_info "There are no dependencies or libraries to build"
            log_fluff "${craftorderfile} does not exist"
         fi
      ;;
   esac

   # project doesn't pay of in multiphase
   case "${target}" in
      'project')
         MULLE_USAGE_NAME="${MULLE_USAGE_NAME} ${target}" \
            eval_rexekutor "${project_cmdline}" project "${project_arguments}"  || return 1
      ;;

      'all')
         MULLE_USAGE_NAME="${MULLE_USAGE_NAME} craft" \
            eval_rexekutor "${project_cmdline}" project "${project_arguments}"  || return 1
      ;;
   esac

}


sde::craft::target()
{
   log_entry "sde::craft::target" "$@"

   local old

   old="${MULLE_FLAG_LOG_EXEKUTOR}"
   if [ "${MULLE_FLAG_LOG_VERBOSE}" = 'YES' ]
   then
      MULLE_FLAG_LOG_EXEKUTOR='YES'
   fi

   local rc

   sde::craft::_target "$@"
   rc=$?

   MULLE_FLAG_LOG_EXEKUTOR="${old}"
   return $rc
}


sde::craft::r_scan_build_executable()
{
   log_entry "sde::craft::r_scan_build_executable" "$@"

   local tool

   tool="${MULLE_SCAN_BUILD:-}"
   if [ -z "${tool}" ]
   then
      case "${PROJECT_DIALECT}" in
         objc)
            case "${MULLE_UNAME}" in
               windows)
                  tool="scan-build.exe" # sic
               ;;

               *)
                  tool="mulle-scan-build"
               ;;
            esac
         ;;
      esac
   fi

   if [ -z "${tool}" ]
   then
      case "${MULLE_UNAME}" in
         windows)
            tool="scan-build.exe"
         ;;

         *)
            tool="scan-build"
         ;;
      esac
   fi

   local toolpath

   if ! toolpath="`command -v "${tool}" `"
   then
      fail "Analyzer tool ${C_RESET_BOLD}${tool}${C_ERROR} is not available in PATH"
   fi

   RVAL="${toolpath}"
}


sde::craft::r_scan_build_anaylzer()
{
   log_entry "sde::craft::r_scan_build_anaylzer" "$@"

   local scanbuild="$1"

   RVAL=

   case "${scanbuild}" in
      mulle-scan-build*)
         local compiler

         compiler="`command -v "mulle-clang" `"
         r_resolve_symlinks "${compiler}"
      ;;
   esac
}


sde::craft::r_buildstyle_option()
{
   log_entry "sde::craft::r_buildstyle_option" "$@"

   local name="$1"
   local buildstyle="$2"

   RVAL=
   case "${buildstyle}" in
      [Rr][Ee][Ll][Ee][Aa][Ss][Ee])
         log_verbose "${name} buildstyle is Release"
         RVAL="--release"
      ;;

      [Rr][Ee][Ll][Dd][Ee][Bb][Uu][Gg])
         log_verbose "${name} buildstyle is RelDebug"
         RVAL="--release-debug"
      ;;

      [Dd][Ee][Bb][Uu][Gg])
         log_verbose "${name} buildstyle is Debug"
         RVAL="--debug"
      ;;

      [Tt][Ee][Ss][Tt])
         log_verbose "${name} buildstyle is test"
         RVAL="--test --library-style dynamic"
      ;;
   esac
}


sde::craft::_run_cppcheck()
{
   log_entry "sde::craft::_run_cppcheck" "$@"

   local buildstyle="$1"

   CPPCHECK="${CPPCHECK:-`command -v cppcheck`}"
   if [ -z "${CPPCHECK}" ]
   then
      fail "You need to have cppcheck (https://cppcheck.net) installed"
   fi

   # -j <n> is not that much faster but breaks the progress meter
   CPPCHECKFLAGS="${CPPCHECKFLAGS:---inconclusive \
             --enable=warning,performance,portability \
             --max-ctu-depth=8}"

   local platforms64="unix64,win64"
   local platforms32="unix32,win32A,win32W,mips32"
   local platforms16="pic16"
   local platforms8="avr8,elbrus-e1cp,pic8,pic8-enhanced"

   local key
   local platforms

   key="${CPPCHECKPLATFORMS}"
   key="${key%bit}"
   key="${key%\ }"
   case "${key}" in
      64|64+)
         platforms="${platforms64}"
      ;;

      32)
         platforms="${platforms32}"
      ;;

      16)
         platforms="${platforms16}"
      ;;

      8)
         platforms="${platforms8}"
      ;;

      32+)
         platforms="${platforms64},${platforms32}"
      ;;

      16+|objc)  # can't do objc with less than 16 bit
         platforms="${platforms64},${platforms32},${platforms16}"
      ;;

      all|c)
         platforms="${platforms64},${platforms32},${platforms16},${platforms8}"
      ;;

      8-64)
         platforms="avr8,pic16,win32A,unix64"
      ;;

      "")
         platforms="native"
      ;;

      *)
         platforms="${CPPCHECKPLATFORMS}"
      ;;
   esac

   local platform
   local kitchen_dir

   #
   # TODO, if we produce no compile_commands.json could fallback to
   # PROJECT_SOURCE_DIR here for non-cmake projects
   #
   .foreachitem platform in ${platforms}
   .do
      log_info "Platform ${C_MAGENTA}${C_BOLD}${platform}"

      kitchen_dir="$(mulle-sde --platform "${platform}" \
                               --configuration "${buildstyle:-Debug}" \
                               kitchen-dir)"
      eval_exekutor "'${CPPCHECK}'" \
                    "${CPPCHECKFLAGS}" \
                    "${CPPCHECKAUXFLAGS}" \
                    --platform="'${platform}'" \
                    --project="'${kitchen-dir}/compile_commands.json'"
      echo
   .done
}

sde::craft::run_cppcheck()
{
   log_entry "sde::craft::run_cppcheck" "$@"

   local old

   old="${MULLE_FLAG_LOG_EXEKUTOR}"
   if [ "${MULLE_FLAG_LOG_VERBOSE}" = 'YES' ]
   then
      MULLE_FLAG_LOG_EXEKUTOR='YES'
   fi

   local rc

   sde::craft::_run_cppcheck "$@"
   rc=$?

   MULLE_FLAG_LOG_EXEKUTOR="${old}"
   return $rc
}


sde::craft::run_tests()
{
   log_entry "sde::craft::run_tests" "$@"

   local buildstyle="$1"

   if [ ! -d test ]
   then
      return
   fi

   rexekutor mulle-sde ${MULLE_TECHNICAL_FLAGS} test crun || return 1
}


sde::craft::check_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} check [options]

   Configure and compile the project sources with -fsyntax-only, without
   linking. This is a fast syntax and type check after edits. It is also
   available as \`${MULLE_USAGE_NAME} craft --check\`.

   By default the native platform is checked, if it is an enabled platform.
   Use --platform to check a cross platform instead.

   Use \`${MULLE_USAGE_NAME} recheck\` to clean tidy, recraft dependencies, then check.

Options:
   -h                      : show this usage
   -c|--clean              : clean default domains before checking
   -a|-C|--all|--clean-all : clean all before checking
   -g|--clean-gravetidy    : clean gravetidy before checking
   --tidy                  : clean tidy before checking
   --clean-domain <domain> : clean this domain before checking
   --no-clean              : do not clean before checking
   --platform <name>       : check for this platform (default: native)
EOF
   exit 1
}


#
# Dont't make it too complicated, mulle-sde craft builds 'all' or the desired
# user selected style.
#
sde::craft::check()
{
   log_entry "sde::craft::check" "$@"

   local OPTION_CLEAN='NO'
   local OPTION_PLATFORM=""

   while [ $# -ne 0 ]
   do
      if options_technical_flags "$1"
      then
         shift
         continue
      fi

      case "$1" in
         -h|--help|help)
            sde::craft::check_usage
         ;;

         -c|--clean)
            OPTION_CLEAN='YES'
         ;;

         -a|-C|--all|--clean-all)
            OPTION_CLEAN='ALL'
         ;;

         --clean-domain|--from)
            [ $# -eq 1 ] && sde::craft::check_usage "Missing argument to \"$1\""
            shift

            OPTION_CLEAN="$1"
         ;;

         --tidy)
            OPTION_CLEAN='TIDY'
         ;;

         -g|--clean-gravetidy|--gravetidy)
            OPTION_CLEAN='GRAVETIDY'
         ;;

         --no-clean)
            OPTION_CLEAN='NO'
         ;;

         --platform)
            [ $# -eq 1 ] && sde::craft::check_usage "Missing argument to \"$1\""
            shift

            OPTION_PLATFORM="$1"
         ;;

         -*)
            sde::craft::check_usage "Unknown option \"$1\""
         ;;

         *)
            sde::craft::check_usage "Unknown argument \"$1\""
         ;;
      esac

      shift
   done

   local dependency_dir

   dependency_dir="${DEPENDENCY_DIR:-${MULLE_CRAFT_DEPENDENCY_DIR}}"

   if [ "${OPTION_CLEAN}" != 'NO' ]
   then
      sde::craft::perform_clean_if_needed 0 "${OPTION_CLEAN}"
   fi

   if [ "${OPTION_CLEAN}" != 'NO' ] ||
      [ ! -z "${dependency_dir}" -a ! -d "${dependency_dir}" ]
   then
      log_info "Craft dependencies"
      if [ ! -z "${OPTION_PLATFORM}" ]
      then
         sde::craft::main --no-clean --platform "${OPTION_PLATFORM}" craftorder || return 1
      else
         sde::craft::main --no-clean craftorder || return 1
      fi
   fi

   local platform

   platform="${OPTION_PLATFORM}"
   if [ -z "${platform}" ]
   then
      include "sde::platform"

      #
      # The fast check is a native developer tool. Select the native platform
      # explicitly, so that an enabled cross platform at the end of
      # MULLE_CRAFT_PLATFORMS does not hijack the check. If the native
      # platform is not enabled, leave the choice to mulle-craft.
      #
      if [ -z "${MULLE_CRAFT_PLATFORMS}" ] ||
         sde::platform::r_matching_token "${MULLE_CRAFT_PLATFORMS}" "${MULLE_UNAME}"
      then
         platform="${MULLE_UNAME}"
      fi
   fi

   if [ ! -z "${platform}" ]
   then
      exekutor "${MULLE_CRAFT:-mulle-craft}" \
                  ${MULLE_TECHNICAL_FLAGS} \
                  --no-motd \
                  --platform "${platform}" \
               project \
                  --syntax-check
   else
      exekutor "${MULLE_CRAFT:-mulle-craft}" \
                  ${MULLE_TECHNICAL_FLAGS} \
                  --no-motd \
               project \
                  --syntax-check
   fi
}


sde::craft::main()
{
   log_entry "sde::craft::main" "$@"

   local OPTION_REFLECT='YES'
   local OPTION_MOTD='YES'
   local OPTION_RUN='NO'
   local OPTION_TEST='NO'
   local OPTION_CHECK='NO'
   local OPTION_CLEAN='DEFAULT'
   local OPTION_SYNCFLAGS=""
   local OPTION_ANALYZE=""
   local OPTION_CPPCHECK='NO'
   local OPTION_PLATFORM=""
   local OPTION_SDK=""

   log_debug "PROJECT_TYPE=${PROJECT_TYPE}"

   local buildstyle=""
   local craftorder_buildstyle=""

   while [ $# -ne 0 ]
   do
      # (???)
      # reparse technical flags here, because we want to have -v and friends
      # even if we use the "craft" alias inside the subshell (???)
      #
      if options_technical_flags "$1"
      then
         shift
         continue
      fi

      case "$1" in
         -h|--help|help)
            sde::craft::usage
         ;;

         # clean options
         -c|--clean)
            OPTION_CLEAN='YES'
         ;;


         -a|-C|--all|--clean-all)
            OPTION_CLEAN='ALL'
         ;;

         --clean-domain|--from)
            [ $# -eq 1 ] && sde::craft::usage "Missing argument to \"$1\""
            shift

            OPTION_CLEAN="$1"
         ;;

         --tidy)
            OPTION_CLEAN='TIDY'
         ;;

         -g|--clean-gravetidy|--gravetidy)
            OPTION_CLEAN='GRAVETIDY'
         ;;

         # for vibecoding, when cleaning gets tedious (i.e. before api list)
         --no-clean)
            OPTION_CLEAN='NO'
         ;;


         # other options
         --analyze)
            OPTION_ANALYZE=YES
         ;;

         --analyze-dir)
            [ $# -eq 1 ] && sde::craft::usage "Missing argument to \"$1\""
            shift

            MULLE_SCAN_BUILD_DIR="$1"
         ;;

         --build-type|--build-style)
            [ $# -eq 1 ] && sde::craft::usage "Missing argument to \"$1\""
            shift

            buildstyle="$1"
         ;;

         --platform)
            [ $# -eq 1 ] && sde::craft::usage "Missing argument to \"$1\""
            shift

            OPTION_PLATFORM="$1"
         ;;

         --sdk)
            [ $# -eq 1 ] && sde::craft::usage "Missing argument to \"$1\""
            shift

            OPTION_SDK="$1"
         ;;

         --c-build-type|--c-build-style|--craftorder-build-type|--craftorder-build-style)
            [ $# -eq 1 ] && sde::craft::usage "Missing argument to \"$1\""
            shift

            craftorder_buildstyle="$1"
         ;;

         --debug|--release)
            r_capitalize "${1:2}"
            buildstyle="${RVAL}"
         ;;

         --cppcheck)
            OPTION_CPPCHECK='YES'
         ;;

         --check|--syntax-only)
            OPTION_CHECK='YES'
         ;;

         --dump-env)
            echo ">>>>>>>>>>>>>>>>>> [ ENV ] >>>>>>>>>>>>>>>>>>>>>>>>" >&2
            rexekutor env | sort >&2
            echo "<<<<<<<<<<<<<<<<<< [ ENV ] <<<<<<<<<<<<<<<<<<<<<<<<" >&2
            exit 1
         ;;

         --no-motd)
            OPTION_MOTD='NO'
         ;;

         --reflect)
            OPTION_REFLECT='YES'
         ;;

         -q|--quick|no-update|no-reflect|--no-reflect)
            OPTION_REFLECT='NO'
         ;;

         --run)
            OPTION_RUN='YES'
         ;;

         --sync-flags)
            OPTION_SYNCFLAGS="$1"
         ;;

         --parallel)
            OPTION_SERIAL='NO'
         ;;

         --serial|--no-parallel)
            OPTION_SERIAL='YES'
         ;;

         --)
            break
         ;;

         -*)
            sde::craft::usage "Unknown option \"$1\", use -- to pass arguments to mulle-craft"
            break
         ;;

         *)
            break
         ;;
      esac
      shift
   done

   if [ "${OPTION_CHECK}" = 'YES' ]
   then
      if [ ! -z "${OPTION_PLATFORM}" ]
      then
         sde::craft::check --platform "${OPTION_PLATFORM}"
      else
         sde::craft::check
      fi
      return $?
   fi

   local target

   if [ $# -ne 0 ]
   then
      if [ "$1" != '--' ]
      then
         target="$1"
         OPTION_REFLECT='NO'
         shift
      fi

      if [ $# -ne 0 ]
      then
         if [ "$1" != '--' ]
         then
            sde::craft::usage "Superflous arguments \"$*\", use -- to pass arguments to mulle-craft"
         fi
         shift
      fi
   fi

   target="${target:-${MULLE_SDE_TARGET}}"
   target="${target:-${MULLE_SDE_CRAFT_TARGET}}"

   if [ "${target}" = "NONE" ]
   then
      log_fluff "MULLE_SDE_TARGET/MULLE_SDE_CRAFT_TARGET is \"NONE\", so nothing will be built"
      return 0
   fi

   if [ "${PROJECT_TYPE}" = "none" ]
   then
      log_fluff "PROJECT_TYPE is \"none\", so only craftorder will be built"
      target="craftorder"
      OPTION_REFLECT='NO'
   else
      if [ ! -z "${target}" ]
      then
         log_fluff "Target is \"${target}\" set from environment (or commandline)"
      fi
   fi

   target="${target:-all}"

   #
   # if the project is not meant to be built on this host, do nothing. An
   # explicitly requested platform or configured cross platforms bypass this.
   #
   if [ "${target}" != "craftorder" ]
   then
      include "sde::platform"

      if ! sde::platform::r_native_supported
      then
         return 0
      fi
   fi

   #
   # Lock to prevent parallel craft/fetch collisions (e.g. AI running
   # multiple mulle-sde commands concurrently)
   #
   local _lockdir

   _lockdir="${MULLE_VIRTUAL_ROOT}/.mulle/var/craft.lock"
   include "lock"
   lock::acquire "${_lockdir}" 300

   #
   # our craftorder is specific to a host
   #
   [ -z "${PROJECT_TYPE}" ] && _internal_fail "PROJECT_TYPE is undefined"
   [ -z "${MULLE_HOSTNAME}" ] &&  _internal_fail "old mulle-bashfunctions installed"

   include "sde::craftorder"

   local _craftorderfile
   local _cachedir

   sde::craftorder::__get_info

   log_verbose "Check sourcetree for changes"

   #
   # Things to do:
   #
   #  1. possibly sync the sourcetree db/fs/config if needed
   #  2. possibly run a mulle-sde reflect if needed
   #  3. possibly create a new craftorder file
   #  4. possibly clean build
   #
   local dbrval
   local rc

   if [ "${MULLE_FLAG_MAGNUM_FORCE}" = 'YES' ]
   then
      dbrval=3
   else
      rexekutor "${MULLE_SOURCETREE:-mulle-sourcetree}" \
                    --virtual-root \
                     ${MULLE_TECHNICAL_FLAGS:-} \
                     ${MULLE_SOURCETREE_FLAGS:-} \
                    -s \
                     dbstatus
      dbrval="$?"

      local statuses

      statuses=("\"ok\"" "\"missing\"" "\"dirty\"")
      log_verbose "Sourcetree status is ${statuses[dbrval]:-$dbrval}"
   fi

   # do the clean first as it wipes the database
   sde::craft::perform_clean_if_needed "${dbrval}" "${OPTION_CLEAN}"
   dbrval=$?

   sde::craft::perform_fetch_if_needed "${dbrval}"

   # reflect after fetch, as we might have gotten (or lost) embedded deps
   if [ "${OPTION_REFLECT}" != 'NO' ]
   then
      sde::craft::perform_mainproject_reflect_if_needed "${target}" "${dbrval}"
   fi

   if ! sde::craft::create_craftorder_if_needed "${target}" \
                                                "${_craftorderfile}" \
                                                "${_cachedir}" \
                                                "${dbrval}"
   then
      fail "Could not create craftorder"
   fi


   #
   # we have to check that our craftorder dependencies have reflected to the
   # same sourcetree name. Usually this should be quick, as this is very rare
   #
   if ! sde::craft::r_perform_craftorder_reflects_if_needed "${_craftorderfile}"
   then
      fail "Could not perform reflects"
   fi

   if [ ! -z "${RVAL}" ]
   then
      _log_warning "There have been changes in the dependencies ${RVAL}.
${C_INFO}You may need to make multiple clean all/craft cycles to pick them all up."
   fi

   #
   # there is a possibility, that a reflection changes the craftorder though!
   #

   #
   #
   # by default, we don't want to see the craftorder verbosity
   # but do like to see project verbosity
   #
   local craftorder_cmdline
   local project_cmdline
   local flags

   flags="${MULLE_TECHNICAL_FLAGS:-}"

   craftorder_cmdline="'${MULLE_CRAFT:-mulle-craft}' ${flags}"

#
# no more since the warning grepper exists now
#
#   if [ -z "${flags}" -a "${MULLE_FLAG_LOG_TERSE}" != 'YES' ]
#   then
#      flags="-v"
#   fi

   project_cmdline="'${MULLE_CRAFT:-mulle-craft}' ${flags}"

   #
   # --platform and --sdk are main-level mulle-craft options, so they must
   # appear before the craftorder/project subcommand. Forward them to both
   # cmdlines.
   #
   if [ ! -z "${OPTION_PLATFORM}" ]
   then
      craftorder_cmdline="${craftorder_cmdline} --platform '${OPTION_PLATFORM}'"
      project_cmdline="${project_cmdline} --platform '${OPTION_PLATFORM}'"
   fi

   if [ ! -z "${OPTION_SDK}" ]
   then
      craftorder_cmdline="${craftorder_cmdline} --sdk '${OPTION_SDK}'"
      project_cmdline="${project_cmdline} --sdk '${OPTION_SDK}'"
   fi

   # keep flags around for no-memo-flags

   if [ "${OPTION_MOTD}" = 'YES' ]
   then
      project_cmdline="${project_cmdline} '--motd'"
   fi

   if [ "${OPTION_ANALYZE}" = 'YES' ]
   then
      local scanbuild

      sde::craft::r_scan_build_executable
      scanbuild="${RVAL}"

      sde::craft::r_scan_build_anaylzer "${scanbuild}"
      analyzer="${RVAL}"

      local cmdline

      cmdline="'${scanbuild}' ${MULLE_SCAN_BUILD_OPTIONS:-} \
-o '${MULLE_SCAN_BUILD_DIR:-${KITCHEN_DIR:-kitchen}}/analyzer'"

      if [ ! -z "${analyzer}" ]
      then
         cmdline="${cmdline} -v --use-analyzer '${analyzer}'"
      fi

      # add some analyzers to default
      #
      cmdline="${cmdline} \
-enable-checker optin.performance.Padding \
-enable-checker optin.portability.UnixAPI \
-enable-checker osx.NumberObjectConversion \
-enable-checker osx.ObjCProperty \
-enable-checker osx.cocoa.AutoreleaseWrite \
-enable-checker osx.cocoa.ClassRelease \
-enable-checker osx.cocoa.Dealloc \
-enable-checker osx.cocoa.ClassRelease \
-enable-checker osx.cocoa.IncompatibleMethodTypes \
-enable-checker osx.cocoa.Loops \
-enable-checker osx.cocoa.MissingSuperCall \
-enable-checker osx.cocoa.Loops \
-enable-checker osx.cocoa.NonNilReturnValue  \
-enable-checker osx.cocoa.Loops \
-enable-checker osx.cocoa.RetainCount \
-enable-checker osx.cocoa.RunLoopAutoreleaseLeak \
-enable-checker osx.cocoa.SelfInit  \
-enable-checker osx.cocoa.SuperDealloc \
-enable-checker osx.cocoa.UnusedIvars \
-enable-checker osx.cocoa.VariadicMethodTypes \
-enable-checker security.FloatLoopCounter \
-enable-checker security.insecureAPI.bzero \
-enable-checker security.insecureAPI.bcopy \
-enable-checker security.insecureAPI.bcmp"

      project_cmdline="${cmdline} ${project_cmdline}"
   fi

   local arguments

   arguments=""
   if [ "${MULLE_SDE_ALLOW_BUILD_SCRIPT:-}" = 'YES' ]
   then
      arguments="--allow-script"
   fi

   local mulle_make_flags

   mulle_make_flags="${MULLE_CRAFT_MAKE_FLAGS}"

   if [ "${OPTION_ANALYZE}" = 'YES' ]
   then
      r_concat "${mulle_make_flags}" "--analyze"
      mulle_make_flags="${RVAL}"
   fi

   local runstyle
   local need_dashdash='YES'

   while [ $# -ne 0  ]
   do
      if [ "$1" = '--' ]
      then
         need_dashdash='NO'
      fi

      case "$1" in
         --release|--debug|--test)
            buildstyle="${1:2}"
         ;;
      esac

      r_concat "${arguments}" "'$1'"
      arguments="${RVAL}"
      shift
   done

   if [ ! -z "${mulle_make_flags:-}" ]
   then
      if [ "${need_dashdash}" = 'YES' ]
      then
         r_concat "${arguments}" '--'
         arguments="${RVAL}"
      fi

      local i

      .for i in ${mulle_make_flags}
      .do
         r_concat "${arguments}" "'$i'"
         arguments="${RVAL}"
      .done
   fi

   if [ "${OPTION_SERIAL}" = 'YES' ]
   then
      r_concat '--serial' "${arguments}"
      arguments="${RVAL}"
   fi


   if [ -z "${buildstyle:-}" ]
   then
      buildstyle="${MULLE_SDE_CRAFT_STYLE:-}"
      if [ ! -z "${buildstyle:-}" ]
      then
         log_verbose "Buildstyle set from MULLE_SDE_CRAFT_STYLE (${buildstyle})"
      fi
   fi

   local project_arguments

   case "${buildstyle}" in
      [Rr][Ee][Ll][Ee][Aa][Ss][Ee])
         log_verbose "Buildstyle is Release"
         runstyle="Release"
         project_arguments="--release"
      ;;

      [Rr][Ee][Ll][Dd][Ee][Bb][Uu][Gg])
         log_verbose "Buildstyle is RelDebug"
         runstyle="RelDebug"
         project_arguments="--release-debug"
      ;;

      [Dd][Ee][Bb][Uu][Gg])
         log_verbose "Buildstyle is Debug"
         runstyle="Debug"
         project_arguments="--debug"
      ;;

      [Tt][Ee][Ss][Tt])
         log_verbose "Buildstyle is test"
         project_arguments="--test --library-style dynamic"
      ;;

      *)
         runstyle="" # erase unknown buildstyle
      ;;
   esac

   if [ -z "${craftorder_buildstyle:-}" ]
   then
      craftorder_buildstyle="${MULLE_SDE_CRAFTORDER_STYLE:-}"
      if [ ! -z "${craftorder_buildstyle:-}" ]
      then
         log_verbose "Craftorder buildstyle set from MULLE_SDE_CRAFTORDER_STYLE (${craftorder_buildstyle})"
      else
         craftorder_buildstyle="${MULLE_SDE_CRAFT_STYLE:-}"
         if [ ! -z "${craftorder_buildstyle:-}" ]
         then
            log_verbose "Craftorder buildstyle set from MULLE_SDE_CRAFT_STYLE (${craftorder_buildstyle})"
            craftorder_buildstyle="${MULLE_SDE_CRAFT_STYLE:-}"
         else
            craftorder_buildstyle="${buildstyle:-}"
         fi
      fi
   fi

   local craftorder_arguments

   case "${craftorder_buildstyle}" in
      [Rr][Ee][Ll][Ee][Aa][Ss][Ee])
         log_verbose "Craftorder buildstyle is Release"
         craftorder_arguments="--release"
      ;;

      [Rr][Ee][Ll][Dd][Ee][Bb][Uu][Gg])
         log_verbose "Craftorder buildstyle is RelDebug"
         craftorder_arguments="--release-debug"
      ;;

      [Dd][Ee][Bb][Uu][Gg])
         log_verbose "Craftorder buildstyle is Debug"
         craftorder_arguments="--debug"
      ;;

      [Tt][Ee][Ss][Tt])
         log_verbose "Craftorder buildstyle is test"
         craftorder_arguments="--test --library-style dynamic"
      ;;
   esac

   #
   # always specify is better, because then we don't get accidentally
   # mulle-clang as the C compiler.
   #
   # if plain C, don't emit language
   #if [ "${PROJECT_LANGUAGE}" != "${PROJECT_DIALECT}" ] && \
   #   ! [ "${PROJECT_LANGUAGE}" = "c" -a -z "${PROJECT_DIALECT}" ]
   #then
   # can only do this for the project, which makes it kinda pointless
   #
   #   r_concat "--language c --dialect ${PROJECT_DIALECT}" "${project_cmdline}"
   #   project_cmdline="${RVAL}"
   #fi

   log_fluff "Craft ${C_RESET_BOLD}${target}${C_FLUFF} of project ${C_MAGENTA}${C_BOLD}${PROJECT_NAME}"

   r_concat "${arguments}" "${project_arguments}"
   project_arguments="${RVAL}"

   #
   # The project craft is allowed to regenerate reflection artifacts
   # (objc-deps.inc) in cmake. Dependencies (craftorder) must not, as they
   # would clobber the (possibly symlinked) source tree. So only the project
   # craft gets the flag. It is passed as YES *or* NO explicitly, because a
   # cmake -D is cached: a later --no-reflect must be able to turn it off
   # again in the same kitchen.
   #
   if [ "${OPTION_REFLECT}" = 'NO' ]
   then
      r_concat "${project_arguments}" "'-DMULLE_REFLECT=NO'"
   else
      r_concat "${project_arguments}" "'-DMULLE_REFLECT=YES'"
   fi
   project_arguments="${RVAL}"

   r_concat "${arguments}" "${craftorder_arguments}"
   craftorder_arguments="${RVAL}"

   rc=0

   sde::craft::target "${target}"  \
                      "${project_cmdline}" \
                      "${craftorder_cmdline}" \
                      "${_craftorderfile}" \
                      "${flags}" \
                      "${project_arguments}" \
                      "${craftorder_arguments}" || rc=$?

   if [ ${rc} -eq 0 ]
   then
      log_verbose "Craft was successful"

      if [ "${OPTION_TEST}" = 'DEFAULT' -a "${MULLE_SDE_TEST_AFTER_CRAFT}" = 'YES' ] \
         || [ "${OPTION_TEST}" = 'YES' ]
      then
         sde::craft::run_tests || rc=$?
      fi
   fi

   if [ ${rc} -eq 0 -a "${OPTION_CPPCHECK}" = 'YES' ]
   then
      sde::craft::run_cppcheck "${buildstyle}" || rc=$?
   fi

   if [ ${rc} -eq 0 -a "${OPTION_RUN}" = 'YES' ]
   then
      local executable

      #
      # should ask cmake or someone else for the executable name
      # should check environment for EXECUTABLE_DEBUG or EXECUTABLE_RELEASE
      # and so on
      #
      executable="${KITCHEN_DIR:-kitchen}/${runstyle:-Debug}/${PROJECT_NAME}"
      if [ -x "${executable}" ]
      then
         exekutor "${executable}" || rc=$?
      else
         log_error "Can't find executable to run (${executable})"
         rc=1
      fi
   fi

   lock::release "${_lockdir}"
   return ${rc}
}


sde::craft::craftstatus_main()
{
   log_entry "sde::craft::craftstatus_main" "$@"

   local _craftorderfile
   local _cachedir

   include "sde::craftorder"

   sde::craftorder::__get_info

   if [ ! -f "${_craftorderfile}" ]
   then
      log_info "There is no craftinfo yet. It will be available after the next craft"
      return 1
   fi

   MULLE_USAGE_NAME="${MULLE_USAGE_NAME}" \
      exekutor "${MULLE_CRAFT:-mulle-craft}" \
                     ${MULLE_TECHNICAL_FLAGS:-} \
                     --craftorder-file "${_craftorderfile}" \
                  status \
                     "$@"
}
