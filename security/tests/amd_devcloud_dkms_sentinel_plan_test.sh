#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR
REPO_ROOT="$(realpath "${SCRIPT_DIR}/../..")"
readonly REPO_ROOT
readonly SENTINEL="${REPO_ROOT}/security/build_amd_devcloud_dkms_on_noble_ga.sh"

# shellcheck source=../../setup/amd_devcloud/lib/amd_devcloud_vars.sh
. "${REPO_ROOT}/setup/amd_devcloud/lib/amd_devcloud_vars.sh"
# shellcheck source=../amd_devcloud_dkms_policy.sh
. "${REPO_ROOT}/security/amd_devcloud_dkms_policy.sh"

# The two APT options are separate shell words but belong to one option block.
readonly EXPECTED_SOURCE="deb [arch=amd64 signed-by=/etc/apt/keyrings/rocm.gpg] https://repo.radeon.com/amdgpu/31.60/ubuntu noble main"
if [ "${AMD_DEVCLOUD_AMDGPU_REPOSITORY_LINE}" != "${EXPECTED_SOURCE}" ]; then
    echo "FAILED: reviewed AMDGPU source line changed!" >&2
    exit 1
fi
readonly VERSION="${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE_VERSION}"
readonly POLICY_HEADER="${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE}:
  Installed: (none)
  Candidate: ${VERSION}
  Version table:"
readonly REVIEWED_ROW="        600 https://repo.radeon.com/amdgpu/31.60/ubuntu noble/main amd64 Packages"
readonly OTHER_ROW="        500 https://example.invalid/ubuntu noble/main amd64 Packages"
readonly POLICY="${POLICY_HEADER}
     ${VERSION} 600
${REVIEWED_ROW}"
verify_amd_devcloud_dkms_policy "${POLICY}"
verify_amd_devcloud_dkms_policy "${POLICY_HEADER/(none)/${VERSION}}
 *** ${VERSION} 600
${REVIEWED_ROW}
        100 /var/lib/dpkg/status"

# Usage: reject_policy <scenario> <policy>
# Returns: 0 on rejection; exits the test if the policy was accepted.
reject_policy() {
    if verify_amd_devcloud_dkms_policy "$2"; then
        echo "FAILED: DKMS policy accepted $1!" >&2
        exit 1
    fi
}

reject_policy "a different package" "${POLICY/amdgpu-dkms/other-package}"
reject_policy "a different candidate" "${POLICY/Candidate: ${VERSION}/Candidate: 1.0}"
reject_policy "a missing version stanza" "${POLICY_HEADER}"
reject_policy "a different suite" "${POLICY/noble\/main/jammy\/main}"
reject_policy "a component prefix" "${POLICY/main/main-extra}"
reject_policy "a different architecture" "${POLICY/amd64/arm64}"
reject_policy "an alternative URI" "${POLICY/repo.radeon.com/example.invalid}"
reject_policy "a truncated source" "${POLICY% Packages}"
reject_policy "a duplicate candidate stanza" "${POLICY}
     ${VERSION} 600
${REVIEWED_ROW}"
reject_policy "competing sources for the same version" "${POLICY}
${OTHER_ROW}"
reject_policy "the reviewed source on a different version" "${POLICY_HEADER}
     ${VERSION} 600
${OTHER_ROW}
     1.0 500
${REVIEWED_ROW}"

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
