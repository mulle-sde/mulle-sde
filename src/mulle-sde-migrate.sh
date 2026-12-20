# shellcheck shell=bash
#
#   Copyright (c) 2020 Nat! - Mulle kybernetiK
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
MULLE_SDE_MIGRATE_SH='included'


# gets executed in a subshell
sde::migrate::from_v0_41_to_v42()
{
   log_entry "sde::migrate::from_v0_41_to_v42" "$@"

   exekutor "${MULLE_SDE:-mulle-sde}" \
               ${MULLE_TECHNICAL_FLAGS} \
               -N \
            reflect || exit 1

   local i

   if [ ! -z "${PROJECT_SOURCE_DIR}" ]
   then
      log_info "Removing duplicates of headers now residing in \"${PROJECT_SOURCE_DIR}/${MULLE_SDE_REFLECT_DIR:-reflect}\""
      # remove old headers
      shell_enable_extglob
      for i in "${PROJECT_SOURCE_DIR}"/${MULLE_SDE_REFLECT_DIR:-reflect}/*
      do
         r_basename "$i"
         remove_file_if_present "${PROJECT_SOURCE_DIR}/${RVAL}"
      done
      remove_file_if_present "${PROJECT_SOURCE_DIR}/objc-deps.inc"
   fi

   # remove old cmake stuff
   if [ -d cmake ]
   then
      log_info "Removing duplicates of cmake files now residing in \"cmake/reflect\""
      shell_enable_nullglob
      for i in cmake/reflect/*
      do
         r_basename "$i"
         remove_file_if_present "cmake/${RVAL}"
      done

      #
      # Move old fashioned cmake files away now
      #
      log_info "Renaming cmake/ files Headers.cmake Sources.cmake DependenciesAndLibraries.cmake to .cmake.orig"

      [ -f "cmake/Headers.cmake" ] && exekutor mv cmake/Headers.cmake cmake/Headers.cmake.orig
      [ -f "cmake/Sources.cmake" ] && exekutor mv cmake/Sources.cmake cmake/Sources.cmake.orig
      [ -f "cmake/DependenciesAndLibraries.cmake" ] && exekutor mv cmake/DependenciesAndLibraries.cmake cmake/DependenciesAndLibraries.cmake.orig
   fi

   #
   # patch CMakeLists.txt
   #
   if [ -f "CMakeLists.txt" ]
   then
      log_info "Adding cmake/reflect to CMAKE_MODULE_PATH in CMakeLists.txt"
      exekutor cp CMakeLists.txt CMakeLists.txt.orig
      inplace_sed -e "/list( INSERT CMAKE_MODULE_PATH 0 \"\${CMAKE_CURRENT_SOURCE_DIR}\/cmake\/share\")/a\\
list( INSERT CMAKE_MODULE_PATH 0 \"\${CMAKE_CURRENT_SOURCE_DIR}/cmake/reflect\")" CMakeLists.txt
   fi
}


sde::migrate::from_v0_46_to_v47()
{
   log_entry "sde::migrate::from_v0_46_to_v47" "$@"

   (
      shell_enable_nullglob

      local i
      local name

      for i in .mulle/etc/match/*.d/*-source--*headers .mulle/share/match/*.d/*-source--*headers
      do
         name="${i//-source--/-header--}"
         exekutor mv "$i" "${name}"
      done

      for i in .mulle/*/sourcetree
      do
         exekutor mulle-sourcetree --config-dir "$i" -N rename-marks cmakeall-load cmake-all-load
         exekutor mulle-sourcetree --config-dir "$i" -N rename-marks cmakeintermediate-link cmake-intermediate-link
         exekutor mulle-sourcetree --config-dir "$i" -N rename-marks cmakesearchpath cmake-searchpath
         exekutor mulle-sourcetree --config-dir "$i" -N rename-marks cmakedependency cmake-dependency
         exekutor mulle-sourcetree --config-dir "$i" -N rename-marks cmakeadd cmake-add
         exekutor mulle-sourcetree --config-dir "$i" -N rename-marks cmakeinherit cmake-inherit
         exekutor mulle-sourcetree --config-dir "$i" -N rename-marks cmakeloader cmake-loader
         exekutor mulle-sourcetree --config-dir "$i" -N rename-marks suppress-system-path cmake-suppress-system-path
         exekutor mulle-sourcetree --config-dir "$i" -N rename-marks cmakeplatform-darwin cmake-platform-darwin
      done
   )
}


