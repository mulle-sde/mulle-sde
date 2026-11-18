# shellcheck shell=bash
#
#   Copyright (c) 2019 Nat! - Mulle kybernetiK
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
#   may be used to endorse or promote debugs derived from this software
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
MULLE_SDE_DEBUG_SH='included'

sde::debug::usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

    cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} debug [options] <command>

   Debug support. The debugger is usually gdb or lldb or some variation.
   This command can start a debugger of your choice with the project
   executable. It can also provide helpful output for IDE
   For AI: you can get a stacktrace with the stacktrace command for known
   crashing executables. This requires 'gdb'.
   You can specify an arbitrary executable (needs to have a / in the filename):

      ${MULLE_USAGE_NAME} debug stacktrace ./my.exe

   The debugger is run in the mulle-sde environment.

Commands:
   run                  : debug most recent executable
   stacktrace           : get stacktrace from most recent executable
   sublime-debug        : emit debug settings to place in your .sublime-project
   vscode-debug         : emit debug settings to place in your launch.json

Options:
   -h                   : show this usage
   --configuration <c>  : set configuration, like "Debug"
   --debug              : shortcut for --configuration Debug
   --debugger <exe>     : use <exe> as debugger path
   --executable <exe>   : use <exe> as explicit executable path
   --leak               : trace mulle-objc leaks
   --no-zombie          : do not trace mulle-objc zombies
   --release            : shortcut for --configuration Release
   --restrict           : run debug with restricted environment
   --sdk <sdk>          : set sdk
   --select             : select a debugger from interactive menu
   --stacktrace         : same as the stacktrace command
   --unordered          : don't sort executable menu
   --zombie             : trace mulle-objc zombies (DEFAULT)
   --mulleui-frames <n> : run mulleui executable for <n> frames from start (0)
   --mulleui-trace <nr> : trace drawing calls starting at frame <nr> (0 = start)
   --mulleui-trace-off  : disable drawing-call tracing

EOF
   exit 1
}


