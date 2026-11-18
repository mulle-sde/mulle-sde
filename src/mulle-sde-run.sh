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
MULLE_SDE_RUN_SH='included'


sde::run::r_read_hexbytes()
{
   log_entry "sde::run::r_read_hexbytes" "$@"

   local executable="$1"
   local offset="$2"
   local count="$3"
   local value

   value="`dd if="${executable}" bs=1 skip="${offset}" count="${count}" 2> /dev/null \
               | od -An -v -t x1 2> /dev/null \
               | tr -d '[:space:]'`"
   if [ "${#value}" -ne $(( count * 2 )) ]
   then
      return 1
   fi

   RVAL="${value}"
}


sde::run::r_windows_executable_arch()
{
   log_entry "sde::run::r_windows_executable_arch" "$@"

   local executable="$1"
   local bytes

   if ! sde::run::r_read_hexbytes "${executable}" 0 2
   then
      return 1
   fi
   bytes="${RVAL}"

   case "${bytes}" in
      4d5a)
      ;;
      *)
         return 1
      ;;
   esac

   if ! sde::run::r_read_hexbytes "${executable}" 60 4
   then
      return 1
   fi

   local pe_offset

   pe_offset=$(( 16#${RVAL:6:2}${RVAL:4:2}${RVAL:2:2}${RVAL:0:2} ))

   if ! sde::run::r_read_hexbytes "${executable}" "${pe_offset}" 4
   then
      return 1
   fi

   case "${RVAL}" in
      50450000)
      ;;
      *)
         return 1
      ;;
   esac

   if ! sde::run::r_read_hexbytes "${executable}" "$(( pe_offset + 24 ))" 2
   then
      return 1
   fi

   case "${RVAL}" in
      0b02)
         RVAL='64'
         return 0
      ;;
      0b01)
         RVAL='32'
         return 0
      ;;
   esac

   return 1
}


sde::run::preflight_windows_wine_loader()
{
   log_entry "sde::run::preflight_windows_wine_loader" "$@"

   local executable="$1"
   local executable_name="$2"
   local emulator="$3"

   local emulator_cmd
   local emulator_name

   emulator_cmd="${emulator%% *}"
   r_basename "${emulator_cmd}"
   emulator_name="${RVAL}"

   case "${emulator_name}" in
      wine|wine32|wine64)
      ;;
      *)
         return 0
      ;;
   esac

   if ! sde::run::r_windows_executable_arch "${executable}"
   then
      log_verbose "Skipping Windows Wine preflight for \"${executable_name}\": could not determine PE32/PE32+ architecture"
      return 0
   fi

   local arch="${RVAL}"

   case "${arch}" in
      '64')
         if [ "${emulator_name}" = 'wine32' ]
         then
            fail "Cannot run 64-bit Windows test \"${executable_name}\": configured emulator is wine32.
Use wine64 for PE32+ executables (for example: MULLE_EMULATOR__WINDOWS=wine64)."
         fi

         if ! command -v wine64 > /dev/null 2>&1
         then
            fail "Cannot run 64-bit Windows test \"${executable_name}\": wine64 is not installed.
Install it with: sudo apt install wine64"
         fi
      ;;

      '32')
         if ! command -v wine32 > /dev/null 2>&1
         then
            if ! command -v wine > /dev/null 2>&1
            then
               fail "Cannot run 32-bit Windows test \"${executable_name}\": wine32 is not installed.
Install it with: sudo apt install wine32"
            fi
         fi
      ;;
   esac
}


sde::run::r_emulator_for_platform()
{
   log_entry "sde::run::r_emulator_for_platform" "$@"

   local platform="$1"
   
   # Native platform needs no emulator
   if [ "${platform}" = "${MULLE_UNAME}" ]
   then
      RVAL=""
      return 0
   fi
   
   # Look up MULLE_EMULATOR__<PLATFORM> (uppercase)
   local varname
   
   r_uppercase "${platform}"
   varname="MULLE_EMULATOR__${RVAL}"
   
   r_shell_indirect_expand "${varname}"
   
   if [ -z "${RVAL}" ]
   then
      log_warning "Executable is for ${platform} but no emulator configured (set ${varname})"
      return 1
   fi
   
   # Check if emulator command exists
   local emulator_cmd="${RVAL%% *}"  # Get first word
   
   if ! command -v "${emulator_cmd}" >/dev/null 2>&1
   then
      log_warning "Emulator '${emulator_cmd}' not found in PATH"
      return 1
   fi
   
   log_verbose "Using emulator '${RVAL}' for ${platform} executable"
   return 0
}