sde::migrate::from_v0_47_to_v1_14()
{
   log_entry "sde::migrate::from_v0_47_to_v1_14" "$@"

   local filename
   local files

   files="`find . -name "auxscope" \( -type d -name ${MULLE_SOURCETREE_STASH_DIRNAME:-stash} -prune \) -type f -print`"
   .foreachline filename in ${files}
   .do
      case "${filename}" in
         */.mulle/etc/env/auxscope)
            inplace_sed "${filename}" -e 's/^project;10$/project;20/'
         ;;
      esac
   .done
}


sde::migrate::from_v1_14_to_v2_2()
{
   log_entry "sde::migrate::from_v1_14_to_v2_2" "$@"

   local filename
   local files

   files="`find CMakeLists.txt cmake -type f -print 2> /dev/null`"
   .foreachline filename in ${files}
   .do
      case "${filename}" in
         CMakeLists.txt|cmake/*.cmake)
            inplace_sed "${filename}" -e 's/\${CMAKE_INCLUDES}/\${INSTALL_CMAKE_INCLUDES}/' \
                                      -e 's/DESTINATION\ *"include\/\([^/]*\)\/private/DESTINATION\ "include\/\1/'

         ;;
      esac
   .done
}


sde::migrate::from_v2_2_to_v3_3()
{
   log_entry "sde::migrate::from_v2_2_to_v3_3" "$@"

   local files
   local old_craft_dir
   local craft_dir

   local sourcetree_name
   local sourcetree
   local name

   if [ ! -d "craftinfo" ]
   then
      return
   fi

   files="`dir_list_files craftinfo '*' 'd'`"
   .foreachline old_craft_dir in ${files}
   .do
      case "${old_craft_dir}" in
         *-craftinfo)
            .continue
         ;;
      esac

      craft_dir="${old_craft_dir}-craftinfo"
      if [ -d "${craft_dir}" ]
      then
         .continue
      fi

      r_basename "${old_craft_dir}"
      name="${RVAL}"

      exekutor mv "${old_craft_dir}" "${craft_dir}"


      shell_enable_nullglob
      for sourcetree in .mulle/etc/sourcetree/*
      do
         if [ -d "${sourcetree}" ]
         then
            continue
         fi

         r_basename "${sourcetree}"
         sourcetree_name="${RVAL}"

         rexekutor mulle-sourcetree ${MULLE_TECHNICAL_FLAGS} \
                                    --config-name "${sourcetree_name}" \
                                    rename \
                                       "craftinfo/${name}" \
                                       "craftinfo/${name}-craftinfo"
      done
      shell_disable_nullglob

   .done
}


sde::migrate::from_v3_3_to_v3_7()
{
   log_entry "sde::migrate::from_v3_3_to_v3_7" "$@"

   local files
   local old_craft_dir
   local craft_dir

   local sourcetree_name
   local sourcetree
   local name

   if [ -z "${PROJECT_ASSET_DIR}" -a "${PROJECT_TYPE}" != 'none' ]
   then
      PROJECT_ASSET_DIR='asset'
      #
      # For projects that are not "none", we use save PROJECT_ASSET_DIR
      #
      sde::init::set_environment_var PROJECT_ASSET_DIR "${PROJECT_ASSET_DIR}" "project"
      export PROJECT_ASSET_DIR

      if [ ! -d "${PROJECT_ASSET_DIR}" -a -d assets ]
      then
         exekutor mv assets "${PROJECT_ASSET_DIR}"
         log_warning "Renamed your ${C_RESET_BOLD}assets${C_WARNING} folder to ${C_RESET_BOLD}${PROJECT_ASSET_DIR}"
      fi
   fi
}


sde::migrate::from_v3_7_to_v3_8()
{
   log_entry "sde::migrate::from_v3_7_to_v3_8" "$@"

   local old_file
   local new_file

   local srcdir

   srcdir="${PROJECT_SOURCE_DIR:-src}"

   if [ -d "${srcdir}" ]
   then
      shell_enable_nullglob
      for old_file in `find "${srcdir}" -name 'objc-loader.*'`
      do
         new_file="${old_file/objc-loader/objc-deps}"
         if git ls-files --error-unmatch "${old_file}" > /dev/null 2>&1
         then
            exekutor git mv "${old_file}" "${new_file}"
         else
            exekutor mv "${old_file}" "${new_file}"
         fi
         log_info "Renamed ${C_RESET_BOLD}${old_file}${C_INFO} to ${C_RESET_BOLD}${new_file}"
      done

      # Rename MulleObjCLoader+*.h files to MulleObjCDeps+*.h
      shell_enable_nullglob
      for old_file in `find "${srcdir}" -name 'MulleObjCLoader+*.[hm]'`
      do
         new_file="${old_file/MulleObjCLoader/MulleObjCDeps}"
         if git ls-files --error-unmatch "${old_file}" > /dev/null 2>&1
         then
            exekutor git mv "${old_file}" "${new_file}"
         else
            exekutor mv "${old_file}" "${new_file}"
         fi
         log_info "Renamed ${C_RESET_BOLD}${old_file}${C_INFO} to ${C_RESET_BOLD}${new_file}"
      done
      shell_disable_nullglob
   fi

   include "sde::project"

   log_verbose "Replacing MulleObjCLoader and objc-loader in project"

   # create inline sed expression command
   local sed_cmdline

   sed_cmdline="inplace_sed"

   local check

   check="$(sed 's/[[:<:]]old[[:>:]]/new/g' <<< "old moldy" 2> /dev/null)"
   if [ "${check}" = "new moldy" ]
   then
      sed_cmdline="${sed_cmdline} -e 's/[[:<:]]MulleObjCLoader[[:>:]]/MulleObjCDeps/g'"
      sed_cmdline="${sed_cmdline} -e 's/[[:<:]]objc-loader[[:>:]]/objc-deps/g'"
   else
      check="$(sed 's/\<old\>/new/g' <<< "old moldy" 2> /dev/null)"
      if [ "${check}" = "new moldy" ]
      then
         sed_cmdline="${sed_cmdline} -e 's/\<MulleObjCLoader\>/MulleObjCDeps/g'"
         sed_cmdline="${sed_cmdline} -e 's/\<objc-loader\>/objc-deps/g'"
      else
         sed_cmdline="${sed_cmdline} -e 's/MulleObjCLoader/MulleObjCDeps/g'"
         sed_cmdline="${sed_cmdline} -e 's/objc-loader/objc-deps/g'"
      fi
   fi

   local grep_cmdline

   grep_cmdline="grep -q -s -n"
   grep_cmdline="${grep_cmdline} -e 'MulleObjCLoader'"
   grep_cmdline="${grep_cmdline} -e 'objc-loader'"

   grep_cmdline="${grep_cmdline} -e 'MulleObjCDeps'"
   grep_cmdline="${grep_cmdline} -e 'objc-deps'"

   sde::project::_local_search_and_replace_contents "${grep_cmdline}" "${sed_cmdline}"
   sde::project::walk_over_mulle_match_path sde::project::search_and_replace_contents "${grep_cmdline}" "${sed_cmdline}"

   local dir

   .foreachpath dir in ${MULLE_SDE_TEST_PATH:-test} demo
   .do
      if [ ! -e "${dir}/.mulle/etc/sourcetree/config" ]
      then
         .continue
      fi

      (
         cd "${dir}"
         MULLE_VIRTUAL_ROOT=
         MULLE_VIRTUAL_ROOT_ID=
         mulle-sde dep move --if-exists Foundation-startup to bottom
         mulle-sde dep move --if-exists MulleFoundation-startup to bottom
         mulle-sde dep move --if-exists MulleStandardFoundation-startup to bottom
         mulle-sde dep move --if-exists MulleObjC-startup to bottom
         mulle-sde dep move --if-exists mulle-objc-runtime-startup to bottom
         mulle-sde dep move --if-exists mulle-testallocator to bottom
      )
   .done
}


sde::migrate::from_v3_9_to_v3_10()
{
   log_entry "sde::migrate::from_v3_9_to_v3_10" "$@"

   if [ ! -f "CMakeLists.txt" ]
   then
      return
   fi

   log_info "Renaming cmake includes in CMakeLists.txt"

   #
   # These cmake modules install nothing and were renamed. The old names
   # still exist as forwarding stubs, but migrate to the new names.
   #
   #   InstallCMakeInclude -> AddSubdirectorySupport
   #   InstallCMakePackage -> FindPackageSupport
   #   InstallRpath        -> Rpath
   #
   inplace_sed CMakeLists.txt \
      -e 's/InstallCMakeInclude/AddSubdirectorySupport/g' \
      -e 's/InstallCMakePackage/FindPackageSupport/g' \
      -e 's/InstallRpath/Rpath/g'
}


#
# Dependency renames
#
# Extensions install rename files into ".mulle/share/sde/renames" and a
# project may add its own in ".mulle/etc/sde/renames". Each file describes
# the rename of one dependency in key=value style:
#
#    address=mulle-objc-list
#    newaddress=mulle-objc-tools
#    url=https://github.com/mulle-objc/mulle-objc-list
#    newurl=https://github.com/mulle-objc/mulle-objc-tools
#    env=MULLE__OBJC__LIST:MULLE__OBJC__TOOLS
#
# "url" and "newurl" are optional, if the URL can be derived by replacing
# the address. "env" can be repeated. The pass is data driven and
# idempotent: if the old address is not present, nothing happens.
#
sde::migrate::r_get_rename_files()
{
   log_entry "sde::migrate::r_get_rename_files" "$@"

   local directory
   local filename
   local files

   files=""

   shell_enable_nullglob
   for directory in .mulle/share/sde/renames .mulle/etc/sde/renames
   do
      for filename in "${directory}"/*
      do
         if [ -f "${filename}" ]
         then
            r_add_line "${files}" "${filename}"
            files="${RVAL}"
         fi
      done
   done
   shell_disable_nullglob

   RVAL="${files}"
}


# sde::migrate::get_word_boundaries
#
#    figure out how the local sed/grep spell word boundaries and store them
#    in SDE_MIGRATE_BOUNDARY_PREFIX and SDE_MIGRATE_BOUNDARY_SUFFIX.
#
sde::migrate::get_word_boundaries()
{
   log_entry "sde::migrate::get_word_boundaries" "$@"

   if [ "${SDE_MIGRATE_BOUNDARIES_DETECTED:-NO}" = 'YES' ]
   then
      return
   fi

   local check

   check="`sed 's/[[:<:]]old[[:>:]]/new/g' <<< "old moldy" 2> /dev/null`"
   if [ "${check}" = "new moldy" ]
   then
      SDE_MIGRATE_BOUNDARY_PREFIX='[[:<:]]'
      SDE_MIGRATE_BOUNDARY_SUFFIX='[[:>:]]'
   else
      check="`sed 's/\<old\>/new/g' <<< "old moldy" 2> /dev/null`"
      if [ "${check}" = "new moldy" ]
      then
         SDE_MIGRATE_BOUNDARY_PREFIX='\<'
         SDE_MIGRATE_BOUNDARY_SUFFIX='\>'
      else
         SDE_MIGRATE_BOUNDARY_PREFIX=''
         SDE_MIGRATE_BOUNDARY_SUFFIX=''
      fi
   fi

   SDE_MIGRATE_BOUNDARIES_DETECTED='YES'
   export SDE_MIGRATE_BOUNDARY_PREFIX
   export SDE_MIGRATE_BOUNDARY_SUFFIX
   export SDE_MIGRATE_BOUNDARIES_DETECTED
}


# r_boundary_sed_expression <escaped-old> <escaped-new>
#
#    return a sed "s///g" expression, that respects word boundaries if the
#    local sed supports them.
#
sde::migrate::r_boundary_sed_expression()
{
   log_entry "sde::migrate::r_boundary_sed_expression" "$@"

   local old="$1"
   local new="$2"

   sde::migrate::get_word_boundaries

   RVAL="s/${SDE_MIGRATE_BOUNDARY_PREFIX}${old}${SDE_MIGRATE_BOUNDARY_SUFFIX}/${new}/g"
}


sde::migrate::rename_dependency()
{
   log_entry "sde::migrate::rename_dependency" "$@"

   local filename="$1"

   local address
   local newaddress
   local url
   local newurl

   local envs

   local key
   local value

   address=""
   newaddress=""
   url=""
   newurl=""
   envs=""

   while IFS='=' read -r key value
   do
      r_trim_whitespace "${key}"
      key="${RVAL}"
      r_trim_whitespace "${value}"
      value="${RVAL}"

      case "${key}" in
         address)
            address="${value}"
         ;;

         newaddress)
            newaddress="${value}"
         ;;

         url)
            url="${value}"
         ;;

         newurl)
            newurl="${value}"
         ;;

         env)
            r_add_line "${envs}" "${value}"
            envs="${RVAL}"
         ;;
      esac
   done < "${filename}"

   if [ -z "${address}" -o -z "${newaddress}" ]
   then
      log_warning "\"${filename}\" needs both address and newaddress, skipping"
      return 0
   fi

   local escaped_address
   local escaped_newaddress

   r_escaped_sed_pattern "${address}"
   escaped_address="${RVAL}"
   r_escaped_sed_replacement "${newaddress}"
   escaped_newaddress="${RVAL}"

   #
   # sed program to rewrite a single sourcetree config line
   #
   local program

   program="/^${escaped_address};/ { s/^${escaped_address};/${escaped_newaddress};/; s/${escaped_address}/${escaped_newaddress}/g"

   if [ ! -z "${url}" -a ! -z "${newurl}" ]
   then
      local escaped_url
      local escaped_newurl

      r_escaped_sed_pattern "${url}"
      escaped_url="${RVAL}"
      r_escaped_sed_replacement "${newurl}"
      escaped_newurl="${RVAL}"

      program="${program}; s/${escaped_url}/${escaped_newurl}/g"
   fi

   #
   # sed program and grep expression to rewrite environment files
   #
   local envprogram
   local envgrep
   local envpair
   local envname
   local newenvname
   local escaped_envname
   local escaped_newenvname

   envprogram=""
   envgrep=""

   .foreachline envpair in ${envs}
   .do
      envname="${envpair%%:*}"
      newenvname="${envpair#*:}"

      if [ -z "${envname}" -o -z "${newenvname}" ]
      then
         .continue
      fi

      r_escaped_sed_pattern "${envname}"
      escaped_envname="${RVAL}"
      r_escaped_sed_replacement "${newenvname}"
      escaped_newenvname="${RVAL}"

      program="${program}; s/${escaped_envname}/${escaped_newenvname}/g"

      r_concat "${envprogram}" "s/${escaped_envname}/${escaped_newenvname}/g" "; "
      envprogram="${RVAL}"

      r_concat "${envgrep}" "${envname}" "|"
      envgrep="${RVAL}"
   .done

   program="${program}; }"

   sde::migrate::get_word_boundaries

   r_concat "${envgrep}" \
            "${SDE_MIGRATE_BOUNDARY_PREFIX}${address}${SDE_MIGRATE_BOUNDARY_SUFFIX}" \
            "|"
   envgrep="${RVAL}"

   #
   # rewrite the sourcetree configs
   #
   # A sourcetree may have multiple configs (see "mulle-sourcetree config").
   # The default one is called "config", but "mulle-sde config switch" creates
   # arbitrarily named ones like "glfw" or "sdl". All of them must be rewritten,
   # so don't restrict the glob to "config*".
   #
   local config
   local directory

   shell_enable_nullglob
   for directory in .mulle/etc/sourcetree .mulle/share/sourcetree
   do
      for config in "${directory}"/*
      do
         if [ ! -f "${config}" ]
         then
            continue
         fi

         if ! grep -q -s -e "^${address};" "${config}"
         then
            continue
         fi

         _log_info "Renaming ${C_RESET_BOLD}${address}${C_INFO} to \
${C_RESET_BOLD}${newaddress}${C_INFO} in \"${config}\""
         inplace_sed -e "${program}" "${config}" || return 1
      done
   done
   shell_disable_nullglob

   if [ -z "${envprogram}" ]
   then
      return 0
   fi

   #
   # rewrite the environment files
   #
   sde::migrate::r_boundary_sed_expression "${escaped_address}" \
                                           "${escaped_newaddress}"
   envprogram="${RVAL}; ${envprogram}"

   shell_enable_nullglob
   for directory in .mulle/etc/env .mulle/share/env
   do
      for config in "${directory}"/*
      do
         if [ ! -f "${config}" ]
         then
            continue
         fi

         if ! grep -q -s -E -e "${envgrep}" "${config}"
         then
            continue
         fi

         _log_info "Renaming ${C_RESET_BOLD}${address}${C_INFO} references \
in \"${config}\""
         inplace_sed -e "${envprogram}" "${config}" || return 1
      done
   done
   shell_disable_nullglob

   return 0
}


sde::migrate::dependency_renames()
{
   log_entry "sde::migrate::dependency_renames" "$@"

   local files
   local filename

   files=""

   sde::migrate::r_get_rename_files
   files="${RVAL}"

   if [ -z "${files}" ]
   then
      log_fluff "No dependency rename files found"
      return 0
   fi

   .foreachline filename in ${files}
   .do
      sde::migrate::rename_dependency "${filename}" || return 1
   .done
}


sde::migrate::do()
{
   log_entry "sde::migrate::do" "$@"

   local oldversion="$1"
   local version="$2"

   if [ -f ".mulle/share/env/include-environment.sh" ]
   then
      export MULLE_VIRTUAL_ROOT="`pwd -P`"
      r_fnv1a_32  "${MULLE_VIRTUAL_ROOT}"
      printf -v MULLE_VIRTUAL_ROOT_ID "%08x" "${RVAL}"
      export MULLE_VIRTUAL_ROOT_ID

      log_fluff "Rereading settings in subshell"
      . ".mulle/share/env/include-environment.sh"
   fi

   local oldmajor
   local oldminor

   oldmajor="${oldversion%%.*}"
   oldminor="${oldversion#*.}"
   oldminor="${oldminor%%.*}"

   local major
   local minor

   major="${version%%.*}"
   minor="${version#*.}"
   minor="${minor%%.*}"

   if [ "${oldmajor}" -eq 0 -a "${major}" -eq 0 -a "${oldminor}" -lt 42 ]
   then
      (
         sde::migrate::from_v0_41_to_v42
      ) || exit 1
      oldmajor=0
      oldminor=42
   fi

   if [ "${oldmajor}" -eq 0 -a "${major}" -eq 0 -a "${oldminor}" -lt 47 ]
   then
      (
         sde::migrate::from_v0_46_to_v47
      ) || exit 1
      oldmajor=0
      oldminor=47
   fi

   if [ "${oldmajor}" -lt 1 ] || [ "${oldmajor}" -eq 1 -a "${oldminor}" -lt 14 ]
   then
      (
         sde::migrate::from_v0_47_to_v1_14
      ) || exit 1
      oldmajor=1
      oldminor=14
   fi

   if [ "${oldmajor}" -lt 2 ] || [ "${oldmajor}" -eq 2 -a "${oldminor}" -lt 2 ]
   then
      (
         sde::migrate::from_v1_14_to_v2_2
      ) || exit 1
      oldmajor=2
      oldminor=2
   fi

   if [ "${oldmajor}" -lt 3 ] || [ "${oldmajor}" -eq 3 -a "${oldminor}" -lt 3 ]
   then
      (
         sde::migrate::from_v2_2_to_v3_3
      ) || exit 1
      oldmajor=3
      oldminor=3
   fi

   # for debugging run this always before release...
   if [ "${oldmajor}" -lt 3 ] || [ "${oldmajor}" -eq 3 -a "${oldminor}" -lt 7 ]
   then
      (
         sde::migrate::from_v3_3_to_v3_7
      ) || exit 1
      oldmajor=3
      oldminor=7
   fi

   if [ "${oldmajor}" -lt 3 ] || [ "${oldmajor}" -eq 3 -a "${oldminor}" -lt 8 ]
   then
      (
         sde::migrate::from_v3_7_to_v3_8
      ) || exit 1
      oldmajor=3
      oldminor=8
   fi

   if [ "${oldmajor}" -lt 3 ] || [ "${oldmajor}" -eq 3 -a "${oldminor}" -lt 10 ]
   then
      (
         sde::migrate::from_v3_9_to_v3_10
      ) || exit 1
      oldmajor=3
      oldminor=10
   fi

   #
   # if craft etc is same as share now, we can remove etc
   #
   if diff .mulle/etc/craft .mulle/share/craft > /dev/null 2>&1
   then
      log_info "Removing .mulle/etc/craft as it's not different from .mulle/share/craft"
      rmdir_safer .mulle/etc/craft
   fi
}


# useful for testing
sde::migrate::main()
{
   log_entry "sde::migrate::main" "$@"

   local newversion="${MULLE_EXECUTABLE_VERSION}"
   local oldversion

   #
   # handle options
   #
   while [ $# -ne 0 ]
   do
      case "$1" in
         -h|--help|help)
            sde::migrate::usage
         ;;

         -*)
            sde::migrate::usage "Unknown option \"$1\""
         ;;

         *)
            break
         ;;
      esac

      shift
   done

   if [ $# -gt 0 ]
   then
      oldversion="$1"
      shift
   fi

   if [ $# -gt 0 ]
   then
      newversion="$1"
      shift
   fi

   [ $# -ne 0 ] && sde::migrate::usage "Supeflous arguments \"$*\""

   include "sde::init"

   if [ -z "${oldversion}" ]
   then
      sde::init::r_get_old_version
      oldversion="${RVAL}"
   fi

   sde::init::protect_unprotect "Unprotect" "ug+w"
   (
      MULLE_VIBECODING=NO
      sde::migrate::do "${oldversion}" "${newversion}" || exit 1
      sde::migrate::dependency_renames || exit 1
   )
   rc=$?

   sde::init::protect_unprotect "Protect" "a-w"

   return $rc
}
