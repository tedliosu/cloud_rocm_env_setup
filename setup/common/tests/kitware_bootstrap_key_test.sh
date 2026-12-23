#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
cd "${SCRIPT_DIR}"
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

# The Kitware stage probes dpkg without sudo. Other sourced stages are unused.
# shellcheck disable=SC2032
dpkg() {
    [ "$*" = "--status ca-certificates gpg wget" ]
}

wget() {
    printf '%s\n' wget >> "${TEST_EVENTS}"
    if [ "$#" -ne 7 ] ||
        [ "$1 $2 $3 $4 $5" != "--no-config --https-only --max-redirect=0 --timeout=20 --tries=1" ] ||
        [[ "$6" != --output-document="${TEST_TMP_DIR}"/kitware-bootstrap-key.*/archive.asc ]] ||
        [ "$7" != "https://apt.kitware.com/keys/kitware-archive-latest.asc" ]; then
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

sudo() {
    printf '%s\n' sudo >> "${TEST_EVENTS}"
    return 64
}

for TEST_FETCH_SUCCEEDS in 0 1; do
    : > "${TEST_EVENTS}"
    if _output="$(ensure_pinned_cmake noble unused-pin 2>&1)"; then
        echo "FAILED: Kitware setup accepted an unavailable or unverified signing key!" >&2
        exit 1
    fi
    if [ "${TEST_FETCH_SUCCEEDS}" -eq 0 ]; then
        _expected="without redirects"
    else
        _expected="digest differs from the reviewed artifact"
    fi
    if [[ "${_output}" != *"${_expected}"* ]] || [ "$(<"${TEST_EVENTS}")" != wget ]; then
        echo "FAILED: Kitware setup did not stop after the expected rejection!" >&2
        printf '%s\n' "${_output}" "$(<"${TEST_EVENTS}")" >&2
        exit 1
    fi
    if compgen -G "${TEST_TMP_DIR}/kitware-bootstrap-key.*" >/dev/null; then
        echo "FAILED: Kitware setup left temporary key files after rejection!" >&2
        exit 1
    fi
done

echo "PASSED Kitware bootstrap signing-key rejection tests!"
