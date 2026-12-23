#!/bin/bash

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=../lib/util_funcs.sh
. "../lib/util_funcs.sh"

TEST_DIR="$(mktemp --directory)"
readonly TEST_DIR
trap 'rm --recursive --force -- "${TEST_DIR}"' EXIT
readonly TEST_EVENTS="${TEST_DIR}/events"
readonly TEST_PIN="4.1.2-0test1"

dpkg-query() {
    # Keep these field names literal for dpkg-query.
    # shellcheck disable=SC2016
    [ "$#" -eq 3 ] && [ "$1" = --show ] &&
        [ "$2" = '--showformat=${db:Status-Status}\t${db:Status-Eflag}\t${Version}\n' ] &&
        [ "$3" = cmake ] || return 64
    printf '%s\n' "${TEST_STATE}"
    return "${TEST_QUERY_STATUS}"
}

# Simulate an existing vendor keyring and prerequisites for the install cases.
test() {
    if [ "$*" = "-f /usr/share/doc/kitware-archive-keyring/copyright" ]; then
        return 0
    fi
    builtin test "$@"
}

# The shared library also contains unrelated sudo-backed dpkg calls.
# shellcheck disable=SC2032
dpkg() {
    [ "$*" = '--status ca-certificates gpg wget' ]
}

sudo() {
    printf '%s\n' "$*" >> "${TEST_EVENTS}"
    case "$*" in
        '--set-home tee /etc/apt/sources.list.d/kitware.list')
            local _source_line
            read -r _source_line &&
                [ "${_source_line}" = 'deb [signed-by=/usr/share/keyrings/kitware-archive-keyring.gpg] https://apt.kitware.com/ubuntu/ noble main' ]
            ;;
        '--set-home apt-get update'|'--set-home apt-get install --assume-yes --reinstall kitware-archive-keyring'|\
            "--set-home apt-get install --assume-yes cmake=${TEST_PIN}")
            return 0
            ;;
        *) return 64 ;;
    esac
}

# Usage: check_cmake_case <dpkg_exit> <dpkg_output> <expected_exit> <diagnostic>
check_cmake_case() {
    local TEST_QUERY_STATUS="$1"
    local TEST_STATE="$2"
    local _output
    local _status=0
    : > "${TEST_EVENTS}"
    _output="$(ensure_pinned_cmake noble "${TEST_PIN}" 2>&1)" || _status=$?
    if [ "${_status}" -ne "$3" ] || [[ "${_output}" != *"$4"* ]]; then
        printf 'FAILED: unexpected CMake result for dpkg state %q, status %s.\n%s\n' \
            "${TEST_STATE}" "${_status}" "${_output}" >&2
        exit 1
    fi
}

check_cmake_case 0 $'installed\tok\t'"${TEST_PIN}" 0 "matches the selected pin"
[ ! -s "${TEST_EVENTS}" ]
check_cmake_case 0 $'installed\tok\t4.2.0-0test1' 1 "4.2.0-0test1 is already installed. The selected pin is ${TEST_PIN}"
[ ! -s "${TEST_EVENTS}" ]
check_cmake_case 0 $'unpacked\tok\t'"${TEST_PIN}" 1 "unexpected dpkg package state"
[ ! -s "${TEST_EVENTS}" ]
check_cmake_case 0 $'installed\treinstreq\t'"${TEST_PIN}" 1 "unexpected dpkg package state"
[ ! -s "${TEST_EVENTS}" ]
check_cmake_case 2 "" 1 "unable to read the CMake package state"
[ ! -s "${TEST_EVENTS}" ]

_install_commands=$'--set-home tee /etc/apt/sources.list.d/kitware.list\n--set-home apt-get update\n'
_install_commands+=$'--set-home apt-get install --assume-yes --reinstall kitware-archive-keyring\n'
_install_commands+="--set-home apt-get install --assume-yes cmake=${TEST_PIN}"
check_cmake_case 1 "" 0 ""
[ "$(<"${TEST_EVENTS}")" = "${_install_commands}" ]
check_cmake_case 0 $'config-files\tok\t4.2.0-0test1' 0 ""
[ "$(<"${TEST_EVENTS}")" = "${_install_commands}" ]

echo "PASSED pinned CMake package-state tests!"
