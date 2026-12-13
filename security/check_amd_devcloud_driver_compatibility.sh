#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR
REPO_ROOT="$(realpath "${SCRIPT_DIR}/..")"
readonly REPO_ROOT
readonly TRUSTED_ORIGIN="https://instinct.docs.amd.com"

if [ "$#" -ne 0 ]; then
    echo "Usage: ${0##*/}" >&2
    exit 1
fi

# shellcheck source=../setup/amd_devcloud/lib/amd_devcloud_vars.sh
. "${REPO_ROOT}/setup/amd_devcloud/lib/amd_devcloud_vars.sh"

for _required_command in curl mktemp python3 rm; do
    if ! command -v "${_required_command}" >/dev/null 2>&1; then
        echo "ERROR: AMD compatibility check requires '${_required_command}'!" >&2
        exit 1
    fi
done

case ${AMD_DEVCLOUD_DRIVER_COMPATIBILITY_URL} in
    "${TRUSTED_ORIGIN}/"*) ;;
    *)
        echo "ERROR: AMD compatibility URL is outside the reviewed origin!" >&2
        exit 1
        ;;
esac

_temp_dir="$(mktemp --directory --tmpdir amd-driver-compatibility.XXXXXX)"
readonly _temp_dir
_document_path="${_temp_dir}/compatibility-matrix.html"
readonly _document_path
trap 'rm --recursive --force -- "${_temp_dir}"' EXIT

if ! _effective_url="$(curl --fail --silent --show-error --location \
    --proto '=https' --proto-redir '=https' \
    --output "${_document_path}" --write-out '%{url_effective}' \
    "${AMD_DEVCLOUD_DRIVER_COMPATIBILITY_URL}")"; then
    echo "ERROR: unable to fetch the reviewed AMD compatibility document!" >&2
    exit 1
fi
if [ "${_effective_url}" != "${AMD_DEVCLOUD_DRIVER_COMPATIBILITY_URL}" ]; then
    echo "ERROR: AMD compatibility document redirected unexpectedly!" >&2
    echo "    Expected: ${AMD_DEVCLOUD_DRIVER_COMPATIBILITY_URL}" >&2
    echo "    Effective: ${_effective_url}" >&2
    exit 1
fi
if [ ! -s "${_document_path}" ]; then
    echo "ERROR: AMD compatibility document is empty!" >&2
    exit 1
fi

python3 "${SCRIPT_DIR}/parse_amd_driver_compatibility.py" \
    "${_document_path}" \
    "${AMD_DEVCLOUD_DRIVER_COMPATIBILITY_FAMILY}" \
    "${AMD_DEVCLOUD_DRIVER_COMPATIBLE_ROCM_FAMILY}"

echo "Validated URL: ${AMD_DEVCLOUD_DRIVER_COMPATIBILITY_URL}"
