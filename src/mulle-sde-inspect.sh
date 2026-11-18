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
MULLE_SDE_INSPECT_SH='included'


sde::inspect::r_mulle_inspect()
{
   local executable

   executable="${MULLE_INSPECT:-}"
   if [ -z "${executable}" ]
   then
      executable="$(command -v mulle-inspect 2>/dev/null)" || true
   fi

   if [ -z "${executable}" ]
   then
      local directory
      local sde_executable

      sde_executable="${MULLE_SDE:-${MULLE_EXECUTABLE}}"
      if [ -n "${sde_executable}" ]
      then
         r_physicalpath "${sde_executable}" && executable="${RVAL}"
         if [ -n "${executable}" ]
         then
            r_dirname "${executable}"
            directory="${RVAL}"
            executable="${directory}/../mulle-inspect/mulle-inspect"
         fi
         [ -x "${executable}" ] || executable=""
      fi
   fi

   [ -z "${executable}" ] && return 1

   RVAL="${executable}"
}


sde::inspect::run()
{
   log_entry "sde::inspect::run" "$@"

   local executable

   if ! sde::inspect::r_mulle_inspect
   then
      fail "mulle-inspect is not installed or MULLE_INSPECT is not set"
   fi
   executable="${RVAL}"

   local dependency_dir
   local kitchen_dir
   local platforms
   local stash_dir

   dependency_dir="$(rexekutor "${MULLE_CRAFT:-mulle-craft}" \
                                 ${MULLE_TECHNICAL_FLAGS} \
                              dependency-dir 2>/dev/null)" || true

   kitchen_dir="$(rexekutor "${MULLE_CRAFT:-mulle-craft}" \
                              ${MULLE_TECHNICAL_FLAGS} \
                           kitchen-dir 2>/dev/null)" || true

   platforms="${MULLE_SOURCETREE_PLATFORMS:-}"
   stash_dir="${MULLE_SOURCETREE_STASH_DIR:-}"

   (
      export MULLE_USAGE_NAME="${MULLE_USAGE_NAME:-mulle-sde}"

      if [ -z "${MULLE_INSPECT_DEPENDENCY_DIR}" -a -n "${dependency_dir}" ]
      then
         export MULLE_INSPECT_DEPENDENCY_DIR="${dependency_dir}"
      fi

      if [ -z "${MULLE_INSPECT_KITCHEN_DIR}" -a -n "${kitchen_dir}" ]
      then
         export MULLE_INSPECT_KITCHEN_DIR="${kitchen_dir}"
      fi

      if [ -z "${MULLE_INSPECT_PLATFORMS}" -a -n "${platforms}" ]
      then
         export MULLE_INSPECT_PLATFORMS="${platforms}"
      fi

      if [ -z "${MULLE_INSPECT_STASH_DIR}" -a -n "${stash_dir}" ]
      then
         export MULLE_INSPECT_STASH_DIR="${stash_dir}"
      fi

      if [ -z "${MULLE_INSPECT_VAR_DIR}" -a -n "${MULLE_SDE_VAR_DIR}" ]
      then
         export MULLE_INSPECT_VAR_DIR="${MULLE_SDE_VAR_DIR}"
      fi

      if [ -z "${MULLE_INSPECT_ROAM}" -a -n "${MULLE_SDE_ROAM}" ]
      then
         export MULLE_INSPECT_ROAM="${MULLE_SDE_ROAM}"
      fi

      if [ -z "${MULLE_INSPECT_AI_LOCAL}" -a -n "${MULLE_SDE_AI_LOCAL}" ]
      then
         export MULLE_INSPECT_AI_LOCAL="${MULLE_SDE_AI_LOCAL}"
      fi

      exekutor "${executable}" "$@"
   )
}


sde::inspect::run_usage()
{
   log_entry "sde::inspect::run_usage" "$@"

   local executable

   if ! sde::inspect::r_mulle_inspect
   then
      fail "mulle-inspect is not installed or MULLE_INSPECT is not set"
   fi
   executable="${RVAL}"

   (
      export MULLE_USAGE_NAME="${MULLE_USAGE_NAME:-mulle-sde}"
      exekutor "${executable}" "$@"
   )
}
