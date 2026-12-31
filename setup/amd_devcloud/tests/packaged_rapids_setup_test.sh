#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR
TEST_TMP_DIR="$(mktemp --directory)"
readonly TEST_TMP_DIR
export TMPDIR="${TEST_TMP_DIR}"
TEST_BIN_DIR="${TEST_TMP_DIR}/bin"
readonly TEST_BIN_DIR
TEST_ENV_DIR="${TEST_TMP_DIR}/packaged_amd_rapids_pyenv"
readonly TEST_ENV_DIR
TEST_REQUIREMENTS="${TEST_TMP_DIR}/requirements.txt"
readonly TEST_REQUIREMENTS
PROJECT_REQUIREMENTS="$(realpath \
    "${SCRIPT_DIR}/../etc/packaged_rapids_requirements.txt")"
readonly PROJECT_REQUIREMENTS
COMMON_GPU_REQUIREMENTS="$(realpath \
    "${SCRIPT_DIR}/../../common/etc/gpu_arr_non_cupy_requirements.txt")"
readonly COMMON_GPU_REQUIREMENTS
TEST_CALL_LOG="${TEST_TMP_DIR}/calls.log"
readonly TEST_CALL_LOG

cleanup() {
    rm --recursive --force -- "${TEST_TMP_DIR}"
}
trap cleanup EXIT

mkdir "${TEST_BIN_DIR}"
touch "${TEST_REQUIREMENTS}"
export TEST_CALL_LOG

grep --fixed-strings --line-regexp --quiet -- \
    '--index-url https://pypi.org/simple/' \
    "${PROJECT_REQUIREMENTS}"
if grep --quiet -- '--extra-index-url' "${PROJECT_REQUIREMENTS}"; then
    echo "FAILED: packaged AMD RAPIDS manifest enables a competing package index!" >&2
    exit 1
fi
grep --fixed-strings --line-regexp --quiet -- \
    '-r ../../common/etc/gpu_arr_non_cupy_requirements.txt' \
    "${PROJECT_REQUIREMENTS}"
grep --fixed-strings --line-regexp --quiet \
    'scikit-learn[examples]>=1.8,<1.9' "${COMMON_GPU_REQUIREMENTS}"

# Preserve these expressions for the generated command doubles.
# shellcheck disable=SC2016
printf '%s\n' \
    '#!/bin/bash' \
    'set -euo pipefail' \
    'printf "%s\n" "${TEST_PYTHON_VERSION}"' \
    > "${TEST_BIN_DIR}/python3"
# shellcheck disable=SC2016
printf '%s\n' \
    '#!/bin/bash' \
    'set -euo pipefail' \
    'mkdir --parents "${1}/bin"' \
    'printf "%s\n" "# Test activation fixture." > "${1}/bin/activate"' \
    'printf "verified-pip-venv|%s\n" "${1}" >> "${TEST_CALL_LOG}"' \
    > "${TEST_BIN_DIR}/create_virtualenv_with_verified_pip"
# shellcheck disable=SC2016
printf '%s\n' \
    '#!/bin/bash' \
    'set -euo pipefail' \
    'if [ "${1:-}" = "install" ]; then' \
    '    [ "$#" -eq 9 ] && [ "$2" = --constraint ] && [ -f "$3" ] &&' \
    '        [ "$4" = --build-constraint ] && [ "$5" = "$3" ] &&' \
    '        [ "$6" = --requirement ] && [ -f "$8" ] && [ -f "$9" ] || exit 1' \
    'fi' \
    'printf "pip" >> "${TEST_CALL_LOG}"' \
    'printf "|%s" "$@" >> "${TEST_CALL_LOG}"' \
    'printf "\n" >> "${TEST_CALL_LOG}"' \
    > "${TEST_BIN_DIR}/pip"
chmod +x "${TEST_BIN_DIR}/python3" "${TEST_BIN_DIR}/create_virtualenv_with_verified_pip" \
    "${TEST_BIN_DIR}/pip"
export PATH="${TEST_BIN_DIR}:${PATH}"

# shellcheck source=../lib/amd_devcloud_vars.sh
. "${SCRIPT_DIR}/../lib/amd_devcloud_vars.sh"
# shellcheck source=../../common/lib/shared_vars.sh
. "${SCRIPT_DIR}/../../common/lib/shared_vars.sh"
# shellcheck source=../lib/amd_devcloud_funcs.sh
. "${SCRIPT_DIR}/../lib/amd_devcloud_funcs.sh"

export TEST_PYTHON_VERSION="${AMD_DEVCLOUD_PACKAGED_RAPIDS_PYTHON_VERSION}"
_python_tag="cp${TEST_PYTHON_VERSION//./}"
for _wheel_url in "${AMD_DEVCLOUD_CUPY_WHEEL_URL}" "${AMD_DEVCLOUD_HIPCIM_WHEEL_URL}"; do
    if [[ "${_wheel_url##*/}" != *"-${_python_tag}-${_python_tag}-"*.whl ]]; then
        echo "FAILED: pinned AMD wheel does not match the required Python ABI!" >&2
        exit 1
    fi
done

guarded_rm_rf() {
    [ "$#" -eq 1 ] && [ "$1" = "${TEST_ENV_DIR}" ] || return 1
    rm --recursive --force -- "$1"
}

