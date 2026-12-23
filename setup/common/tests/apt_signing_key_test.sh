#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
cd "${SCRIPT_DIR}"
# shellcheck source=../lib/shared_vars.sh
. "../lib/shared_vars.sh"
# shellcheck source=../lib/util_funcs.sh
. "../lib/util_funcs.sh"

TEST_TMP_DIR="$(mktemp --directory)"
readonly TEST_TMP_DIR
export TMPDIR="${TEST_TMP_DIR}"
trap 'rm --recursive --force -- "${TEST_TMP_DIR}"' EXIT
readonly TEST_EVENTS="${TEST_TMP_DIR}/events"

# Model the missing vendor keyring package regardless of the test host.
test() {
    if [ "$*" = "-f /usr/share/doc/kitware-archive-keyring/copyright" ]; then
        return 1
    fi
    builtin test "$@"
}

# Both signing-key stages probe dpkg without sudo. Other sourced stages are unused.
# shellcheck disable=SC2032
dpkg() {
    [ "$*" = "--status ca-certificates gpg wget" ]
}

# The missing-CMake scenario reaches the Kitware signing-key bootstrap.
dpkg-query() {
    # Keep these field names literal for dpkg-query.
    # shellcheck disable=SC2016
    [ "$#" -eq 3 ] && [ "$1" = --show ] &&
        [ "$2" = '--showformat=${db:Status-Status}\t${db:Status-Eflag}\t${Version}\n' ] &&
        [ "$3" = cmake ] || return 64
    return 1
}

wget() {
    printf '%s\n' wget >> "${TEST_EVENTS}"
    if [ "$#" -ne 7 ] ||
        [ "$1 $2 $3 $4 $5" != "--no-config --https-only --max-redirect=0 --timeout=20 --tries=1" ] ||
        [[ "$6" != --output-document="${TEST_TMP_DIR}"/apt-signing-key.*/archive.asc ]] ||
        [ "$7" != "${TEST_KEY_URL}" ]; then
        printf '%s\n' 'unexpected wget invocation' >> "${TEST_EVENTS}"
        return 64
    fi
    if [ "${TEST_FETCH_SUCCEEDS}" -eq 0 ]; then
        return 1
    fi
    printf '%s\n' 'unexpected signing-key bytes' > "${6#--output-document=}"
}

gpg() {
    printf '%s\n' gpg >> "${TEST_EVENTS}"
    return 64
}

sha256sum() {
    local _record
    if [ "$*" != "--check --status" ] || ! IFS= read -r _record ||
        [ "${_record}" != "${TEST_KEY_SHA256}  archive.asc" ]; then
        printf '%s\n' 'unexpected digest check' >> "${TEST_EVENTS}"
        return 64
    fi
    command sha256sum "$@" <<< "${_record}"
}

sudo() {
    printf '%s\n' sudo >> "${TEST_EVENTS}"
    return 64
}

# Usage: expect_rejected_signing_key <vendor> <stage> [stage arguments...]
expect_rejected_signing_key() {
    local _vendor="$1"
    shift
    local _output _expected
    for TEST_FETCH_SUCCEEDS in 0 1; do
        : > "${TEST_EVENTS}"
        if _output="$("$@" 2>&1)"; then
            echo "FAILED: ${_vendor} setup accepted an unavailable or unverified signing key!" >&2
            exit 1
        fi
        if [ "${TEST_FETCH_SUCCEEDS}" -eq 0 ]; then
            _expected="${_vendor} signing key from the reviewed URL without redirects"
        else
            _expected="${_vendor} signing-key digest differs from the reviewed artifact"
        fi
        if [[ "${_output}" != *"${_expected}"* ]] || [ "$(<"${TEST_EVENTS}")" != wget ]; then
            echo "FAILED: ${_vendor} setup did not stop after the expected rejection!" >&2
            printf '%s\n' "${_output}" "$(<"${TEST_EVENTS}")" >&2
            exit 1
        fi
        if compgen -G "${TEST_TMP_DIR}/apt-signing-key.*" >/dev/null; then
            echo "FAILED: ${_vendor} setup left temporary key files after rejection!" >&2
            exit 1
        fi
    done
}

TEST_KEY_URL="${KITWARE_APT_KEY_URL}"
TEST_KEY_SHA256="${KITWARE_APT_KEY_SHA256}"
expect_rejected_signing_key Kitware ensure_pinned_cmake noble unused-pin
TEST_KEY_URL="${INTEL_ONEAPI_APT_KEY_URL}"
TEST_KEY_SHA256="${INTEL_ONEAPI_APT_KEY_SHA256}"
expect_rejected_signing_key Intel ensure_oneapi_tbb_libs 2023.0

echo "PASSED Kitware and Intel APT signing-key rejection tests!"