sde::debug::debug_usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} debug [options] [arguments] ...

   Debug the main executable of the given project, with the arguments given.
   The executable will be debugged outside of the mulle-sde environment.
   So unless --no-mudo is given, environment variables from \`mulle-sde env\`
   are NOT available.

Options:
   --         : pass remaining options as arguments
   -e         : mudo flag when debugging the main executable
   -E         : mudo flag when debugging the main executable (default)
   --no-mudo  : do not run mudo

EOF
   exit 1
}



sde::debug::r_user_choses_debugger()
{
   log_entry "sde::debug::r_user_chosen_debugger" "$@"

   local debuggers="$1"
   local reselect="$2"


   local row
   row=0

   if [ "${reselect}" != 'NO' ]
   then
      rexekutor mudo -f mulle-menu --title "Choose debugger:" \
                                   --final-title "" \
                                   --options "${debuggers}"
      row=$?

      log_debug "row=${row}"
   fi

   r_line_at_index "${debuggers}" $row
   [ ! -z "${RVAL}" ]
}


sde::debug::r_installed_debuggers()
{
   log_entry "sde::debug::r_installed_debuggers" "$@"

   local debuggers="$1"

   local existing_debuggers
   local debugger

   .foreachpath debugger in ${debuggers}
   .do
      if mudo -f which "${debugger}" > /dev/null 2>&1
      then
         r_add_line "${existing_debuggers}" "${debugger}"
         existing_debuggers="${RVAL}"
      fi
   .done
   RVAL="${existing_debuggers}"
   log_debug "existing_debuggers: ${existing_debuggers}"
}


sde::debug::r_user_debugger()
{
   log_entry "sde::debug::r_debugger" "$@"

   local reselect="$1"

   local choices

   choices="${MULLE_SDE_DEBUGGERS:-mulle-gdb:seergdb:gdb:lldb:rr}"
   if ! sde::debug::r_installed_debuggers "${choices}"
   then
      fail "No suitable debugger found, please install one of: ${choices}"
   fi

   local debuggers

   debuggers="${RVAL}"

   if ! sde::debug::r_user_choses_debugger "${debuggers}" "${reselect}"
   then
      return 1
   fi
}


sde::debug::r_debugger()
{
   log_entry "sde::debug::r_debugger" "$@"

   local preference="$1"
   local reselect="$2"

   local debugger

   if [ ! -z "${preference}" ]
   then
      debugger="`command -v "${preference}"`"
   fi

   if [ -z "${debugger}" ]
   then
      sde::debug::r_user_debugger "${reselect}"
      debugger="${RVAL}"
   fi

   RVAL="${debugger}"
   [ ! -z "${RVAL}" ]
}


# Return the resolver-backed dependency library searchpath in RVAL.
#
sde::debug::r_dependency_library_searchpath()
{
   log_entry "sde::debug::r_dependency_library_searchpath" "$@"

   local dependency_dir="$1"
   local sdk="$2"
   local platform="$3"
   local configuration="$4"

   [ -z "${dependency_dir}" ] && return 1
   [ -z "${sdk}" ] && sdk="${MULLE_CRAFT_SDK:-Default}"
   [ -z "${platform}" ] && platform="${MULLE_PLATFORM:-${MULLE_UNAME}}"
   [ -z "${configuration}" ] && configuration='Debug'

   RVAL="`rexekutor "${MULLE_CRAFT:-mulle-craft}" \
                     ${MULLE_TECHNICAL_FLAGS} \
                     --dependency-dir "${dependency_dir}" \
                  searchpath \
                     --no-addiction \
                     --if-exists \
                     --sdk "${sdk}" \
                     --platform "${platform}" \
                     --configuration "${configuration}" \
                     library`"
   [ -n "${RVAL}" ]
}



sde::debug::run_main()
{
   log_entry "sde::debug::run_main" "$@"

   local use_mudo='YES'

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::debug::debug_usage
         ;;

         -e|-E)
            MUDO_FLAGS="$1"
         ;;

         --stacktrace)
            stacktrace='YES'
         ;;

         --no-mudo)
            use_mudo='NO'
         ;;

         *)
            break
         ;;

         --)
            shift
            break
         ;;
      esac
      shift
   done

   local executable="${OPTION_EXECUTABLE}"

   if [ -z "${executable}" ]
   then
      case "$1" in
         */*|/*)
            executable="$1"
            shift
         ;;

         *)
            local preferredname

            case "$1" in
               [A-Za-z_]*)
                  preferredname="$1"
                  shift
               ;;
            esac

            include "sde::product"

            if ! sde::product::r_executable "${preferredname}"
            then
               return 1
            fi

            # stupid hack for when kitchen is relative, and the user
            # is not in the project root and RVAL is realtive, not 100%
            # correct..
            if [ ! -x "${RVAL}" ]
            then
               r_filepath_concat "${MULLE_VIRTUAL_ROOT}" "${RVAL}"
            fi
            r_absolutepath "${RVAL}"
            executable="${RVAL}"
         ;;
      esac
   fi

   local debugger
   local preference
   local debugger_preexe
   local debugger_postexe

   if [ -z "${OPTION_SELECT}" -a "${MULLE_VIBECODING}" = 'YES' ]
   then
      OPTION_SELECT='NO'
   fi

   if [ "${stacktrace}" = 'YES' ]
   then
      debugger='gdb'
      debugger_preexe="--batch -ex 'run' -ex 'bt' -ex 'set confirm off' -ex 'quit' --args"
   else
      if [ "${OPTION_SELECT}" != 'YES' ]
      then
         preference="`rexekutor mulle-sde env --this-user get MULLE_SDE_DEBUGGER_CHOICE 2> /dev/null`"
         log_fluff "Retrieved debugger preference: ${preference}"
      fi

      if ! sde::debug::r_debugger "${preference}" "${OPTION_SELECT}"
      then
         log_verbose "No debugger selected"
         return 1
      fi
      debugger="${RVAL}"

      if [ "${debugger}" != "${preference}" ]
      then
         log_verbose "Saving debugger preference: ${debugger}"
         rexekutor mulle-sde env --this-user set MULLE_SDE_DEBUGGER_CHOICE "${debugger}"
      fi


      case "${debugger}" in
         *'rr')
            debugger_preexe='record'
            debugger_postexe='--args'
         ;;
      esac
   fi

   #
   # gather KITCHEN_DIR
   # gather STASH_DIR
   # gather DEPENDENCY_DIR
   # gather ADDICTION_DIR
   # and pass as environment
   #

   log_debug "args: $*"

   local args

   RVAL=""
   for arg in "$@"
   do
      r_concat "${RVAL}" "'${arg}'"
   done

   args="${RVAL}"

   (
      local environment
      local i
      local filename

      eval `mulle-env mulle-tool-env env` || exit 1
      filename="${MULLE_ENV_VAR_DIR}/custom-post-environment.${MULLE_ENV_PID}"

      log_debug "read custom environment from: ${filename}"
      environment="`cat "${filename}" 2> /dev/null`"

      r_concat "${environment}" "${OPTION_ENVIRONMENT}"
      environment="${RVAL}"

      if [ ! -z "${MULLE_VIRTUAL_ROOT}" ]
      then
         ADDICTION_DIR="`mulle-craft addiction-dir`"
         DEPENDENCY_DIR="`mulle-craft dependency-dir`"
         KITCHEN_DIR="`mulle-craft kitchen-dir`"
         STASH_DIR="`mulle-sourcetree stash-dir`"

         r_concat "${environment}" "ADDICTION_DIR='${ADDICTION_DIR}'"
         r_concat "${RVAL}" "DEPENDENCY_DIR='${DEPENDENCY_DIR}'"
         r_concat "${RVAL}" "KITCHEN_DIR='${KITCHEN_DIR}'"
         r_concat "${RVAL}" "STASH_DIR='${STASH_DIR}'"
      fi
      environment="${RVAL}"

      log_debug "PWD='${PWD}'"

      if [ "${use_mudo}" = 'YES' ]
      then
         eval_exekutor mudo "${MUDO_FLAGS}" -f \
                            "${environment}" \
                            "'${debugger}${MULLE_EXE_EXTENSION}'" \
                            "${debugger_preexe}" \
                            "'${executable}'" \
                            "${debugger_postexe}" \
                            "${args}"
      else
         eval_exekutor "'${debugger}${MULLE_EXE_EXTENSION}'" \
                       "${debugger_preexe}" \
                       "'${executable}'" \
                       "${debugger_postexe}" \
                       "${args}"
      fi
   )
}


sde::debug::main()
{
   log_entry "sde::debug::main" "$@"

   local OPTION_CONFIGURATION
   local OPTION_SDK
   local MUDO_FLAGS="-E"
   local OPTION_SELECT
   local OPTION_ENVIRONMENT
   local OPTION_EXECUTABLE
   local OPTION_DEBUG_ENV='DEFAULT'
   local OPTION_MULLEUI_FRAMES
   local OPTION_MULLEUI_START

   if [ "${MULLEUI_VIBECODE}" = 'YES' ]
   then
      log_verbose "MULLEUI_VIBECODE enabled exit after single frame"

      OPTION_MULLEUI_FRAMES=1
   fi

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::debug::usage
         ;;

         --configuration)
            [ $# -eq 1 ] && sde::debug::usage "Missing argument to \"$1\""
            shift
            OPTION_CONFIGURATION="$1"
         ;;

         --debugger)
            [ $# -eq 1 ] && sde::debug::usage "Missing argument to \"$1\""
            shift

            MULLE_SDE_DEBUGGER_CHOICE="$1"
         ;;

         --sdk)
            [ $# -eq 1 ] && sde::debug::usage "Missing argument to \"$1\""
            shift
            OPTION_SDK="$1"
         ;;

         --select|--reselect)
            [ "${MULLE_VIBECODING}" = 'YES' -a "${MULLE_FLAG_MAGNUM_FORCE}" != 'YES' ] && fail "$1 not available with ${C_RESET_BOLD}vibecoding${C_ERROR} enabled"
            OPTION_SELECT='YES'
         ;;

         --restrict|--restrict-environment)
            MUDO_FLAGS=''
         ;;

         --release)
            OPTION_CONFIGURATION='Release'
         ;;

         --mulleui-frames|--mulle-ui-frames)
            [ $# -eq 1 ] && sde::run::usage "Missing argument to \"$1\""
            shift
            OPTION_MULLEUI_FRAMES="$1"
         ;;

         --mulleui-trace|--mulle-ui-trace)
            [ $# -eq 1 ] && sde::run::usage "Missing argument to \"$1\""
            shift
            OPTION_MULLEUI_START="$1"
         ;;

         --mulleui-trace-off|--mulle-ui-trace-off|--no-mulleui-trace|--no-mulle-ui-trace)
            OPTION_MULLEUI_START='off'
         ;;

         --objc-trace-leak|--leak|--trace-leak)
            OPTION_DEBUG_ENV='LEAK'
         ;;

         --objc-trace-zombie|--zombie|--trace-zombie)
            OPTION_DEBUG_ENV='ZOMBIE'
         ;;

         --no-objc-trace-zombie|--no-zombie|--no-trace-zombie)
            OPTION_DEBUG_ENV='NONE'
         ;;

         --debug)
            OPTION_CONFIGURATION="Debug"
         ;;

         --executable)
            [ $# -eq 1 ] && sde::debug::usage "Missing argument to \"$1\""
            shift

            r_simplified_absolutepath "$1" "${MULLE_USER_PWD}"
            OPTION_EXECUTABLE="${RVAL}"
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::debug::usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   case "${OPTION_DEBUG_ENV}" in
      'DEFAULT')
         r_concat "${OPTION_ENVIRONMENT}" "NSZombieEnabled=YES"
         r_concat "${RVAL}" "NSDeallocateZombies=YES"
         OPTION_ENVIRONMENT="${RVAL}"
      ;;

      'ZOMBIE')
         r_concat "${OPTION_ENVIRONMENT}" "MULLE_OBJC_TRACE_ZOMBIE='YES'"
         OPTION_ENVIRONMENT="${RVAL}"
      ;;

      'LEAK')
         r_concat "${OPTION_ENVIRONMENT}" "MULLE_TESTALLOCATOR='3'"
         r_concat "${RVAL}" "MULLE_OBJC_TRACE_LEAK='YES'"
         OPTION_ENVIRONMENT="${RVAL}"
      ;;
   esac

   if [ ! -z "${OPTION_MULLEUI_FRAMES}" ]
   then
      r_concat "${OPTION_ENVIRONMENT}" "UIPureWindowMaxRenderedFrames=${OPTION_MULLEUI_FRAMES}"
      OPTION_ENVIRONMENT="${RVAL}"
   fi

   if [ ! -z "${OPTION_MULLEUI_START}" ]
   then
      r_concat "${OPTION_ENVIRONMENT}" "UIPureWindowStartTraceAtFrame=${OPTION_MULLEUI_START}"
      OPTION_ENVIRONMENT="${RVAL}"
   fi

   if [ "${OPTION_MULLEUI_DEBUG}" = 'YES' ]
   then
      r_concat "${OPTION_ENVIRONMENT}" "UIWindowDebuggingFlags=0x8008"
      r_concat "${RVAL}" "CGContextDebuggingFlags=08008"
      OPTION_ENVIRONMENT="${RVAL}"
   fi

   local cmd="${1:-}"

   local executable
   local kitchen_dir

   [ $# -ne 0 ] && shift

   case "${cmd}" in
      sublime-debug)
         include "sde::product"

         if ! sde::product::r_executable "$@"
         then
            return 1
         fi

         executable="${RVAL}"

         if ! sde::debug::r_debugger "$@"
         then
            return 1
         fi

         local debugger_path

         debugger_path="${RVAL}"

         kitchen_dir="`rexekutor mulle-sde kitchen-dir`"

         echo "{}" \
         | rexekutor jq "\
if .settings == null then .settings = {} else . end \
| (.settings.sublimegdb_workingdir)  |= \"${kitchen_dir}/Debug\" \
| (.settings.sublimegdb_commandline) |= \"${debugger_path} --interpreter=mi ${executable#${kitchen_dir}/Debug/}\" \
"
      ;;

      vscode-debug)
         include "sde::product"

         if sde::product::r_executable  "$@"
         then
            executable="${RVAL}"

            local executable_name

            r_basename "${executable}"
            executable_name="${RVAL%${MULLE_EXE_EXTENSION}}"

            kitchen_dir="`rexekutor mulle-sde kitchen-dir`"

            local dependency_dir
            local dependency_library_searchpath

            dependency_dir="${MULLE_CRAFT_DEPENDENCY_UNQUALIFIED_DIR:-${MULLE_CRAFT_DEPENDENCY_DIR:-${DEPENDENCY_DIR}}}"
            sde::debug::r_dependency_library_searchpath \
               "${dependency_dir}" \
               "${OPTION_SDK:-${MULLE_CRAFT_SDK:-Default}}" \
               "${MULLE_PLATFORM:-${MULLE_UNAME}}" \
               "${OPTION_CONFIGURATION:-Debug}"
            dependency_library_searchpath="${RVAL}"

            local debugger

            if ! sde::debug::r_debugger
            then
               return
            fi
            debugger="${RVAL}"

            local mimode

            mimode="gdb"

            case "${RVAL}" in
               *lldb*)
                  mimode="lldb"
               ;;
            esac

            cat <<EOF
{
    "version": "0.2.0",
    "configurations": [
        {
            "name": "Debug ${executable_name}",
            "type": "cppdbg",
            "request": "launch",
            "stopAtEntry": true,
            "program": "${executable}",
            "args": [],
            "environment": [],
            "cwd": "${kitchen_dir}",
            "additionalSOLibSearchPath": "${dependency_library_searchpath}",
            "MIMode": "${mimode}",
            "miDebuggerPath": "${debugger}",
            "preLaunchTask": "Debug"
        }
    ]
}
EOF
         fi
      ;;

      stacktrace)
         # here we change back to MULLE_USER_PWD
         rexekutor cd "${MULLE_USER_PWD}" || exit 1
         sde::debug::run_main --stacktrace "$@"
      ;;

      run|'')
         sde::debug::run_main "$@"
      ;;

      *)
         sde::debug::run_main "${cmd}" "$@"
      ;;
   esac
}
