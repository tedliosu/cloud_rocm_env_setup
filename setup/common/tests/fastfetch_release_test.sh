#!/bin/bash

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=../../azure/lib/azure_vars.sh
. "../../azure/lib/azure_vars.sh"
# shellcheck source=../lib/util_funcs.sh
. "../lib/util_funcs.sh"

TEST_TMP_DIR="$(mktemp --directory)"
readonly TEST_TMP_DIR
export TMPDIR="${TEST_TMP_DIR}"
trap 'rm --recursive --force -- "${TEST_TMP_DIR}"' EXIT
readonly TEST_EVENTS="${TEST_TMP_DIR}/events"
readonly TEST_RELEASE_URL="https://github.com/fastfetch-cli/fastfetch/releases/download/${FASTFETCH_PIN_VER}/${FASTFETCH_DEB_FILENAME}"
# A controlled URL fixture with the observed origin and an opaque asset path.
readonly TEST_ASSET_URL="https://release-assets.githubusercontent.com/example-asset"
readonly TEST_PAYLOAD="fastfetch test package"

curl() {
    if [ "$#" -ne 14 ] ||
        [ "${*:1:9}" != "--disable --silent --show-error --globoff --fail --proto =https --max-time 30" ]; then
        echo "unexpected curl options" >> "${TEST_EVENTS}"
        return 64
    fi
    shift 9
    case "$5" in
        "${TEST_RELEASE_URL}")
            printf '%s\n' release >> "${TEST_EVENTS}"
            [ "$1 $2 $3 $4" = "--output /dev/null --write-out %{http_code} %{redirect_url}" ] ||
                return 64
            if [ "${TEST_CASE}" = bad-origin ]; then
                printf '%s' '302 https://release-assets.githubusercontent.com.example.invalid/asset'
            else
                printf '302 %s' "${TEST_ASSET_URL}"
            fi
            ;;
        "${TEST_ASSET_URL}")
            printf '%s\n' asset >> "${TEST_EVENTS}"
            [ "$1 $3 $4" = "--output --write-out %{http_code}" ] &&
                [[ "$2" == "${TEST_TMP_DIR}"/fastfetch-release.*/"${FASTFETCH_DEB_FILENAME}" ]] ||
                return 64
            printf '%s' "${TEST_PAYLOAD}" > "$2"
            if [ "${TEST_CASE}" = second-redirect ]; then
                printf '302'
            else
                printf '200'
            fi
            ;;
        *)
            echo "unexpected URL" >> "${TEST_EVENTS}"
            return 64
            ;;
    esac
}

sudo() {
    if [ "$#" -eq 4 ] && [ "$1 $2 $3" = "--set-home dpkg --install" ] &&
        [[ "$4" == "${TEST_TMP_DIR}"/fastfetch-release.*/"${FASTFETCH_DEB_FILENAME}" ]] &&
        [ "$(<"$4")" = "${TEST_PAYLOAD}" ]; then
        printf '%s\n' install >> "${TEST_EVENTS}"
        return 42
    fi
    echo "unexpected sudo call" >> "${TEST_EVENTS}"
    return 64
}

# Usage: expect_stop <case> <digest> <diagnostic fragment> <expected calls>
expect_stop() {
    local TEST_CASE="$1"
    local _output
    : > "${TEST_EVENTS}"
    if _output="$(ensure_github_fastfetch "${FASTFETCH_PIN_VER}" \
        "${FASTFETCH_DEB_FILENAME}" "$2" "${TEST_TMP_DIR}" 2>&1)"; then
        echo "FAILED: fastfetch setup reported success for ${TEST_CASE}!" >&2
        exit 1
    fi
    if [[ "${_output}" != *"$3"* ]] || [ "$(<"${TEST_EVENTS}")" != "$4" ]; then
        echo "FAILED: unexpected fastfetch behavior for ${TEST_CASE}!" >&2
        printf '%s\n' "${_output}" "$(<"${TEST_EVENTS}")" >&2
        exit 1
    fi
    if [ -e "${TEST_TMP_DIR}/.config" ] ||
        compgen -G "${TEST_TMP_DIR}/fastfetch-release.*" >/dev/null; then
        echo "FAILED: fastfetch left configuration or temporary download files for ${TEST_CASE}!" >&2
        exit 1
    fi
}

expect_stop bad-origin "${FASTFETCH_DEB_SHA256}" "reviewed GitHub asset origin" release
expect_stop second-redirect "${FASTFETCH_DEB_SHA256}" "directly from the reviewed asset origin" $'release\nasset'
expect_stop digest-mismatch "${FASTFETCH_DEB_SHA256}" "digest differs" $'release\nasset'

# The known bytes pass the real digest check. A failed install must still stop
# setup before any local fastfetch configuration is generated.
_fixture_sha256="$(printf '%s' "${TEST_PAYLOAD}" | sha256sum)"
expect_stop install-failure "${_fixture_sha256%% *}" "" $'release\nasset\ninstall'
echo "PASSED fastfetch release download and installation gate tests!"