sde::run::usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   cat <<EOF >&2
Usage:
   ${MULLE_USAGE_NAME} run [options] [arguments] ...

   Run the main executable of the given project, with the arguments given.
   The executable will run within the mulle-sde environment unless -e is
   given. Use standard \`${MULLE_USAGE_NAME}\` flags to define ephemeral environment
   settings for the run:

      mulle-sde -DTRACE=YES run

   In demo and other projects multiple executables may be built. Then specify
   the name of the executable without .exe:

      mulle-sde run mydemo

Options:
   --                   : pass remaining options as arguments
   -e                   : run executable outside of the mulle-sde environment.
   --background         : run executable in the background, ignore timeout (&)
   --timeout <s>        : run executable but stop after 's' seconds
   --mulleui-frames <n> : wall-time: run <n> presented frames after any skip
   --mulleui-fast-forward <n> : wall-time: simulate <n> presented frames first
   --mulleui-dump-frame <n|a-b> : wall-time: dump presented frame(s), no skip (1-based)
   --mulleui-dump-frames <list> : wall-time: forward to and dump absolute frames, then stop
   --forward            : forward between sparse dump frames (default)
   --no-forward         : render continuously instead of forwarding between dumps
   --mulleui-exit-after-dump : exit after the last selected dump frame (default)
   --no-exit-after-dump : keep running after the dump (needs an explicit --timeout)
   --mulleui-unpaced      : start with an unsynced frame rate
   --mulleui-trace <nr> : trace drawing calls starting at frame <nr> (0 = start)
   --mulleui-trace-off  : disable drawing-call tracing

MulleUI capture modes:
   wall-time : counts presented/rendered frames and uses the application/wall
               clock. Options: --mulleui-frames, --mulleui-fast-forward,
               --mulleui-dump-frame, --mulleui-dump-frames.
   tick      : counts fixed simulation ticks and uses simulation time.
               Options are executable arguments, so place them after --:
               --mulleui-advance-ticks <n>
               --mulleui-dump-tick <n>
               --mulleui-dump-ticks <n,n,...>
               --mulleui-dump-path <prefix>
               --replay

   Tick mode is the replay-safe mode. Do not mix wall-time fast-forward with
   tick replay.

Frame capture:
   --mulleui-dump-frame waits for presented frames after any skip. It does not
   skip, so a late frame can miss the run. It exits after the last selected
   frame by default.
   --mulleui-dump-frames uses absolute frames and forwards between entries by
   default: 10,20 fast-forwards to 10, dumps it, forwards to 20, dumps it, then
   exits. It accepts a range (20..40), a sparse list (20,40,60,160), or a mix
   (20..40,100,160). Use --no-forward to render continuously from the first
   selected frame instead. A selected dump range is written synchronously; a
   replay terminate or --timeout can cut it short. Keep ranges small.
   Any dump selector exits after the last selected frame by default (no
   wall-clock timeout). Pass --no-exit-after-dump to keep running, and
   --timeout N to bound such a run.
   Do not combine --mulleui-fast-forward or --mulleui-dump-frames with the game
   template's tick-based --replay. Use tick mode instead.

Examples:
   mulle-sde run --mulleui-fast-forward 370 --mulleui-dump-frame 1
   mulle-sde run --mulleui-dump-frames 370..380
   mulle-sde run --mulleui-dump-frames 20,40,60,160 --mulleui-trace-off
   mulle-sde run --mulleui-dump-frame 20
   mulle-sde run --mulleui-frames 30 demo
   mulle-sde run --mulleui-dump-frame 620 -- --replay
   mulle-sde run -- --mulleui-dump-tick 120 --replay
   mulle-sde run -- --mulleui-dump-ticks 20,60,120 --replay
   mulle-sde run --timeout 90 -- --replay

Options for the executable go after --. Tick options and --replay are
executable arguments. The wall-time dump-frame example with --replay is a
real-time replay, not a fast-forwarded replay.
EOF

   if [ "${MULLE_VIBECODING}" != 'YES' -o "${MULLE_FLAG_MAGNUM_FORCE}" = 'YES' ]
   then
      cat <<EOF >&2
   --mulleui-debug      : select UIWindow debugging flags interactively
EOF
   fi

   cat <<EOF >&2

Environment:
   MULLE_SDE_RUN         : command to run: use \${EXECUTABLE} as variable
   MULLE_SDE_PRE_RUN     : command before executable starts
   MULLE_SDE_POST_RUN    : command after executable has started, implies -b
   MULLE_SDE_RUN_TIMEOUT : default run timeout (ignored by frame-bounded runs:
                           --mulleui-frames and any dump selector that exits
                           after the last selected frame)
   MULLE_SDE_CRAFT_BEFORE_RUN : \`mulle-sde craft\` before running, if YES
   MULLE_EMULATOR__<PLATFORM> : emulator for cross-platform executables
                               (e.g. MULLE_EMULATOR__WINDOWS=wine)
   MULLEUI_VIBECODE      : YES sets --mulleui-frames 1
EOF
   exit 1
}


sde::run::vibecodehelp()
{
   log_entry "sde::run::vibecodehelp" "$@"

   local executablename="$1"

   r_extensionless_basename "${executablename#main-}"
   executablename="${RVAL}"

   local directory

   r_basename "${MULLE_USER_PWD}"
   directory="${RVAL}"

   if [ "${RVAL}" = 'demo' ]
   then
      directory="${MULLE_USER_PWD}/src"
   else
      directory="${MULLE_USER_PWD}/demo/src"
   fi

   if [ ! -z "$(dir_list_files "${directory}"  "main-${executablename}.*" 'f' 2> /dev/null)"  ]
   then
      r_dirname "${directory}"
      _log_info "Did you mean ${C_RESET_BOLD}${executablename}${C_INFO} ? Run this instead:
${C_RESET_BOLD}   (cd \"${RVAL}\" && mulle-sde run ${executablename})"
      return
   fi

   if [ ! -d test ]
   then
      _log_info "Hint: to run tests use
${C_RESET_BOLD}mulle-sde test run ${executablename}.${PROJECT_EXTENSIONS%%:*}"
   fi
}


sde::run::r_parse_dump_frame_token()
{
   log_entry "sde::run::r_parse_dump_frame_token" "$@"

   local token="$1"
   local from
   local to

   r_trim_whitespace "${token}"
   token="${RVAL}"
   if [ -z "${token}" ]
   then
      return 2
   fi

   from="${token%%[.-]*}"
   to="${token##*[.-]}"

   r_trim_whitespace "${from}"
   from="${RVAL}"
   r_trim_whitespace "${to}"
   to="${RVAL}"

   case "${from}" in
      ''|*[!0-9]*)
         return 1
      ;;
   esac
   case "${to}" in
      ''|*[!0-9]*)
         return 1
      ;;
   esac

   from="$(( 10#${from} ))"
   to="$(( 10#${to} ))"
   if [ "${from}" -lt 1 -o "${to}" -lt "${from}" ]
   then
      return 1
   fi

   RVAL="${from} ${to}"
}


sde::run::r_parse_dump_frames()
{
   log_entry "sde::run::r_parse_dump_frames" "$@"

   local frames="$1"
   local fastforward="$2"
   local auto_forward="$3"
   local token
   local from
   local to
   local bad
   local minframe
   local maxframe
   local remaining
   local selection
   local range
   local rc

   bad=0
   minframe=''
   maxframe=''
   selection=''
   remaining="${frames}"

   while [ ! -z "${remaining}" ]
   do
      token="${remaining%%,*}"
      if [ "${token}" = "${remaining}" ]
      then
         remaining=''
      else
         remaining="${remaining#*,}"
      fi

      sde::run::r_parse_dump_frame_token "${token}"
      rc=$?
      if [ "${rc}" -eq 2 ]
      then
         continue
      fi
      if [ "${rc}" -ne 0 ]
      then
         bad=$(( bad + 1 ))
         continue
      fi

      from="${RVAL%% *}"
      if [ -z "${minframe}" ]
      then
         minframe="${from}"
      elif [ "${from}" -lt "${minframe}" ]
      then
         minframe="${from}"
      fi
   done

   if [ "${bad}" -gt 0 ]
   then
      log_warning "--mulleui-dump-frames: ignored ${bad} invalid token(s) in \"${frames}\""
   fi

   if [ -z "${minframe}" ]
   then
      return 1
   fi

   if [ -z "${fastforward}" ]
   then
      if [ "${auto_forward}" = 'NO' ]
      then
         fastforward=0
      else
         fastforward="$(( minframe - 1 ))"
      fi
   else
      case "${fastforward}" in
         ''|*[!0-9]*)
            log_warning "--mulleui-fast-forward \"${fastforward}\" is not a non-negative number"
            return 1
         ;;
      esac
      fastforward="$(( 10#${fastforward} ))"
   fi

   remaining="${frames}"
   while [ ! -z "${remaining}" ]
   do
      token="${remaining%%,*}"
      if [ "${token}" = "${remaining}" ]
      then
         remaining=''
      else
         remaining="${remaining#*,}"
      fi

      sde::run::r_parse_dump_frame_token "${token}"
      rc=$?
      if [ "${rc}" -ne 0 ]
      then
         continue
      fi

      from="${RVAL%% *}"
      to="${RVAL##* }"
      from="$(( from - fastforward ))"
      to="$(( to - fastforward ))"
      if [ "${from}" -lt 1 ]
      then
         from=1
      fi
      if [ "${to}" -lt 1 -o "${to}" -lt "${from}" ]
      then
         continue
      fi
      if [ -z "${maxframe}" ]
      then
         maxframe="${to}"
      elif [ "${to}" -gt "${maxframe}" ]
      then
         maxframe="${to}"
      fi

      if [ "${from}" -eq "${to}" ]
      then
         range="${from}"
      else
         range="${from}-${to}"
      fi
      r_comma_concat "${selection}" "${range}"
      selection="${RVAL}"
   done

   if [ -z "${selection}" ]
   then
      log_warning "--mulleui-dump-frames ${frames} lies before the fast-forward, nothing to dump"
      return 1
   fi

   RVAL="${fastforward}|${selection}|${maxframe}"
}


sde::run::r_parse_dump_segments()
{
   log_entry "sde::run::r_parse_dump_segments" "$@"

   local frames="$1"
   local fastforward="$2"
   local token
   local from
   local to
   local bad
   local remaining
   local segments
   local rc

   bad=0
   segments=''

   if [ ! -z "${fastforward}" ]
   then
      case "${fastforward}" in
         ''|*[!0-9]*)
            log_warning "--mulleui-fast-forward \"${fastforward}\" is not a non-negative number"
            return 1
         ;;
      esac
      fastforward="$(( 10#${fastforward} ))"
   else
      fastforward=0
   fi

   remaining="${frames}"
   while [ ! -z "${remaining}" ]
   do
      token="${remaining%%,*}"
      if [ "${token}" = "${remaining}" ]
      then
         remaining=''
      else
         remaining="${remaining#*,}"
      fi

      sde::run::r_parse_dump_frame_token "${token}"
      rc=$?
      if [ "${rc}" -eq 2 ]
      then
         continue
      fi
      if [ "${rc}" -ne 0 ]
      then
         bad=$(( bad + 1 ))
         continue
      fi

      from="${RVAL%% *}"
      to="${RVAL##* }"

      # An explicit fast-forward is a lower bound: frames at or before it
      # were intentionally skipped and are not dumped.
      if [ "${to}" -le "${fastforward}" ]
      then
         continue
      fi
      if [ "${from}" -le "${fastforward}" ]
      then
         from="$(( fastforward + 1 ))"
      fi

      if [ -z "${segments}" ]
      then
         segments="${from} ${to}"
      else
         segments="${segments}
${from} ${to}"
      fi
   done

   if [ "${bad}" -gt 0 ]
   then
      log_warning "--mulleui-dump-frames: ignored ${bad} invalid token(s) in \"${frames}\""
   fi

   if [ -z "${segments}" ]
   then
      log_warning "--mulleui-dump-frames ${frames} lies before the fast-forward, nothing to dump"
      return 1
   fi

   RVAL="${segments}"
}


sde::run::main()
{
   log_entry "sde::run::main" "$@"

   local OPTION_CONFIGURATION
   local OPTION_SDK
   local OPTION_EXISTS
   local OPTION_NAME
   local OPTION_SDE_RUN_ENV='YES'
   local MUDO_FLAGS="-E"
   local OPTION_BACKGROUND='DEFAULT'
   local OPTION_DEBUG_ENV='DEFAULT'
   local OPTION_TIMEOUT='DEFAULT'
   local OPTION_CRAFT='DEFAULT'
   local OPTION_STACKTRACE
   local OPTION_MULLEUI_DUMP_FRAME
   local OPTION_MULLEUI_DUMP_FRAMES
   local OPTION_MULLEUI_DUMP_FORWARD='YES'
   local OPTION_MULLEUI_EXIT_AFTER_DUMP='DEFAULT'
   local OPTION_MULLEUI_HAVE_DUMP_SELECTOR
   local MULLEUI_DUMP_SEGMENTS
   local OPTION_MULLEUI_FAST_FORWARD
   local OPTION_MULLEUI_FRAMES
   local OPTION_MULLEUI_UNPACED
   local OPTION_MULLEUI_START
   local OPTION_MULLEUI_DEBUG
   local argument

   if [ "${MULLEUI_VIBECODE}" = 'YES' ]
   then
      log_verbose "MULLEUI_VIBECODE enabled exit after single frame"

      OPTION_MULLEUI_FRAMES=1
   fi

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::run::usage
         ;;

         --if-exists)
            OPTION_EXISTS='YES'
         ;;

         --configuration)
            [ $# -eq 1 ] && sde::run::usage "Missing argument to \"$1\""
            shift
            OPTION_CONFIGURATION="$1"
         ;;

         --craft)
            OPTION_CRAFT='YES'
         ;;

         --no-craft)
            OPTION_CRAFT='NO'
         ;;

         --sdk)
            [ $# -eq 1 ] && sde::run::usage "Missing argument to \"$1\""
            shift
            OPTION_SDK="$1"
         ;;

         --select)
            OPTION_SELECT='YES'
         ;;

         --release)
            OPTION_CONFIGURATION="Release"
         ;;

         --debug)
            OPTION_CONFIGURATION="Debug"
         ;;

         --no-run-env)
            OPTION_SDE_RUN_ENV='NO'
         ;;

         -e|-E)
            MUDO_FLAGS="$1"
            shift
         ;;

         --restrict|--restrict-environment)
            MUDO_FLAGS=''
         ;;

         -b|--background)
            OPTION_BACKGROUND='YES'
            shift
         ;;

         --no-background|--foreground)
            OPTION_BACKGROUND='NO'
            shift
         ;;

         --mulleui-frames|--mulle-ui-frames)
            [ $# -eq 1 ] && sde::run::usage "Missing argument to \"$1\""
            shift
            OPTION_MULLEUI_FRAMES="$1"
         ;;

         --mulleui-fast-forward|--mulle-ui-fast-forward)
            [ $# -eq 1 ] && sde::run::usage "Missing argument to \"$1\""
            shift
            OPTION_MULLEUI_FAST_FORWARD="$1"
         ;;

         --mulleui-dump-frame|--mulle-ui-dump-frame)
            [ $# -eq 1 ] && sde::run::usage "Missing argument to \"$1\""
            shift
            OPTION_MULLEUI_DUMP_FRAME="$1"
         ;;
         --mulleui-dump-frames|--mulle-ui-dump-frames)
            [ $# -eq 1 ] && sde::run::usage "Missing argument to \"$1\""
            shift
            OPTION_MULLEUI_DUMP_FRAMES="$1"
         ;;
         --mulleui-dump-tick|--mulle-ui-dump-tick|--mulleui-dump-ticks|--mulle-ui-dump-ticks|--mulleui-advance-ticks|--mulle-ui-advance-ticks|--mulleui-dump-path|--mulle-ui-dump-path)
            sde::run::usage "Tick mode options are executable arguments; place them after --"
         ;;
         --forward|--mulleui-forward|--mulle-ui-forward)
            OPTION_MULLEUI_DUMP_FORWARD='YES'
         ;;
         --no-forward|--no-mulleui-forward|--no-mulle-ui-forward)
            OPTION_MULLEUI_DUMP_FORWARD='NO'
         ;;
         --mulleui-exit-after-dump|--mulle-ui-exit-after-dump)
            OPTION_MULLEUI_EXIT_AFTER_DUMP='YES'
         ;;
         --no-exit-after-dump|--no-mulleui-exit-after-dump|--no-mulle-ui-exit-after-dump)
            OPTION_MULLEUI_EXIT_AFTER_DUMP='NO'
         ;;

         --mulleui-unpaced|--mulle-ui-unpaced)
            OPTION_MULLEUI_UNPACED='YES'
         ;;

         --mulleui-trace|--mulle-ui-trace)
            [ $# -eq 1 ] && sde::run::usage "Missing argument to \"$1\""
            shift
            OPTION_MULLEUI_START="$1"
         ;;

         --mulleui-trace-off|--mulle-ui-trace-off|--no-mulleui-trace|--no-mulle-ui-trace)
            OPTION_MULLEUI_START='off'
         ;;

         --mulleui-debug|--mulle-ui-debug)
            OPTION_MULLEUI_DEBUG='YES'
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

         --objc-stacktrace)
            OPTION_STACKTRACE='mulle-gdb'
         ;;

         --stacktrace)
            OPTION_STACKTRACE='gdb'
         ;;

         -t|--timeout)
            [ $# -eq 1 ] && sde::run::usage "Missing argument to \"$1\""
            shift

            OPTION_TIMEOUT="$1"
         ;;

         --)
            shift
            break
         ;;

         -*)
            sde::run::usage "Unknown option \"$1\""
         ;;

         *)
            OPTION_NAME="$1"
            shift
            break
         ;;
      esac

      shift
   done

   if [ "${OPTION_CRAFT}" = 'DEFAULT' -a "${MULLE_FLAG_MAGNUM_FORCE}" != 'YES' ]
   then
      OPTION_CRAFT="${MULLE_SDE_CRAFT_BEFORE_RUN:-NO}"
   fi

   if [ "${OPTION_CRAFT}" = 'YES' ]
   then
      rexekutor mulle-sde ${MULLE_TECHNICAL_FLAGS} craft || exit 1
   fi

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

   if [ ! -z "${OPTION_MULLEUI_DUMP_FRAMES}" ]
   then
      if [ ! -z "${OPTION_MULLEUI_FRAMES}" ]
      then
         log_warning "Combining --mulleui-frames with --mulleui-dump-frames disables forward-between dumps; drop --mulleui-frames to use the dump selector as the bound"
      fi

      if [ "${OPTION_MULLEUI_DUMP_FORWARD}" = 'YES' -a -z "${OPTION_MULLEUI_FRAMES}" ]
      then
         if sde::run::r_parse_dump_segments "${OPTION_MULLEUI_DUMP_FRAMES}" "${OPTION_MULLEUI_FAST_FORWARD}"
         then
            MULLEUI_DUMP_SEGMENTS="${RVAL}"
            OPTION_MULLEUI_HAVE_DUMP_SELECTOR='YES'
            OPTION_MULLEUI_FAST_FORWARD=''
         fi
      else
         local parsed
         local dumpff
         local dumpselection
         local dumpmax

         if sde::run::r_parse_dump_frames "${OPTION_MULLEUI_DUMP_FRAMES}" "${OPTION_MULLEUI_FAST_FORWARD}" "${OPTION_MULLEUI_DUMP_FORWARD}"
         then
            parsed="${RVAL}"
            dumpff="${parsed%%|*}"
            parsed="${parsed#*|}"
            dumpselection="${parsed%%|*}"
            dumpmax="${parsed##*|}"

            OPTION_MULLEUI_FAST_FORWARD="${dumpff}"
            OPTION_MULLEUI_HAVE_DUMP_SELECTOR='YES'
            r_concat "${OPTION_ENVIRONMENT}" "UIPureWindowDumpFrameAtFrame=${dumpselection}"
            OPTION_ENVIRONMENT="${RVAL}"
            if [ -z "${OPTION_MULLEUI_FRAMES}" -a "${OPTION_MULLEUI_EXIT_AFTER_DUMP}" != 'NO' ]
            then
               r_concat "${OPTION_ENVIRONMENT}" "UIPureWindowMaxRenderedFrames=${dumpmax}"
               OPTION_ENVIRONMENT="${RVAL}"
            fi
         fi
      fi
   fi

   if [ ! -z "${OPTION_MULLEUI_FAST_FORWARD}" ]
   then
      r_concat "${OPTION_ENVIRONMENT}" "UIPureWindowFastForwardFrames=${OPTION_MULLEUI_FAST_FORWARD}"
      OPTION_ENVIRONMENT="${RVAL}"
   fi

   if [ \( ! -z "${OPTION_MULLEUI_FAST_FORWARD}" -a \
           "${OPTION_MULLEUI_FAST_FORWARD}" != '0' \) -o \
        \( ! -z "${OPTION_MULLEUI_DUMP_FRAMES}" -a \
           "${OPTION_MULLEUI_DUMP_FORWARD}" = 'YES' \) ]
   then
      for argument in "$@"
      do
         if [ "${argument}" = '--replay' ]
         then
            fail "Wall-time frame fast-forward cannot be combined with --replay. Use tick mode: mulle-sde run -- --mulleui-dump-tick <n> --replay"
         fi
      done
   fi

   if [ ! -z "${OPTION_MULLEUI_DUMP_FRAME}" ]
   then
      if sde::run::r_parse_dump_frame_token "${OPTION_MULLEUI_DUMP_FRAME}"
      then
         OPTION_MULLEUI_HAVE_DUMP_SELECTOR='YES'
         r_concat "${OPTION_ENVIRONMENT}" "UIPureWindowDumpFrameAtFrame=${OPTION_MULLEUI_DUMP_FRAME}"
         OPTION_ENVIRONMENT="${RVAL}"
      else
         log_warning "--mulleui-dump-frame \"${OPTION_MULLEUI_DUMP_FRAME}\" is not a frame number or range"
      fi
   fi

   if [ "${OPTION_MULLEUI_EXIT_AFTER_DUMP}" = 'DEFAULT' ]
   then
      # Dumping a selected frame is pointless if the run then hangs until some
      # external timeout. Exit after the last selected dump frame implicitly for
      # every dump selector. --no-exit-after-dump turns it off, --timeout only
      # limits a run that does not exit on its own.
      if [ "${MULLE_FLAG_MAGNUM_FORCE}" != 'YES' -a \
           "${OPTION_MULLEUI_HAVE_DUMP_SELECTOR}" = 'YES' ]
      then
         OPTION_MULLEUI_EXIT_AFTER_DUMP='YES'
         log_verbose "Dump run: exit after the last selected frame"
      fi
   fi

   if [ "${OPTION_MULLEUI_EXIT_AFTER_DUMP}" = 'YES' -a -z "${MULLEUI_DUMP_SEGMENTS}" ]
   then
      r_concat "${OPTION_ENVIRONMENT}" "UIPureWindowExitAfterDump=YES"
      OPTION_ENVIRONMENT="${RVAL}"
   fi

   if [ "${OPTION_MULLEUI_UNPACED}" = 'YES' ]
   then
      r_concat "${OPTION_ENVIRONMENT}" "UIPureWindowFrameRate=unsynced"
      OPTION_ENVIRONMENT="${RVAL}"
   fi

   if [ ! -z "${OPTION_MULLEUI_START}" ]
   then
      r_concat "${OPTION_ENVIRONMENT}" "UIPureWindowStartTraceAtFrame=${OPTION_MULLEUI_START}"
      OPTION_ENVIRONMENT="${RVAL}"
   fi

   if [ "${OPTION_MULLEUI_DEBUG}" = 'YES' ]
   then
      local debugflags

      if [ "${MULLE_VIBECODING}" = 'YES' -a "${MULLE_FLAG_MAGNUM_FORCE}" != 'YES' ]
      then
         log_info "Vibecoding: setting UIDebuggingFlags=0xf (Debug+Event+Layout+Render)"
         log_info "Use mulle-sde -DUIDebuggingFlags=0x<hex> run for specific flags"
         debugflags="0xf"
      else
         debugflags="$("${MULLE_OPTION:-mulle-option}" \
            --final-title "" \
            --title "Select UIWindow debugging flags:" \
            "Debug=0x1" \
            "Event=0x2" \
            "Layout=0x4" \
            "Render=0x8" \
            "Thread=0x10" \
            "WindowEvent=0x20" \
            "DisplayBits=0x40" \
            "RefreshBits=0x80" \
            "Backend=0x100" \
            "Swap=0x400" \
            "Resource=0x800" \
            "Verbose=0x1000" \
            "EventVerbose=0x2000" \
            "DisplayBitsVerbose=0x4000" \
            "RenderVerbose=0x8000" \
            "ThreadVerbose=0x10000" \
            "MouseMotionEvent=0x1000000" \
            "MouseTrackingEvent=0x2000000" \
            "TraceDrawCalls=0x4000000" \
            "DumpFrameToFile=0x8000000" \
            "RenderDisplayBits=0x10000000" \
            "FramebufferIdRect=0x20000000" \
            "RenderFrameInfo=0x40000000" \
            "AbortOnEventOverflow=0x80000000")" || return 1
      fi

      if [ ! -z "${debugflags}" -a "${debugflags}" != "0x0" ]
      then
         r_concat "${OPTION_ENVIRONMENT}" "UIDebuggingFlags=${debugflags}"
         OPTION_ENVIRONMENT="${RVAL}"

         log_info "Will execute with ${C_RESET_BOLD}-DUIDebuggingFlags=${debugflags}"
      fi
   fi


   local debugger 

   case "${OPTION_STACKTRACE}" in
      'gdb'|'mulle-gdb')
         if [ "${OPTION_BACKGROUND}" = 'YES' ]
         then
            fail "You can't mix --timout with --background"
         fi

         debugger="${OPTION_STACKTRACE} --batch \
-ex run \
-ex bt \
-ex 'set confirm off' \
-ex quit \
--args "
      ;;
   esac

   local EXECUTABLE

   # shellcheck source=src/mulle-sde-product.sh
   include "sde::product"

   local EXECUTABLE_NAME

   if [ -x "${OPTION_NAME}" ]
   then
      EXECUTABLE="${OPTION_NAME}"
   else
      if ! sde::product::r_executable "${OPTION_NAME}"
      then
         if [ -z "${OPTION_NAME}" ]
         then
            # In vibecoding, r_user_choses_executable already emitted a
            # detailed message listing the available executables, so don't
            # print the misleading "no executable product" on top of it.
            if [ "${MULLE_VIBECODING}" != 'YES' -o "${MULLE_FLAG_MAGNUM_FORCE}" = 'YES' ]
            then
               log_error "Could not find an executable product"
            fi
            return 1
         fi

         log_error "Could not find a product named \"${OPTION_NAME}\""
         sde::run::vibecodehelp "${OPTION_NAME}"
         return 1
      fi
      EXECUTABLE="${RVAL}"
   fi
   r_basename "${EXECUTABLE}"
   EXECUTABLE_NAME="${RVAL}"

   local commandline
   local post_commandline
   local pre_commandline

   if [ "${OPTION_RUN_ENV}" = 'YES' ]
   then
      commandline="`mulle-sde env get MULLE_SDE_RUN`"
      pre_commandline="`mulle-sde env get MULLE_SDE_PRE_RUN`"
      post_commandline="`mulle-sde env get MULLE_SDE_POST_RUN`"
   fi


   if [ ! -z "${post_commandline}" -a "${OPTION_BACKGROUND}" = 'DEFAULT' ]
   then
      OPTION_BACKGROUND='YES'
   fi

   local -a run_environments
   local environment
   local dump_segment_from
   local dump_segment_to
   local dump_segment_count
   local dump_segment_index
   local dump_segment_ff
   local dump_segment_length
   local dump_segment_selection
   local dump_segment_environment

   run_environments=( "${OPTION_ENVIRONMENT}" )

   if [ ! -z "${MULLEUI_DUMP_SEGMENTS}" ]
   then
      run_environments=()
      dump_segment_count="`printf '%s\n' "${MULLEUI_DUMP_SEGMENTS}" | wc -l`"
      dump_segment_count="${dump_segment_count//[!0-9]/}"
      dump_segment_index=0

      while IFS=' ' read -r dump_segment_from dump_segment_to
      do
         if [ -z "${dump_segment_from}" ]
         then
            continue
         fi

         dump_segment_ff="$(( dump_segment_from - 1 ))"
         dump_segment_length="$(( dump_segment_to - dump_segment_from + 1 ))"
         if [ "${dump_segment_length}" -eq 1 ]
         then
            dump_segment_selection=1
         else
            dump_segment_selection="1-${dump_segment_length}"
         fi

         r_concat "${OPTION_ENVIRONMENT}" "UIPureWindowFastForwardFrames=${dump_segment_ff}"
         dump_segment_environment="${RVAL}"
         r_concat "${dump_segment_environment}" "UIPureWindowDumpFrameAtFrame=${dump_segment_selection}"
         dump_segment_environment="${RVAL}"

         # Earlier segments must stop so the next one can run. The last one
         # only stops when the user did not ask to keep running.
         if [ "${dump_segment_index}" -lt "$(( dump_segment_count - 1 ))" -o \
              "${OPTION_MULLEUI_EXIT_AFTER_DUMP}" = 'YES' ]
         then
            r_concat "${dump_segment_environment}" "UIPureWindowMaxRenderedFrames=${dump_segment_length}"
            dump_segment_environment="${RVAL}"
            r_concat "${dump_segment_environment}" "UIPureWindowExitAfterDump=YES"
            dump_segment_environment="${RVAL}"
         fi

         run_environments+=( "${dump_segment_environment}" )
         dump_segment_index="$(( dump_segment_index + 1 ))"
      done <<EOF
${MULLEUI_DUMP_SEGMENTS}
EOF

      if [ "${OPTION_BACKGROUND}" = 'YES' -a "${#run_environments[@]}" -gt 1 ]
      then
         fail "You can't mix --background with multiple dump segments"
      fi
   fi

   log_setting "MULLE_SDE_RUN      : ${commandline}"
   log_setting "MULLE_SDE_PRE_RUN  : ${pre_commandline}"
   log_setting "MULLE_SDE_POST_RUN : ${post_commandline}"
   log_setting "MULLE_VIRTUAL_ROOT : ${MULLE_VIRTUAL_ROOT}"

   if [ "${OPTION_TIMEOUT}" = 'DEFAULT' ]
   then
      # Frame-bounded runs (fixed frame count, or a dump that exits after the
      # last selected frame) stop on their own. A wall-clock timeout would only
      # cut them off early or make them wait needlessly, so default to none.
      if [ ! -z "${OPTION_MULLEUI_FRAMES}" -o \
           \( "${OPTION_MULLEUI_HAVE_DUMP_SELECTOR}" = 'YES' -a \
              "${OPTION_MULLEUI_EXIT_AFTER_DUMP}" = 'YES' \) ]
      then
         OPTION_TIMEOUT=0
         if [ ! -z "${MULLE_SDE_RUN_TIMEOUT}" ]
         then
            log_verbose "Frame-bounded run: ignoring default timeout ${MULLE_SDE_RUN_TIMEOUT}s; use --timeout to set one"
         fi
      else
         OPTION_TIMEOUT="${MULLE_SDE_RUN_TIMEOUT}"
         if [ ! -z "${OPTION_TIMEOUT}" ]
         then
            log_vibe "Timeout set to ${OPTION_TIMEOUT} seconds from MULLE_SDE_RUN_TIMEOUT"
         fi
      fi
   fi

   log_setting "OPTION_TIMEOUT     : ${OPTION_TIMEOUT}"

   if [ \( ! -z "${OPTION_MULLEUI_FRAMES}" -o \
          ! -z "${OPTION_MULLEUI_DUMP_FRAMES}" -o \
          "${OPTION_MULLEUI_EXIT_AFTER_DUMP}" = 'YES' \) -a \
        "${OPTION_TIMEOUT:-0}" -gt 0 ]
   then
      log_warning "Frame-bounded run has a ${OPTION_TIMEOUT}s timeout; slow rendering may be cut off. Use --timeout <s> or -t 0."
   fi

   local timeout

   if [ "${OPTION_TIMEOUT:-0}" -gt 0 ]
   then
      local timeout_exe

      if [ "${OPTION_BACKGROUND}" = 'YES' ]
      then
         fail "You can't mix --timeout with --background"
      fi

      if ! timeout_exe="`command -v 'mulle-timeout'`"
      then
         log_warning "mulle-timeout command not available"
      else
         if [ "${MULLE_FLAG_LOG_VERBOSE:-}" = 'YES' ]
         then
            timeout="mulle-timeout -v ${OPTION_TIMEOUT}"
         else
            timeout="mulle-timeout ${OPTION_TIMEOUT}"
         fi
      fi
   fi

   if [ ! -z "${pre_commandline}" ]
   then
      r_expanded_string "${pre_commandline}"
      pre_commandline="${RVAL}"

      # we don't push "$@" unto the post run though, if this is a problem
      # pass it as an environment variable (and a wrapper shell script)
      log_verbose "Use MULLE_SDE_PRE_RUN '${pre_commandline}' as command line"
      eval_exekutor mudo ${MUDO_FLAGS} -f "${pre_commandline}"
   fi

   # Detect platform and get emulator if needed
   local platform
   local emulator

   sde::product::r_platform_from_executable_path "${EXECUTABLE}"
   platform="${RVAL}"
   
   log_setting "EXECUTABLE_PLATFORM: ${platform}"
   
   if sde::run::r_emulator_for_platform "${platform}"
   then
      emulator="${RVAL}"
   else
      fail "Cannot run ${platform} executable: emulator not configured or not found in PATH"
   fi

   if [ "${platform}" = 'windows' ]
   then
      sde::run::preflight_windows_wine_loader "${EXECUTABLE}" "${EXECUTABLE_NAME}" "${emulator}"
   fi

   local rc
   local run_commandline

   rc=0

   for environment in "${run_environments[@]}"
   do
      if [ ! -z "${commandline}" ]
      then
         run_commandline="${commandline}"
         r_expanded_string "${run_commandline}"
         run_commandline="${RVAL}"

         log_verbose "Use MULLE_SDE_RUN '${run_commandline}' as command line"
         if [ "${OPTION_BACKGROUND}" = 'YES' ]
         then
            eval_exekutor mudo ${MUDO_FLAGS} -f ${environment} "${run_commandline}" "$@" &
         else
            eval_exekutor ${timeout} mudo ${MUDO_FLAGS} -f ${environment} ${debugger} "${run_commandline}" "$@"
            rc=$?
         fi
      else
         if [ "${OPTION_BACKGROUND}" = 'YES' ]
         then
            exekutor mudo ${MUDO_FLAGS} -f ${environment} ${emulator} "${EXECUTABLE}" "$@" &
         else
            exekutor ${timeout} mudo ${MUDO_FLAGS} -f ${environment} ${debugger} ${emulator} "${EXECUTABLE}" "$@"
            rc=$?
         fi
      fi

      if [ $rc -ne 0 ]
      then
         break
      fi
   done

   if [ $rc -eq 124 -a ! -z "${timeout}" ]
   then
      _log_error "${C_RESET_BOLD}${EXECUTABLE_NAME}${C_ERROR} has reached the ${OPTION_TIMEOUT} second timeout"
      if [ ! -z "${OPTION_MULLEUI_FRAMES}" ]
      then
         _log_error "${C_VERBOSE}The requested ${OPTION_MULLEUI_FRAMES} frames may not have rendered.
Increase the timeout (for example --timeout 60) or run with -t 0."
      elif [ ! -z "${OPTION_MULLEUI_HAVE_DUMP_SELECTOR}" ]
      then
         _log_error "${C_VERBOSE}The requested dump frames may not have been written.
Increase the timeout (for example --timeout 60) or run with -t 0."
      fi
      _log_error "${C_VERBOSE}To run indefinitely:
${C_RESET_BOLD}mulle-sde run -t 0 ${EXECUTABLE_NAME}"
   fi

   if [ ! -z "${post_commandline}" ]
   then
      r_expanded_string "${post_commandline}"
      post_commandline="${RVAL}"

      # we don't push "$@" unto the post run though, if this is a problem
      # pass it as an environment variable (and a wrapper shell script)
      log_verbose "Use MULLE_SDE_POST_RUN '${post_commandline}' as command line"
      eval_exekutor mudo ${MUDO_FLAGS} -f "${post_commandline}"
   fi

   return $rc
}
