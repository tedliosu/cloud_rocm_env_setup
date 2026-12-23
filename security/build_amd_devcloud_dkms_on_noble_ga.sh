#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR
REPO_ROOT="$(realpath "${SCRIPT_DIR}/..")"
readonly REPO_ROOT

# shellcheck source=../setup/amd_devcloud/lib/amd_devcloud_vars.sh
. "${REPO_ROOT}/setup/amd_devcloud/lib/amd_devcloud_vars.sh"

_show_plan_only=0
if [ "$#" -eq 1 ] && [ "$1" = "--show-plan-only" ]; then
    _show_plan_only=1
elif [ "$#" -ne 0 ]; then
    echo "Usage: ${0##*/} [--show-plan-only]" >&2
    exit 1
fi

if [ "${_show_plan_only}" -eq 1 ]; then
    echo "[PLAN ONLY] Would require an ephemeral GitHub-hosted Ubuntu 24.04"
    echo "[PLAN ONLY]     x86-64 runner."
    echo "[PLAN ONLY] Would reverify and locally retain the exact AMD"
    echo "[PLAN ONLY]     repository-bootstrap artifact."
    echo "[PLAN ONLY] Would install its signing key and repository configuration,"
    echo "[PLAN ONLY]     then replace only amdgpu.list with:"
    echo "[PLAN ONLY]     ${AMD_DEVCLOUD_AMDGPU_REPOSITORY_LINE}"
    echo "[PLAN ONLY] Would require signed APT metadata to select exactly:"
    echo "[PLAN ONLY]     ${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE}="
    echo "[PLAN ONLY]         ${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE_VERSION}"
    echo "[PLAN ONLY] Would resolve and install the current Noble GA"
    echo "[PLAN ONLY]     linux-headers-generic dependency."
    echo "[PLAN ONLY] Would preserve and report the runner's kernel image/header"
    echo "[PLAN ONLY]     state without using it to select the build target."
    echo "[PLAN ONLY] Would download and inspect the exact DKMS package without"
    echo "[PLAN ONLY]     invoking its automatic package post-install hooks."
    echo "[PLAN ONLY] Would explicitly build its source for only the resolved"
    echo "[PLAN ONLY]     Noble GA headers in isolated DKMS and install trees."
    echo "[PLAN ONLY] Would not install or load the resulting module."
    echo "[PLAN ONLY] No package, repository, header, DKMS, or module state was changed."
    exit 0
fi

if [ "${GITHUB_ACTIONS:-}" != "true" ] || [ "${RUNNER_OS:-}" != "Linux" ]; then
    echo "ERROR: AMDGPU header-build sentinel is restricted to an ephemeral" >&2
    echo "    GitHub Linux runner!" >&2
    exit 1
fi
if [ "$(dpkg --print-architecture)" != "amd64" ]; then
    echo "ERROR: AMDGPU header-build sentinel requires an amd64 runner!" >&2
    exit 1
fi
if [ ! -r /etc/os-release ]; then
    echo "ERROR: unable to inspect the runner operating system!" >&2
    exit 1
fi
# shellcheck disable=SC1091 # The runner-owned identity file has no repository path.
. /etc/os-release
if [ "${ID:-}" != "ubuntu" ] || [ "${VERSION_ID:-}" != "24.04" ] ||
    [ "${VERSION_CODENAME:-}" != "noble" ]; then
    echo "ERROR: AMDGPU header-build sentinel requires Ubuntu 24.04 Noble!" >&2
    exit 1
fi

for _required_command in apt-cache apt-get awk cmp dpkg dpkg-deb dpkg-query \
    find install mkdir mktemp rm sudo uname; do
    if ! command -v "${_required_command}" >/dev/null 2>&1; then
        echo "ERROR: AMDGPU header-build sentinel requires '${_required_command}'!" >&2
        exit 1
    fi
