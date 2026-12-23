#!/bin/bash

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=../lib/shared_vars.sh
. "../lib/shared_vars.sh"
# shellcheck source=../lib/util_funcs.sh
. "../lib/util_funcs.sh"

TEST_DIR="$(mktemp --directory)"
readonly TEST_DIR
export TMPDIR="${TEST_DIR}"
export TEST_EVENTS="${TEST_DIR}/events"
trap 'rm --recursive --force -- "${TEST_DIR}"' EXIT
readonly TEST_VENV="${TEST_DIR}/env"
readonly TEST_WHEEL="${PIP_BOOTSTRAP_WHEEL_URL##*/}"

curl() {
    echo download >> "${TEST_EVENTS}"
    [ "$#" -eq 13 ] &&
        [ "${*:1:9}" = "--disable --silent --show-error --fail --proto =https --max-time 30 --output" ] &&
        [ "${11} ${12}" = "--write-out %{http_code}" ] &&
        [[ "${10}" == "${TEST_DIR}"/pip-bootstrap.*/"${TEST_WHEEL}" ]] &&
        [[ "${13}" == https://files.pythonhosted.org/packages/*/pip-*-py3-none-any.whl ]] &&
        [ "${13}" = "${PIP_BOOTSTRAP_WHEEL_URL}" ] || return 64
    printf '%s' "test wheel bytes" > "${10}"
    printf '%s' "${TEST_HTTP_STATUS}"
}

virtualenv() {
    [ "$#" -eq 3 ] && [ "$*" = "--no-download --no-periodic-update ${TEST_VENV}" ] || return 64
    echo seed >> "${TEST_EVENTS}"
    mkdir --parents "$3/bin"
    cat > "$3/bin/python" <<'PYTHON_DOUBLE'
#!/bin/bash
set -euo pipefail
[ "${PIP_CONFIG_FILE:-}" = /dev/null ]
[ "$#" -eq 10 ]
[ "${*:1:9}" = "-I -m pip --isolated --disable-pip-version-check install --no-index --no-cache-dir --force-reinstall" ]
[ -f "${10}" ]
echo offline-install >> "${TEST_EVENTS}"
PYTHON_DOUBLE
    chmod +x "$3/bin/python"
}

TEST_HTTP_STATUS=302
: > "${TEST_EVENTS}"
if _output="$(create_virtualenv_with_verified_pip "${TEST_VENV}" 2>&1)" ||
    [[ "${_output}" != *"without redirects"* ]] || [ "$(<"${TEST_EVENTS}")" != download ]; then
    echo "FAILED: the pip bootstrap did not reject a redirect before creating a virtualenv!" >&2
    exit 1
fi

TEST_HTTP_STATUS=200
: > "${TEST_EVENTS}"
if _output="$(create_virtualenv_with_verified_pip "${TEST_VENV}" 2>&1)" ||
    [[ "${_output}" != *"digest differs"* ]] || [ "$(<"${TEST_EVENTS}")" != download ]; then
    echo "FAILED: the pip bootstrap did not reject changed wheel bytes before creating a virtualenv!" >&2
    exit 1
fi

# Model a verified wheel to exercise the virtualenv and offline install boundary.
sha256sum() {
    [ "$*" = "--check --status" ] || return 64
    local _sha _file
    read -r _sha _file && [[ "${_sha}" =~ ^[a-f0-9]{64}$ ]] &&
        [ "${_sha}" = "${PIP_BOOTSTRAP_WHEEL_SHA256}" ] &&
        [ "${_file}" = "${TEST_WHEEL}" ] && [ "$(<"${_file}")" = "test wheel bytes" ]
}

: > "${TEST_EVENTS}"
create_virtualenv_with_verified_pip "${TEST_VENV}"
if [ "$(<"${TEST_EVENTS}")" != $'download\nseed\noffline-install' ] ||
    compgen -G "${TEST_DIR}/pip-bootstrap.*" >/dev/null; then
    echo "FAILED: unexpected pip bootstrap command order or leftover wheel files!" >&2
    exit 1
fi

echo "PASSED verified offline pip bootstrap tests!"
