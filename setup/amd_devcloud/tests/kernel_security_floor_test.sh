#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
readonly SCRIPT_DIR

# shellcheck source=../lib/amd_devcloud_vars.sh
. "${SCRIPT_DIR}/../lib/amd_devcloud_vars.sh"
# shellcheck source=../lib/amd_devcloud_funcs.sh
. "${SCRIPT_DIR}/../lib/amd_devcloud_funcs.sh"

TEST_KERNEL_RELEASE="6.8.0-151-generic"
TEST_KERNEL_PACKAGE_STATUS="installed"
TEST_KERNEL_PACKAGE_VERSION="${AMD_DEVCLOUD_MINIMUM_FIXED_KERNEL_PACKAGE_VERSION}"
TEST_UNAME_STATUS=0
TEST_DPKG_QUERY_STATUS=0

uname() {
    [ "$*" = "--kernel-release" ] || return 64
    [ "${TEST_UNAME_STATUS}" -eq 0 ] || return "${TEST_UNAME_STATUS}"
    printf '%s\n' "${TEST_KERNEL_RELEASE}"
}

dpkg-query() {
    [ "$*" = "--show --showformat=\${db:Status-Status}\\t\${Version}\\n linux-image-${TEST_KERNEL_RELEASE}" ] ||
        return 64
    [ "${TEST_DPKG_QUERY_STATUS}" -eq 0 ] ||
        return "${TEST_DPKG_QUERY_STATUS}"
    printf '%s\t%s\n' \
        "${TEST_KERNEL_PACKAGE_STATUS}" "${TEST_KERNEL_PACKAGE_VERSION}"
}

# Usage: reset_kernel_fixture
# Inputs: None; resets the mutable kernel observation globals.
# Outputs: None.
# Returns: 0.
reset_kernel_fixture() {
    TEST_KERNEL_RELEASE="6.8.0-151-generic"
    TEST_KERNEL_PACKAGE_STATUS="installed"
    TEST_KERNEL_PACKAGE_VERSION="${AMD_DEVCLOUD_MINIMUM_FIXED_KERNEL_PACKAGE_VERSION}"
    TEST_UNAME_STATUS=0
    TEST_DPKG_QUERY_STATUS=0
    unset SHOW_PLAN_ONLY
}

# Usage: expect_kernel_acceptance
# Inputs: Current kernel fixture globals; no arguments or stdin.
# Outputs: Suppresses verifier output; emits a failure diagnostic on mismatch.
# Returns: 0 on expected acceptance; exits the test on unexpected rejection.
expect_kernel_acceptance() {
    # shellcheck disable=SC2119 # Exercise the zero-argument interface.
    if ! verify_amd_devcloud_kernel_security_floor_dont_wrap >/dev/null; then
        echo "FAILED: expected kernel security-floor acceptance!" >&2
        exit 1
    fi
}

# Usage: expect_kernel_rejection
# Inputs: Current kernel fixture globals; no arguments or stdin.
# Outputs: Suppresses expected verifier output; emits a diagnostic on mismatch.
# Returns: 0 on expected rejection; exits the test on unexpected acceptance.
expect_kernel_rejection() {
    # shellcheck disable=SC2119 # Exercise the zero-argument interface.
    if verify_amd_devcloud_kernel_security_floor_dont_wrap \
        >/dev/null 2>&1; then
        echo "FAILED: expected kernel security-floor rejection!" >&2
        exit 1
    fi
}

# Usage: expect_upgrade_option <expected_option>
# Inputs: Expected selector stdout and current kernel fixture globals; no stdin.
# Outputs: Suppresses expected selector output; emits a diagnostic on mismatch.
# Returns: 0 on the expected selection; exits the test on mismatch.
expect_upgrade_option() {
    local _expected_option="$1"
    local _actual_option

    if ! _actual_option="$(
        select_amd_devcloud_system_upgrade_option_dont_wrap
    )"; then
        echo "FAILED: expected system-upgrade option selection!" >&2
        exit 1
    fi
    if [ "${_actual_option}" != "${_expected_option}" ]; then
        echo "FAILED: unexpected system-upgrade option '${_actual_option}'!" >&2
        exit 1
    fi
}

# Usage: expect_upgrade_selection_rejection
# Inputs: Current kernel fixture globals; no arguments or stdin.
# Outputs: Suppresses expected selector output; emits a diagnostic on mismatch.
# Returns: 0 on expected rejection; exits the test on unexpected acceptance.
expect_upgrade_selection_rejection() {
    if select_amd_devcloud_system_upgrade_option_dont_wrap \
        >/dev/null 2>&1; then
        echo "FAILED: expected system-upgrade selection rejection!" >&2
        exit 1
    fi
}

reset_kernel_fixture
expect_kernel_acceptance
expect_upgrade_option ""

reset_kernel_fixture
TEST_KERNEL_RELEASE="6.8.0-152-generic"
TEST_KERNEL_PACKAGE_VERSION="6.8.0-152.152"
expect_kernel_acceptance
expect_upgrade_option ""

reset_kernel_fixture
TEST_KERNEL_RELEASE="6.8.0-150-generic"
TEST_KERNEL_PACKAGE_VERSION="6.8.0-150.150"
expect_kernel_rejection
expect_upgrade_option "${AMD_DEVCLOUD_SYSTEM_UPGRADE_OPTION}"

reset_kernel_fixture
TEST_KERNEL_RELEASE="6.8.0-147-generic"
TEST_KERNEL_PACKAGE_VERSION="6.8.0-147.147"
expect_kernel_rejection
expect_upgrade_option "${AMD_DEVCLOUD_SYSTEM_UPGRADE_OPTION}"

reset_kernel_fixture
TEST_KERNEL_RELEASE="6.11.0-101-generic"
TEST_KERNEL_PACKAGE_VERSION="6.11.0-101.101"
expect_kernel_rejection
expect_upgrade_selection_rejection

reset_kernel_fixture
TEST_KERNEL_RELEASE="6.8.0-149-virtual"
expect_kernel_rejection

reset_kernel_fixture
TEST_KERNEL_PACKAGE_STATUS="config-files"
expect_kernel_rejection
expect_upgrade_selection_rejection

reset_kernel_fixture
TEST_KERNEL_PACKAGE_VERSION=""
expect_kernel_rejection
expect_upgrade_selection_rejection

reset_kernel_fixture
TEST_KERNEL_PACKAGE_VERSION=":"
expect_kernel_rejection
expect_upgrade_selection_rejection

reset_kernel_fixture
TEST_UNAME_STATUS=25
expect_kernel_rejection

reset_kernel_fixture
TEST_DPKG_QUERY_STATUS=26
expect_kernel_rejection

reset_kernel_fixture
SHOW_PLAN_ONLY=1
TEST_UNAME_STATUS=27
TEST_DPKG_QUERY_STATUS=28
_plan_output="$(verify_amd_devcloud_kernel_security_floor_dont_wrap)"
if grep --invert-match --extended-regexp --quiet '^\[PLAN ONLY\]' \
    <<< "${_plan_output}"; then
    echo "FAILED: kernel security-floor plan included unlabeled output!" >&2
    exit 1
fi

if verify_amd_devcloud_kernel_security_floor_dont_wrap unexpected \
    >/dev/null 2>&1; then
    echo "FAILED: kernel security-floor verifier accepted an argument!" >&2
    exit 1
fi
if select_amd_devcloud_system_upgrade_option_dont_wrap unexpected \
    >/dev/null 2>&1; then
    echo "FAILED: system-upgrade selector accepted an argument!" >&2
    exit 1
fi

echo "PASSED AMD DevCloud kernel security-floor tests!"
