#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR
REPO_ROOT="$(realpath "${SCRIPT_DIR}/../..")"
readonly REPO_ROOT
readonly SENTINEL="${REPO_ROOT}/security/build_amd_devcloud_dkms_on_noble_ga.sh"

# shellcheck source=../../setup/amd_devcloud/lib/amd_devcloud_vars.sh
. "${REPO_ROOT}/setup/amd_devcloud/lib/amd_devcloud_vars.sh"

_plan_output="$(${SENTINEL} --show-plan-only)"
for _required_text in \
    "${AMD_DEVCLOUD_AMDGPU_REPOSITORY_LINE}" \
    "${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE}=" \
    "${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE_VERSION}" \
    "linux-headers-generic dependency" \
    "No package, repository, header, DKMS, or module state was changed"; do
    if [[ ${_plan_output} != *"${_required_text}"* ]]; then
        echo "FAILED: DKMS sentinel plan omitted '${_required_text}'!" >&2
        exit 1
    fi
done

if GITHUB_ACTIONS="" RUNNER_OS="" "${SENTINEL}" >/dev/null 2>&1; then
    echo "FAILED: live DKMS sentinel accepted a non-GitHub environment!" >&2
    exit 1
fi
if "${SENTINEL}" --unexpected >/dev/null 2>&1; then
    echo "FAILED: DKMS sentinel accepted an unknown option!" >&2
    exit 1
fi

echo "PASSED AMD DevCloud DKMS sentinel plan tests!"
