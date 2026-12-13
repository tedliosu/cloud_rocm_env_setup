#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR
REPO_ROOT="$(realpath "${SCRIPT_DIR}/../..")"
readonly REPO_ROOT
TEST_TMP_DIR="$(mktemp --directory)"
readonly TEST_TMP_DIR
TEST_BIN_DIR="${TEST_TMP_DIR}/bin"
readonly TEST_BIN_DIR

# Usage: cleanup
# Inputs: None; uses the test temporary-directory global.
# Outputs: None.
# Returns: 0 after removing test state; may terminate the EXIT trap on failure.
cleanup() {
    rm --recursive --force -- "${TEST_TMP_DIR}"
}
trap cleanup EXIT

mkdir "${TEST_BIN_DIR}"

# shellcheck disable=SC2016
printf '%s\n' \
    '#!/bin/bash' \
    'set -euo pipefail' \
    '[ "$1" = "--fail" ]' \
    '[ "$2" = "--silent" ]' \
    '[ "$3" = "--show-error" ]' \
    '[ "$4" = "--location" ]' \
    '[ "$5" = "--proto" ]' \
    '[ "$6" = "=https" ]' \
    '[ "$7" = "--proto-redir" ]' \
    '[ "$8" = "=https" ]' \
    '[ "$9" = "--output" ]' \
    '[ "${11}" = "--write-out" ]' \
    '[ "${12}" = "%{url_effective}" ]' \
    '[ "${13}" = "${TEST_COMPATIBILITY_URL}" ]' \
    '[ "${TEST_CURL_STATUS}" -eq 0 ] || exit "${TEST_CURL_STATUS}"' \
    'cp -- "${TEST_HTML_FIXTURE}" "${10}"' \
    'printf "%s" "${TEST_EFFECTIVE_URL}"' \
    > "${TEST_BIN_DIR}/curl"
chmod +x "${TEST_BIN_DIR}/curl"
export PATH="${TEST_BIN_DIR}:/usr/bin:/bin"

# shellcheck source=../../setup/amd_devcloud/lib/amd_devcloud_vars.sh
. "${REPO_ROOT}/setup/amd_devcloud/lib/amd_devcloud_vars.sh"

readonly CHECKER="${REPO_ROOT}/security/check_amd_devcloud_driver_compatibility.sh"
TEST_HTML_FIXTURE="${TEST_TMP_DIR}/compatibility.html"
export TEST_HTML_FIXTURE
export TEST_COMPATIBILITY_URL="${AMD_DEVCLOUD_DRIVER_COMPATIBILITY_URL}"

# Usage: write_fixture <first-driver-rocm-cell> [second-driver-rocm-cell]
# Inputs: Required first compatibility cell and optional duplicate-row cell;
#         no stdin.
# Outputs: Replaces the HTML fixture with a minimal compatibility table.
# Returns: 0 after writing the fixture.
write_fixture() {
    local _first_supported="$1"
    local _second_supported="${2:-}"

    {
        printf '<html><body><table><tr><th>AMD GPU Driver (amdgpu)</th>'
        printf '<th>Supported ROCm versions</th></tr>'
        printf '<tr><td>%s</td><td>%s</td></tr>' \
            "${AMD_DEVCLOUD_DRIVER_COMPATIBILITY_FAMILY}" \
            "${_first_supported}"
        if [ -n "${_second_supported}" ]; then
            printf '<tr><td>%s</td><td>%s</td></tr>' \
                "${AMD_DEVCLOUD_DRIVER_COMPATIBILITY_FAMILY}" \
                "${_second_supported}"
        fi
        printf '</table></body></html>\n'
    } > "${TEST_HTML_FIXTURE}"
}

# Usage: reset_observations
# Inputs: None; resets mutable network-observation globals and fixture.
# Outputs: Replaces the HTML fixture with the accepted row.
# Returns: 0.
reset_observations() {
    TEST_CURL_STATUS=0
    TEST_EFFECTIVE_URL="${AMD_DEVCLOUD_DRIVER_COMPATIBILITY_URL}"
    export TEST_CURL_STATUS TEST_EFFECTIVE_URL
    write_fixture "7.0.x, 7.1.x, 7.2.x"
}

# Usage: expect_rejection <description>
# Inputs: Failure description and current fixture/network globals; no stdin.
# Outputs: Suppresses expected checker output; emits a diagnostic on mismatch.
# Returns: 0 on expected rejection; exits the test on unexpected acceptance.
expect_rejection() {
    local _description="$1"

    if "${CHECKER}" >/dev/null 2>&1; then
        echo "FAILED: ${_description} was accepted!" >&2
        exit 1
    fi
}

reset_observations
"${CHECKER}" >/dev/null

reset_observations
TEST_CURL_STATUS=22
export TEST_CURL_STATUS
expect_rejection "failed compatibility-document download"

reset_observations
TEST_EFFECTIVE_URL="https://unexpected.example/compatibility-matrix.html"
export TEST_EFFECTIVE_URL
expect_rejection "unexpected compatibility-document redirect"

reset_observations
write_fixture "7.0.x, 7.1.x"
expect_rejection "selected driver row without ROCm 7.2.x"

reset_observations
write_fixture "7.0.x, 7.1.x" "7.2.x"
expect_rejection "duplicate selected driver rows"

reset_observations
write_fixture "7.0.x, 7.1.x"
printf '<table><tr><td>31.70.x</td><td>7.2.x</td></tr></table>\n' \
    >> "${TEST_HTML_FIXTURE}"
expect_rejection "ROCm marker outside the selected driver row"

if "${CHECKER}" unexpected >/dev/null 2>&1; then
    echo "FAILED: compatibility checker accepted an argument!" >&2
    exit 1
fi

echo "PASSED AMD DevCloud driver-compatibility tests!"
