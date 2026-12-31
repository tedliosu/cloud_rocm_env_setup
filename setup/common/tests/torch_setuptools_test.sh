#!/bin/bash

set -euo pipefail

cd "$(dirname -- "${BASH_SOURCE[0]}")"
# shellcheck source=../lib/shared_vars.sh
. "../lib/shared_vars.sh"
# shellcheck source=../lib/util_funcs.sh
. "../lib/util_funcs.sh"

TEST_DIR="$(mktemp --directory)"
readonly TEST_DIR
trap 'rm --recursive --force -- "${TEST_DIR}"' EXIT
readonly TEST_VENV="${TEST_DIR}/env"
readonly TEST_STAGE="${TEST_DIR}/ensure_base_dl_virtualenv.done"
readonly TEST_LOG="${TEST_DIR}/calls"
export TEST_LOG
export TEST_CONSTRAINTS="${PYTHON_SECURITY_CONSTRAINTS_PATH}"
readonly -a TEST_ARGS=("${TEST_DIR}" ensure_base_dl_virtualenv "${TEST_VENV}" \
    7.2 torch.txt other.txt "${TORCHCODEC_PIN_VER}")

create_virtualenv_with_verified_pip() {
    mkdir --parents "$1/bin"
    printf '%s\n' 'deactivate() { :; }' > "$1/bin/activate"
    cat > "$1/bin/python" <<'PYTHON_DOUBLE'
#!/bin/bash
set -euo pipefail
[ "$PIP_CONFIG_FILE" = /dev/null ]
[ "$#" -eq 12 ]
[ "${*:1:7}" = "-I -m pip --isolated --disable-pip-version-check install --only-binary=:all:" ]
[ "${*:8:2}" = "--index-url https://pypi.org/simple/" ]
[ "${10}" = "--constraint" ] && [ "${11}" = "$TEST_CONSTRAINTS" ] || exit 64
[ "${12}" = 'setuptools<82' ]
grep --fixed-strings --line-regexp --quiet 'setuptools>=78.1.1' "$TEST_CONSTRAINTS"
echo setuptools >> "$TEST_LOG"
exit "${TEST_SELECTION_STATUS}"
PYTHON_DOUBLE
    chmod +x "$1/bin/python"
}

pip() {
    [ "$1" = install ] && [ "$2" = --constraint ] && [ "$3" = "$TEST_CONSTRAINTS" ] &&
        [ "$4" = --build-constraint ] && [ "$5" = "$3" ] || return 64
    printf '%s\n' "${*:6}" >> "${TEST_LOG}"
}

export TEST_SELECTION_STATUS=1
set +e
(
    set -e
    run_stage "${TEST_ARGS[@]}"
) >/dev/null 2>&1
_status="$?"
set -e
if [ "${_status}" -ne 1 ] || [ -e "${TEST_STAGE}" ] || [ "$(<"${TEST_LOG}")" != setuptools ]; then
    echo "FAILED: a failed setuptools selection reached the ROCm index or completed the stage!" >&2
    exit 1
fi

# Preserve the failed fixture while testing a fresh successful build.
mv -- "${TEST_VENV}" "${TEST_DIR}/failed-env"
export TEST_SELECTION_STATUS=0
: > "${TEST_LOG}"
run_stage "${TEST_ARGS[@]}" >/dev/null
_expected_calls=$'setuptools\n--requirement torch.txt --index-url https://download.pytorch.org/whl/rocm7.2\n'
_expected_calls+="torchcodec==${TORCHCODEC_PIN_VER} --index-url=https://download.pytorch.org/whl/cpu"
_expected_calls+=$'\n--requirement other.txt'
[ "$(<"${TEST_LOG}")" = "${_expected_calls}" ]
[ -f "${TEST_STAGE}" ]

: > "${TEST_LOG}"
run_stage "${TEST_ARGS[@]}" >/dev/null
[ ! -s "${TEST_LOG}" ]

echo "PASSED PyPI setuptools selection and Torch stage tests!"