done
if [ -e /sys/module/amdgpu ] || [ -e /dev/kfd ]; then
    echo "ERROR: runner unexpectedly has a loaded AMDGPU module or KFD device!" >&2
    exit 1
fi
if ! sudo --non-interactive true; then
    echo "ERROR: runner does not provide the expected noninteractive sudo boundary!" >&2
    exit 1
fi

_temp_dir="$(mktemp --directory --tmpdir amd-dkms-noble-ga.XXXXXX)"
readonly _temp_dir
_bootstrap_path="${_temp_dir}/${AMD_DEVCLOUD_REPOSITORY_BOOTSTRAP_FILENAME}"
readonly _bootstrap_path
_amdgpu_source_path="${_temp_dir}/amdgpu.list"
readonly _amdgpu_source_path
_rocm_source_path="${_temp_dir}/rocm.list"
readonly _rocm_source_path
_package_extract_root="${_temp_dir}/package-root"
readonly _package_extract_root
_dkms_tree="${_temp_dir}/dkms"
readonly _dkms_tree
_install_tree="${_temp_dir}/modules"
readonly _install_tree
trap 'sudo --non-interactive rm --recursive --force -- "${_temp_dir}" || :' EXIT

"${SCRIPT_DIR}/check_amd_devcloud_repository_bootstrap.sh" \
    --verified-output "${_bootstrap_path}"
sudo --set-home env DEBIAN_FRONTEND="noninteractive" NEEDRESTART_MODE="a" \
    apt-get install --assume-yes -- "${_bootstrap_path}"

printf '%s\n' "${AMD_DEVCLOUD_AMDGPU_REPOSITORY_LINE}" \
    > "${_amdgpu_source_path}"
sudo --set-home install --owner=root --group=root --mode=0644 -- \
    "${_amdgpu_source_path}" "${AMD_DEVCLOUD_AMDGPU_REPOSITORY_FILE}"
printf '%s\n' "${AMD_DEVCLOUD_ROCM_REPOSITORY_LINES}" \
    > "${_rocm_source_path}"
if ! cmp --silent -- "${_amdgpu_source_path}" \
    "${AMD_DEVCLOUD_AMDGPU_REPOSITORY_FILE}" ||
    ! cmp --silent -- "${_rocm_source_path}" \
    "${AMD_DEVCLOUD_ROCM_REPOSITORY_FILE}"; then
    echo "ERROR: installed AMD APT source identity differs from the reviewed generation!" >&2
    exit 1
fi
sudo --set-home apt-get update --option=APT::Update::Error-Mode=any

_candidate_policy="$(apt-cache policy \
    "${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE}")"
_candidate_version="$(printf '%s\n' "${_candidate_policy}" |
    awk '$1 == "Candidate:" { print $2; exit }')"
if [ "${_candidate_version}" != "${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE_VERSION}" ]; then
    echo "ERROR: signed AMDGPU repository selected an unexpected DKMS candidate!" >&2
    echo "    Expected: ${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE_VERSION}" >&2
    echo "    Candidate: ${_candidate_version}" >&2
    exit 1
fi
# APT policy renders the reviewed repository as URI followed by suite/component.
read -r _ _ _driver_uri _driver_suite _driver_component \
    <<< "${AMD_DEVCLOUD_AMDGPU_REPOSITORY_LINE}"
if [[ ${_candidate_policy} != *"${_driver_uri} ${_driver_suite}/${_driver_component}"* ]]; then
    echo "ERROR: exact AMDGPU DKMS candidate is not attributed to the" >&2
    echo "    reviewed ${AMD_DEVCLOUD_DRIVER_COMPATIBILITY_FAMILY%.x} ${_driver_suite^} package source!" >&2
    exit 1
fi

mapfile -t _target_header_packages < <(
    apt-cache depends --important linux-headers-generic |
        awk '$1 == "Depends:" { print $2 }'
)
if [ "${#_target_header_packages[@]}" -ne 1 ]; then
    echo "ERROR: expected one current Noble GA generic header dependency!" >&2
    exit 1
