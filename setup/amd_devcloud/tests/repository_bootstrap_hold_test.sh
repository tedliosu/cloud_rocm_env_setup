#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=../lib/amd_devcloud_vars.sh
. "${SCRIPT_DIR}/../lib/amd_devcloud_vars.sh"
# shellcheck source=../lib/amd_devcloud_funcs.sh
. "${SCRIPT_DIR}/../lib/amd_devcloud_funcs.sh"

readonly TEST_PIN="${AMD_DEVCLOUD_REPOSITORY_BOOTSTRAP_PACKAGE_VERSION}"
TEST_SELECTION=install
TEST_VERSION="${TEST_PIN}"
TEST_QUERY_STATUS=0
TEST_HOLD_STATUS=0
TEST_APPLY_HOLD=1
TEST_HOLD_CALLS=0

dpkg-query() {
    # Keep the field names literal for dpkg-query.
    # shellcheck disable=SC2016
    [ "$#" -eq 3 ] && [ "$1" = --show ] &&
        [ "$2" = '--showformat=${db:Status-Want}\t${db:Status-Eflag}\t${db:Status-Status}\t${Version}\n' ] &&
        [ "$3" = amdgpu-install ] || return 64
    [ "${TEST_QUERY_STATUS}" -eq 0 ] || return "${TEST_QUERY_STATUS}"
    printf '%s\tok\tinstalled\t%s\n' "${TEST_SELECTION}" "${TEST_VERSION}"
}

sudo() {
    TEST_HOLD_CALLS=$((TEST_HOLD_CALLS + 1))
    [ "$#" -eq 4 ] && [ "$*" = '--set-home apt-mark hold amdgpu-install' ] || return 64
    [ "${TEST_HOLD_STATUS}" -eq 0 ] || return "${TEST_HOLD_STATUS}"
    if [ "${TEST_APPLY_HOLD}" -eq 1 ]; then
        TEST_SELECTION=hold
    fi
}

# A failed query would stop a live run. Plan mode may still describe the hold.
TEST_QUERY_STATUS=2
SHOW_PLAN_ONLY=1 ensure_amd_devcloud_repository_bootstrap_hold_dont_wrap >/dev/null
[ "${TEST_HOLD_CALLS}" -eq 0 ]
if ensure_amd_devcloud_repository_bootstrap_hold_dont_wrap 2>/dev/null; then
    echo "FAILED: unreadable bootstrap package state was accepted!" >&2
    exit 1
fi
[ "${TEST_HOLD_CALLS}" -eq 0 ]
TEST_QUERY_STATUS=0

ensure_amd_devcloud_repository_bootstrap_hold_dont_wrap
ensure_amd_devcloud_repository_bootstrap_hold_dont_wrap
if [ "${TEST_SELECTION}" != hold ] || [ "${TEST_HOLD_CALLS}" -ne 1 ]; then
    echo "FAILED: bootstrap hold was not applied exactly once across reruns!" >&2
    exit 1
fi

# A newer version or a selection marked for removal belongs to the operator.
TEST_VERSION="31.60.0.0.31600000-2407772.24.04"
if ensure_amd_devcloud_repository_bootstrap_hold_dont_wrap 2>/dev/null; then
    echo "FAILED: a held bootstrap version outside the pin was accepted!" >&2
    exit 1
fi
TEST_VERSION="${TEST_PIN}"
TEST_SELECTION=deinstall
if ensure_amd_devcloud_repository_bootstrap_hold_dont_wrap 2>/dev/null; then
    echo "FAILED: a pending package removal was overwritten!" >&2
    exit 1
fi
[ "${TEST_HOLD_CALLS}" -eq 1 ]

TEST_SELECTION=install
TEST_HOLD_STATUS=1
if ensure_amd_devcloud_repository_bootstrap_hold_dont_wrap 2>/dev/null; then
    echo "FAILED: apt-mark hold failure was accepted!" >&2
    exit 1
fi
[ "${TEST_HOLD_CALLS}" -eq 2 ]
TEST_HOLD_STATUS=0
TEST_APPLY_HOLD=0
if ensure_amd_devcloud_repository_bootstrap_hold_dont_wrap 2>/dev/null; then
    echo "FAILED: apt-mark success without a verified hold was accepted!" >&2
    exit 1
fi
[ "${TEST_HOLD_CALLS}" -eq 3 ]

echo "PASSED DevCloud repository-bootstrap hold tests!"
