#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR
REPO_ROOT="$(realpath "${SCRIPT_DIR}/..")"
readonly REPO_ROOT
readonly OVAL_URL="https://security-metadata.canonical.com/oval/com.ubuntu.noble.usn.oval.xml.bz2"

# shellcheck source=../setup/amd_devcloud/lib/amd_devcloud_vars.sh
. "${REPO_ROOT}/setup/amd_devcloud/lib/amd_devcloud_vars.sh"

for _required_command in bzip2 curl mktemp python3 rm; do
    if ! command -v "${_required_command}" >/dev/null 2>&1; then
        echo "ERROR: Noble GA kernel advisory check requires '${_required_command}'!" >&2
        exit 2
    fi
done

_temp_dir="$(mktemp --directory --tmpdir noble-ga-kernel-oval.XXXXXX)"
readonly _temp_dir
_compressed_path="${_temp_dir}/noble-usn.oval.xml.bz2"
readonly _compressed_path
_oval_path="${_temp_dir}/noble-usn.oval.xml"
readonly _oval_path
trap 'rm --recursive --force -- "${_temp_dir}"' EXIT

if ! _effective_url="$(curl --fail --silent --show-error --location \
    --proto '=https' --proto-redir '=https' \
    --output "${_compressed_path}" --write-out '%{url_effective}' \
    "${OVAL_URL}")"; then
    echo "ERROR: unable to fetch Canonical's Noble USN OVAL feed!" >&2
    exit 2
fi
if [ "${_effective_url}" != "${OVAL_URL}" ]; then
    echo "ERROR: Canonical Noble USN OVAL download redirected unexpectedly!" >&2
    echo "    Expected: ${OVAL_URL}" >&2
    echo "    Effective: ${_effective_url}" >&2
    exit 2
fi
if [ ! -s "${_compressed_path}" ] ||
    ! bzip2 --test -- "${_compressed_path}"; then
    echo "ERROR: Canonical Noble USN OVAL download is empty or invalid!" >&2
    exit 2
fi
if ! bzip2 --decompress --stdout -- "${_compressed_path}" > "${_oval_path}"; then
    echo "ERROR: unable to decompress Canonical's Noble USN OVAL feed!" >&2
    exit 2
fi

python3 "${SCRIPT_DIR}/parse_ubuntu_noble_ga_linux_oval.py" \
    "${_oval_path}" "${AMD_DEVCLOUD_MINIMUM_FIXED_KERNEL_PACKAGE_VERSION}"
