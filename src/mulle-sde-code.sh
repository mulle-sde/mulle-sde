# shellcheck shell=bash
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
MULLE_SDE_CODE_SH='included'


sde::code::usage()
{
   [ "$#" -ne 0 ] && log_error "$1"

   include "sde::inspect"
   sde::inspect::run_usage code --help
   exit 1
}


sde::code::ensure_dependencies_crafted()
{
   include "sde::vibecoding"

   sde::vibecoding::ensure_dependencies_crafted "code search"
}


sde::code::symbol()
{
   include "sde::inspect"

   case "${1:-}" in
      -h*|--help|help)
         sde::inspect::run code symbol --help
         return $?
      ;;
   esac

   local rc

   sde::inspect::run code symbol "$@"
   rc=$?

   if [ ${rc} -eq 0 ]
   then
      return 0
   fi

   if [ ${rc} -eq 69 ]
   then
      sde::code::ensure_dependencies_crafted
      sde::inspect::run code symbol "$@"
      return $?
   fi

   return ${rc}
}


sde::code::main()
{
   log_entry "sde::code::main" "$@"

   while [ $# -ne 0 ]
   do
      case "$1" in
         -h*|--help|help) sde::code::usage ;;
         -*) sde::code::usage "Unknown option \"$1\"" ;;
         *)  break ;;
      esac
      shift
   done

   local cmd="${1:-help}"

   [ $# -ne 0 ] && shift

   include "sde::inspect"

   case "${cmd}" in
      help)
         sde::code::usage
      ;;

      doctor)
         sde::inspect::run code doctor "$@"
      ;;

      lsp)
         case "${1:-}" in
            -h*|--help|help)
               sde::inspect::run code lsp --help
               return $?
            ;;
         esac
         sde::code::ensure_dependencies_crafted
         sde::inspect::run code "${cmd}" "$@"
      ;;

      grep|search|find|class|symbol|callers|callees|refs|map|cs|roam|init|reset|understand|preflight|ws)
         local rc

         sde::inspect::run code "${cmd}" "$@"
         rc=$?

         if [ ${rc} -eq 0 ]
         then
            return 0
         fi

         if [ ${rc} -eq 69 ]
         then
            sde::code::ensure_dependencies_crafted
            sde::inspect::run code "${cmd}" "$@"
            return $?
         fi

         return ${rc}
      ;;

      *)
         sde::inspect::run code "${cmd}" "$@"
      ;;
   esac
}
