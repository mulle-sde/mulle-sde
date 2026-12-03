#! /usr/bin/env bash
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
MULLE_SDE_API_SH="included"


sde::api::usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   include "sde::inspect"
   sde::inspect::run_usage api --help
   exit 1
}


sde::api::ensure_dependencies_crafted()
{
   include "sde::vibecoding"

   sde::vibecoding::ensure_dependencies_crafted "API information"
}


sde::api::main()
{
   log_entry "sde::api::main" "$@"

   local list_options=""

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help)
            sde::api::usage
         ;;

         --all|--full|--flat)
            r_concat "${list_options}" "$1"
            list_options="${RVAL}"
         ;;

         -*)
            sde::api::usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   local cmd="${1:-list}"
   if [ $# -ne 0 ]
   then
      shift
   fi

   if [ ! -z "${list_options}" -a "${cmd}" != 'list' ]
   then
      sde::api::usage "List option \"${list_options}\" requires \"api list\""
   fi

   case "${cmd}" in
      'help')
         sde::api::usage
      ;;
   esac

   include "sde::inspect"

   #
   # Vibecoding promises that the first api command prepares its own
   # dependency context. Do it before inspect can complain about a
   # missing context.
   #
   if [ "${MULLE_VIBECODING}" = 'YES' ]
   then
      case "${1:-}" in
         -h*|--help|help)
         ;;
         *)
            sde::api::ensure_dependencies_crafted
         ;;
      esac
   fi

   #
   # `apropos` is kept as a compatibility alias. It no longer does its own
   # keyword scan, but redirects to `mulle-sde search`, which is backed by
   # the search index and finds more than a keyword scan did.
   #
   if [ "${cmd}" = 'apropos' ]
   then
      include "sde::search"
      include "sde::howto"

      log_info "\`apropos\` is deprecated, using \`mulle-sde search --api\` instead"

      sde::search::query_main --api "$@"
      return $?
   fi

   local rc

   sde::inspect::run api "${cmd}" ${list_options} "$@"
   rc=$?

   if [ ${rc} -eq 0 ]
   then
      return 0
   fi

   if [ ${rc} -eq 69 ] && [ "${MULLE_VIBECODING}" != 'YES' ]
   then
      sde::api::ensure_dependencies_crafted
      sde::inspect::run api "${cmd}" ${list_options} "$@"
      return $?
   fi

   return ${rc}
}