(
    _amd_devcloud_fetch_verified_wheel() {
        case "$1 $2" in
            "${AMD_DEVCLOUD_CUPY_WHEEL_URL} ${AMD_DEVCLOUD_CUPY_WHEEL_SHA256}") ;;
            "${AMD_DEVCLOUD_HIPCIM_WHEEL_URL} ${AMD_DEVCLOUD_HIPCIM_WHEEL_SHA256}")
                if [ "${TEST_REJECT_HIPCIM:-0}" -eq 1 ]; then
                    return 1
                fi
                ;;
            *) return 64 ;;
        esac
        printf 'wheel|%s\n' "$3/${1##*/}" >> "${TEST_CALL_LOG}"
        touch "$3/${1##*/}"
    }

    install_amd_devcloud_packaged_rapids_environment \
        "${TEST_ENV_DIR}" "${TEST_REQUIREMENTS}" >/dev/null

    mapfile -t _calls < "${TEST_CALL_LOG}"
    _cupy_wheel="${_calls[0]#wheel|}"
    _hipcim_wheel="${_calls[1]#wheel|}"
    _expected_calls="wheel|${_cupy_wheel}"$'\n'"wheel|${_hipcim_wheel}"$'\n'
    _expected_calls+="verified-pip-venv|${TEST_ENV_DIR}"$'\n'
    _expected_calls+="pip|install|--constraint|${PYTHON_SECURITY_CONSTRAINTS_PATH}"
    _expected_calls+="|--build-constraint|${PYTHON_SECURITY_CONSTRAINTS_PATH}"
    _expected_calls+="|--requirement|${TEST_REQUIREMENTS}|${_cupy_wheel}|${_hipcim_wheel}"$'\n'"pip|check"
    if [[ "${_cupy_wheel}" != "${TEST_TMP_DIR}"/amd-devcloud-wheels.*/"${AMD_DEVCLOUD_CUPY_WHEEL_URL##*/}" ||
        "${_hipcim_wheel}" != "${_cupy_wheel%/*}/${AMD_DEVCLOUD_HIPCIM_WHEEL_URL##*/}" ]] ||
        [ "$(<"${TEST_CALL_LOG}")" != "${_expected_calls}" ] ||
        [ -e "${_cupy_wheel%/*}" ]; then
        echo "FAILED: the packaged stage did not resolve the verified local wheels in one pip install!" >&2
        exit 1
    fi

    touch "${TEST_ENV_DIR}/preserve-this-env"
    : > "${TEST_CALL_LOG}"
    if TEST_REJECT_HIPCIM=1 install_amd_devcloud_packaged_rapids_environment \
        "${TEST_ENV_DIR}" "${TEST_REQUIREMENTS}" >/dev/null ||
        [ ! -f "${TEST_ENV_DIR}/preserve-this-env" ] ||
        [ "$(wc -l < "${TEST_CALL_LOG}")" -ne 1 ] ||
        compgen -G "${TEST_TMP_DIR}/amd-devcloud-wheels.*" >/dev/null; then
        echo "FAILED: second wheel failure did not preserve the existing environment!" >&2
        exit 1
    fi
)

curl() {
    [ "$#" -eq 15 ] &&
        [ "${*:1:9}" = "--disable --silent --show-error --fail --proto =https --connect-timeout 15 --max-time" ] &&
        [ "${10} ${11}" = "180 --output" ] &&
        [ "${13} ${14}" = "--write-out %{http_code}" ] &&
        [ "${15}" = "${AMD_DEVCLOUD_CUPY_WHEEL_URL}" ] || return 64
    printf '%s' "${TEST_WHEEL_BYTES}" > "${12}"
    printf '%s' "${TEST_HTTP_STATUS}"
}

TEST_WHEEL_BYTES="local AMD wheel test fixture"
_fixture_sha256="$(printf '%s' "${TEST_WHEEL_BYTES}" | sha256sum)"
TEST_HTTP_STATUS=302
if _output="$(_amd_devcloud_fetch_verified_wheel "${AMD_DEVCLOUD_CUPY_WHEEL_URL}" \
    "${_fixture_sha256%% *}" "${TEST_TMP_DIR}" 2>&1)" || [[ "${_output}" != *"without redirects"* ]]; then
    echo "FAILED: AMD wheel verification did not reject redirect status!" >&2
    exit 1
fi
TEST_HTTP_STATUS=200
if _output="$(_amd_devcloud_fetch_verified_wheel "${AMD_DEVCLOUD_CUPY_WHEEL_URL}" \
    "${AMD_DEVCLOUD_CUPY_WHEEL_SHA256}" "${TEST_TMP_DIR}" 2>&1)" || [[ "${_output}" != *"digest differs"* ]]; then
    echo "FAILED: AMD wheel verification did not reject changed bytes!" >&2
    exit 1
fi
_amd_devcloud_fetch_verified_wheel "${AMD_DEVCLOUD_CUPY_WHEEL_URL}" \
    "${_fixture_sha256%% *}" "${TEST_TMP_DIR}"

TEST_PYTHON_VERSION="0.0"
export TEST_PYTHON_VERSION
if install_amd_devcloud_packaged_rapids_environment \
    "${TEST_TMP_DIR}/wrong_python" "${TEST_REQUIREMENTS}" >/dev/null 2>&1; then
    echo "FAILED: packaged AMD RAPIDS setup accepted the wrong Python version!" >&2
    exit 1
fi
[ ! -e "${TEST_TMP_DIR}/wrong_python" ]

echo "PASSED AMD DevCloud packaged RAPIDS setup tests!"
