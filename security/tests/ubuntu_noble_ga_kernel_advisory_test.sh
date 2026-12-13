#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR
REPO_ROOT="$(realpath "${SCRIPT_DIR}/../..")"
readonly REPO_ROOT
TEST_TMP_DIR="$(mktemp --directory)"
readonly TEST_TMP_DIR
readonly PARSER="${REPO_ROOT}/security/parse_ubuntu_noble_ga_linux_oval.py"
readonly CHECKER="${REPO_ROOT}/security/check_ubuntu_noble_ga_kernel_advisories.sh"
TEST_BIN_DIR="${TEST_TMP_DIR}/bin"
readonly TEST_BIN_DIR
readonly TEST_OVAL_URL="https://security-metadata.canonical.com/oval/com.ubuntu.noble.usn.oval.xml.bz2"

# Usage: cleanup
# Removes the test-owned temporary directory; produces no output and returns
# the rm status.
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
    '[ "${13}" = "${TEST_OVAL_URL}" ]' \
    'cp -- "${TEST_COMPRESSED_FIXTURE}" "${10}"' \
    'printf "%s" "${TEST_EFFECTIVE_URL}"' \
    > "${TEST_BIN_DIR}/curl"
chmod +x "${TEST_BIN_DIR}/curl"
export PATH="${TEST_BIN_DIR}:/usr/bin:/bin"
export TEST_OVAL_URL

# Usage: write_fixture <path> <severity> <usn> <fixed-version>
# Writes one minimal Ubuntu-shaped OVAL definition; returns the redirection
# status and has no other side effects.
write_fixture() {
    local _path="$1"
    local _severity="$2"
    local _usn="$3"
    local _fixed_version="$4"

    printf '%s\n' \
        '<oval_definitions xmlns="http://oval.mitre.org/XMLSchema/oval-definitions-5">' \
        '  <definitions>' \
        '    <definition class="patch" id="oval:com.ubuntu.noble:def:1">' \
        '      <metadata>' \
        '        <title>Linux kernel vulnerabilities</title>' \
        "        <reference source=\"USN\" ref_id=\"${_usn}\" />" \
        '        <advisory>' \
        "          <severity>${_severity}</severity>" \
        '          <issued date="2026-12-01T00:00:00Z" />' \
        '        </advisory>' \
        '      </metadata>' \
        '      <criteria>' \
        "        <criterion comment=\"'linux' kernel in noble was vulnerable but has been fixed (note: '${_fixed_version}').\" />" \
        '      </criteria>' \
        '    </definition>' \
        '  </definitions>' \
        '</oval_definitions>' \
        > "${_path}"
}

# Usage: expect_parser_status <status> <floor> <description>
# Runs the parser against the current fixture with output suppressed; returns
# 0 only when its status matches the expected contract.
expect_parser_status() {
    local _expected_status="$1"
    local _floor="$2"
    local _description="$3"
    local _observed_status

    set +e
    python3 "${PARSER}" "${_fixture}" "${_floor}" >/dev/null 2>&1
    _observed_status=$?
    set -e
    if [ "${_observed_status}" -ne "${_expected_status}" ]; then
        echo "FAILED: ${_description} returned ${_observed_status}, expected ${_expected_status}!" >&2
        exit 1
    fi
}

# Usage: expect_checker_status <status> <description>
# Runs the fetch-and-parse checker with mocked network input; returns 0 only
# when its status matches the expected contract.
expect_checker_status() {
    local _expected_status="$1"
    local _description="$2"
    local _observed_status

    set +e
    "${CHECKER}" >/dev/null 2>&1
    _observed_status=$?
    set -e
    if [ "${_observed_status}" -ne "${_expected_status}" ]; then
        echo "FAILED: ${_description} returned ${_observed_status}, expected ${_expected_status}!" >&2
        exit 1
    fi
}

_fixture="${TEST_TMP_DIR}/fixture.xml"
readonly _fixture
TEST_COMPRESSED_FIXTURE="${TEST_TMP_DIR}/fixture.xml.bz2"
readonly TEST_COMPRESSED_FIXTURE
TEST_EFFECTIVE_URL="${TEST_OVAL_URL}"
export TEST_COMPRESSED_FIXTURE TEST_EFFECTIVE_URL

write_fixture "${_fixture}" Critical USN-9173-1 6.8.0-151.151
python3 "${PARSER}" "${_fixture}" 6.8.0-151.151 >/dev/null
bzip2 --compress --stdout -- "${_fixture}" > "${TEST_COMPRESSED_FIXTURE}"
expect_checker_status 0 "matching reviewed advisory floor"

TEST_EFFECTIVE_URL="https://unexpected.example/noble-usn.oval.xml.bz2"
export TEST_EFFECTIVE_URL
expect_checker_status 2 "unexpected OVAL redirect destination"
TEST_EFFECTIVE_URL="${TEST_OVAL_URL}"
export TEST_EFFECTIVE_URL

write_fixture "${_fixture}" Critical USN-9999-1 6.8.0-155.155
expect_parser_status 1 6.8.0-151.151 \
    "newer Critical Noble GA linux advisory"
bzip2 --compress --stdout -- "${_fixture}" > "${TEST_COMPRESSED_FIXTURE}"
expect_checker_status 1 "newer Critical advisory through fetch wrapper"

write_fixture "${_fixture}" High USN-9999-1 6.8.0-155.155
expect_parser_status 2 6.8.0-151.151 \
    "fixture without a Critical Noble GA linux record"

write_fixture "${_fixture}" Critical USN-9999-1 6.11.0-1.1
expect_parser_status 2 6.8.0-151.151 "another kernel stream"

echo "PASSED Ubuntu Noble GA kernel advisory parser tests!"