fi
_target_header_package="${_target_header_packages[0]}"
case ${_target_header_package} in
    "linux-headers-${AMD_DEVCLOUD_EXPECTED_GA_KERNEL_RELEASE_PREFIX}"*"${AMD_DEVCLOUD_EXPECTED_GA_KERNEL_RELEASE_SUFFIX}") ;;
    *)
        echo "ERROR: resolved header is outside the Noble GA generic stream:" >&2
        echo "    ${_target_header_package}" >&2
        exit 1
        ;;
esac
_target_kernel_release="${_target_header_package#linux-headers-}"
_target_header_version="$(apt-cache policy "${_target_header_package}" |
    awk '$1 == "Candidate:" { print $2; exit }')"
if [ -z "${_target_header_version}" ] ||
    [ "${_target_header_version}" = "(none)" ]; then
    echo "ERROR: resolved Noble GA header package has no APT candidate!" >&2
    exit 1
fi

if command -v dkms >/dev/null 2>&1 && [ -n "$(dkms status)" ]; then
    echo "ERROR: runner already has DKMS module state; refusing an ambiguous" >&2
    echo "    build environment!" >&2
    exit 1
fi
sudo --set-home env DEBIAN_FRONTEND="noninteractive" NEEDRESTART_MODE="a" \
    apt-get install --assume-yes -- "${_target_header_package}"

_installed_header_state="$(dpkg-query --show \
    --showformat='${db:Status-Status}\t${Version}\n' \
    "${_target_header_package}")"
if [ "${_installed_header_state}" != \
    $'installed\t'"${_target_header_version}" ]; then
    echo "ERROR: installed Noble GA header package state is unexpected!" >&2
    echo "    ${_installed_header_state}" >&2
    exit 1
fi
_kernel_source_dir="/usr/src/${_target_header_package}"
if [ ! -d "${_kernel_source_dir}/include" ]; then
    echo "ERROR: installed Noble GA headers lack the expected include tree!" >&2
    exit 1
fi

(
    cd -- "${_temp_dir}"
    apt-get download \
        "${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE}=${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE_VERSION}"
)
mapfile -t _downloaded_packages < <(
    find "${_temp_dir}" -maxdepth 1 -type f -name 'amdgpu-dkms_*.deb' -print
)
if [ "${#_downloaded_packages[@]}" -ne 1 ]; then
    echo "ERROR: exact AMDGPU DKMS download did not produce one package!" >&2
    exit 1
fi
_downloaded_package="${_downloaded_packages[0]}"
_downloaded_package_name="$(dpkg-deb --field \
    "${_downloaded_package}" Package)"
_downloaded_package_version="$(dpkg-deb --field \
    "${_downloaded_package}" Version)"
if [ "${_downloaded_package_name}" != \
    "${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE}" ] ||
    [ "${_downloaded_package_version}" != \
    "${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE_VERSION}" ]; then
    echo "ERROR: downloaded AMDGPU DKMS package metadata is unexpected!" >&2
    exit 1
fi

_package_dependencies="$(dpkg-deb --field \
    "${_downloaded_package}" Depends)"
_package_recommends="$(dpkg-deb --field \
    "${_downloaded_package}" Recommends)"
_satisfy_inputs=("${_package_dependencies}")
if [ -n "${_package_recommends}" ]; then
    _satisfy_inputs+=("${_package_recommends}")
fi
sudo --set-home env DEBIAN_FRONTEND="noninteractive" NEEDRESTART_MODE="a" \
    apt-get satisfy --assume-yes -- "${_satisfy_inputs[@]}"
if ! command -v dkms >/dev/null 2>&1; then
    echo "ERROR: AMDGPU package dependencies did not resolve the DKMS tool!" >&2
    exit 1
fi
if [ -n "$(dkms status)" ]; then
    echo "ERROR: dependency installation introduced unexpected DKMS state!" >&2
    exit 1
