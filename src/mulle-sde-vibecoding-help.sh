# shellcheck shell=bash
#
# Vibecoding-aware help suggestions on command failure
#
MULLE_SDE_VIBECODING_HELP_SH='included'


# Map command names to howto topics (fuzzy match)
sde::vibecoding_help::r_map_command_to_howto()
{
   local cmd="$1"
   
   RVAL=""
   
   # Direct mappings
   case "${cmd}" in
      dependency|dep)
         RVAL="dependency"
      ;;
      library|lib|libraries)
         RVAL="library"
      ;;
      craft|recraft|check|recheck)
         RVAL="craft"
      ;;
      test|retest)
         RVAL="testing"
      ;;
      reflect)
         RVAL="reflect"
      ;;
      add)
         RVAL="add"
      ;;
      clean)
         RVAL="clean"
      ;;
      *)
         # Use command name as-is for fuzzy matching
         RVAL="${cmd}"
      ;;
   esac
}


# Find matching howto file
sde::vibecoding_help::r_find_howto()
{
   local keyword="$1"
   
   RVAL=""
   
   include "sde::howto"
   
   sde::howto::r_collect_howtos "" 'NO' 'NO' 'NO'
   local howtos="${RVAL}"
   
   [ -z "${howtos}" ] && return 1
   
   local h
   
   # Try exact match first
   .foreachpath h in ${howtos}
   .do
      r_basename "${h}"
      r_extensionless_basename "${RVAL}"
      if [ "${RVAL}" = "${keyword}" ]
      then
         RVAL="${h}"
         return 0
      fi
   .done
   
   # Try fuzzy match
   .foreachpath h in ${howtos}
   .do
      r_basename "${h}"
      r_extensionless_basename "${RVAL}"
      if grep -q -i "${keyword}" <<< "${RVAL}"
      then
         RVAL="${h}"
         return 0
      fi
   .done
   
   return 1
}


# Show help for command - howto if available, otherwise usage
sde::vibecoding_help::show_help()
{
   local cmd="$1"
   local error_pattern="${2:-}"
   
   sde::vibecoding_help::r_map_command_to_howto "${cmd}"
   local howto_keyword="${RVAL}"
   
   if sde::vibecoding_help::r_find_howto "${howto_keyword}"
   then
      log_info "📖 See: ${C_RESET_BOLD}mulle-sde howto show ${howto_keyword}"
# AI just ignore this
#   else
#      # No howto found, show command usage
#      log_info "💡 Try: ${C_RESET_BOLD}mulle-sde ${cmd} help"
   fi
}


# Show the project's mantra on failure. The content comes from extensions
# (installed as ".mulle/share/env/mantra") and can be overridden per project
# with ".mulle/etc/env/mantra".
#
# A line may start with "[command ...]" to restrict it to failures of those
# commands. Untagged lines are shown when they mention the failing command,
# which keeps older mantra files useful. With no command, all lines are shown.
sde::vibecoding_help::show_mantra()
{
   log_entry "sde::vibecoding_help::show_mantra" "$@"

   [ "${MULLE_VIBECODING}" != 'YES' ] && return 0
   [ "${MULLE_NO_MANTRA:-}" = 'YES' ] && return 0

   local cmd="${1:-}"
   local line
   local mantrafilename
   local matched
   local root
   local selected
   local tag
   local tags
   local text

   mantrafilename=""
   root="${MULLE_VIRTUAL_ROOT:-.}"

   if [ -f "${root}/.mulle/etc/env/mantra" ]
   then
      mantrafilename="${root}/.mulle/etc/env/mantra"
   else
      if [ -f "${root}/.mulle/share/env/mantra" ]
      then
         mantrafilename="${root}/.mulle/share/env/mantra"
      fi
   fi

   [ -z "${mantrafilename}" ] && return 0

   text="`cat "${mantrafilename}"`"
   [ -z "${text}" ] && return 0

   selected=""
   while IFS= read -r line || [ -n "${line}" ]
   do
      [ -z "${line}" ] && continue

      case "${line}" in
         \[*\]*)
            tags="${line#\[}"
            tags="${tags%%\]*}"
            line="${line#*]}"
            line="${line# }"

            if [ -n "${cmd}" ]
            then
               matched='NO'
               for tag in ${tags}
               do
                  case "${tag}" in
                     "${cmd}"|'all'|'*')
                        matched='YES'
                        break
                     ;;
                  esac
               done
               [ "${matched}" = 'YES' ] || continue
            fi
         ;;

         *)
            if [ -n "${cmd}" ]
            then
               case "${line}" in
                  *"${cmd}"*)
                  ;;
                  *)
                     continue
                  ;;
               esac
            fi
         ;;
      esac

      if [ -z "${selected}" ]
      then
         selected="${line}"
      else
         selected="${selected}
${line}"
      fi
   done <<< "${text}"

   [ -z "${selected}" ] && return 0

   log_info "${selected}"

   return 0
}


# Main entry point: suggest help on command failure
# Called automatically after any command fails in vibecoding mode
sde::vibecoding_help::on_failure()
{
   log_entry "sde::vibecoding_help::on_failure" "$@"
   
   [ "${MULLE_VIBECODING}" != 'YES' ] && return 0
   
   local cmd="$1"
   local rc="${2:-1}"
   
   # Skip for help/usage commands
   case "${cmd}" in
      help|usage|commands|version)
         return 0
      ;;
   esac
   
#   echo "" >&2
#   log_info "Command '${cmd}' failed (exit ${rc})"
   sde::vibecoding_help::show_help "${cmd}"
   
   # Always return 0 - we're just showing help, not changing the error
   return 0
}