fi
_installed_firmware_state="$(dpkg-query --show \
    --showformat='${db:Status-Status}\t${Version}\n' \
    "${AMD_DEVCLOUD_AMDGPU_FIRMWARE_PACKAGE}")"
if [ "${_installed_firmware_state}" != \
    $'installed\t'"${AMD_DEVCLOUD_AMDGPU_FIRMWARE_PACKAGE_VERSION}" ]; then
    echo "ERROR: APT-resolved AMDGPU firmware package state is unexpected!" >&2
    echo "    ${_installed_firmware_state}" >&2
    exit 1
fi

mkdir -- "${_package_extract_root}" "${_dkms_tree}" "${_install_tree}"
dpkg-deb --extract "${_downloaded_package}" "${_package_extract_root}"
_dkms_source_tree="${_package_extract_root}/usr/src"
_expected_module_source="${_dkms_source_tree}/amdgpu-${AMD_DEVCLOUD_AMDGPU_DKMS_MODULE_VERSION}"
if [ ! -f "${_expected_module_source}/dkms.conf" ]; then
    echo "ERROR: exact AMDGPU package lacks the expected DKMS source tree!" >&2
    exit 1
fi

sudo --non-interactive dkms add \
    --sourcetree "${_dkms_source_tree}" \
    --dkmstree "${_dkms_tree}" \
    --installtree "${_install_tree}" \
    -m amdgpu -v "${AMD_DEVCLOUD_AMDGPU_DKMS_MODULE_VERSION}"
sudo --non-interactive dkms build \
    --sourcetree "${_dkms_source_tree}" \
    --dkmstree "${_dkms_tree}" \
    --installtree "${_install_tree}" \
    --kernelsourcedir "${_kernel_source_dir}" \
    -m amdgpu -v "${AMD_DEVCLOUD_AMDGPU_DKMS_MODULE_VERSION}" \
    -k "${_target_kernel_release}/${AMD_DEVCLOUD_EXPECTED_DKMS_ARCH}"

_dkms_status="$(dkms status \
    --sourcetree "${_dkms_source_tree}" \
    --dkmstree "${_dkms_tree}" \
    --installtree "${_install_tree}" \
    "amdgpu/${AMD_DEVCLOUD_AMDGPU_DKMS_MODULE_VERSION}" \
    -k "${_target_kernel_release}/${AMD_DEVCLOUD_EXPECTED_DKMS_ARCH}")"
_expected_dkms_status="amdgpu/${AMD_DEVCLOUD_AMDGPU_DKMS_MODULE_VERSION}, "
_expected_dkms_status+="${_target_kernel_release}, "
_expected_dkms_status+="${AMD_DEVCLOUD_EXPECTED_DKMS_ARCH}: built"
if [ "${_dkms_status}" != "${_expected_dkms_status}" ]; then
    echo "ERROR: exact AMDGPU DKMS did not build for the resolved GA headers!" >&2
    echo "    Observed: ${_dkms_status}" >&2
    exit 1
fi
if [ -e /sys/module/amdgpu ] || [ -e /dev/kfd ]; then
    echo "ERROR: build-only sentinel unexpectedly gained live AMDGPU state!" >&2
    exit 1
fi

echo "PASSED build-only AMDGPU DKMS sentinel."
echo "Runner kernel: $(uname --kernel-release)"
echo "Noble GA target: ${_target_kernel_release}"
if _target_image_state="$(dpkg-query --show \
    --showformat='${db:Status-Status}\t${Version}\n' \
    "linux-image-${_target_kernel_release}" 2>/dev/null)"; then
    echo "Target image package: ${_target_image_state}"
else
    echo "Target image package: not installed"
fi
echo "AMDGPU DKMS: ${AMD_DEVCLOUD_AMDGPU_DKMS_MODULE_VERSION}"
echo "No module-load, KFD, GPU-initialization, or ROCm workload claim was made."
