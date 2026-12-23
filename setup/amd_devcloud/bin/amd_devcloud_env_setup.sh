#!/bin/bash

set -euo pipefail

readonly SHOW_PLAN_ONLY_FLAG="--show-plan-only"
readonly PACKAGED_AMD_RAPIDS_ENV_FLAG="--packaged-amd-rapids-env-setup"
DO_PACKAGED_AMD_RAPIDS_ENV=0
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR

# Usage: usage
# Inputs: No arguments or stdin; reads $0 and the supported flag constants.
# Outputs: Writes the command synopsis to stdout; changes no state.
# Returns: Status from writing the synopsis; does not exit the caller.
usage() {
    echo "Usage: $0 [${PACKAGED_AMD_RAPIDS_ENV_FLAG}] [${SHOW_PLAN_ONLY_FLAG}] [-h|--help]"
}

while [ "$#" -gt 0 ]; do
    case $1 in
        "${PACKAGED_AMD_RAPIDS_ENV_FLAG}")
            DO_PACKAGED_AMD_RAPIDS_ENV=1
            shift
            ;;
        "${SHOW_PLAN_ONLY_FLAG}")
            export SHOW_PLAN_ONLY=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "ERROR: unknown argument '$1'!" >&2
            usage >&2
            exit 1
            ;;
    esac
done

OLD_CWDIR="$(pwd -P)" || {
    echo "ERROR: unable to resolve the initial working directory!" >&2
    exit 1
}
readonly OLD_CWDIR
cd "${SCRIPT_DIR}" || {
    echo "ERROR: unable to enter the AMD DevCloud script directory!" >&2
    exit 1
}

# shellcheck source=../lib/amd_devcloud_vars.sh
. "../lib/amd_devcloud_vars.sh"
# shellcheck source=../lib/amd_devcloud_funcs.sh
. "../lib/amd_devcloud_funcs.sh"
# shellcheck source=../../common/lib/shared_vars.sh
. "../../common/lib/shared_vars.sh"
# shellcheck source=../../common/lib/util_funcs.sh
. "../../common/lib/util_funcs.sh"

MILESTONES_DIR="$(realpath "${MILESTONES_DIR_RELPATH}")"
readonly MILESTONES_DIR
APT_PKGS_LISTS_PATH="$(realpath "${APT_ONLY_REQS_TXT_RELPATH}")"
readonly APT_PKGS_LISTS_PATH
TORCH_PYPKGS_LISTS_PATH="$(realpath "${TORCH_ONLY_REQS_TXT_RELPATH}")"
readonly TORCH_PYPKGS_LISTS_PATH
NON_TORCH_DL_PYPKGS_LISTS_PATH="$(realpath "${NON_TORCH_REQS_TXT_RELPATH}")"
readonly NON_TORCH_DL_PYPKGS_LISTS_PATH
PACKAGED_AMD_RAPIDS_PYPKGS_LIST_PATH="$(realpath "../etc/packaged_rapids_requirements.txt")"
readonly PACKAGED_AMD_RAPIDS_PYPKGS_LIST_PATH

# BEGIN "MAIN"
if [ "${SHOW_PLAN_ONLY:-0}" -eq 1 ]; then
    "${SCRIPT_DIR}/amd_devcloud_handoff_preflight.sh" "${SHOW_PLAN_ONLY_FLAG}"
else
    "${SCRIPT_DIR}/amd_devcloud_handoff_preflight.sh"
fi
ensure_basic_os_env_sanity_dont_wrap \
    "${AMD_DEVCLOUD_EXPECTED_DISTRO_NAME}" \
    "${AMD_DEVCLOUD_EXPECTED_DISTRO_VERSION}"
check_amd_devcloud_setup_admission_dont_wrap "${MILESTONES_DIR}"
if [ "${SHOW_PLAN_ONLY:-0}" -ne 1 ]; then
    mkdir --parents "${MILESTONES_DIR}"
fi
check_n_apply_ufw_base_or_warn_dont_wrap
declare -a AMD_DEVCLOUD_SYSTEM_UPGRADE_ARGUMENTS=()
if [ "${SHOW_PLAN_ONLY:-0}" -eq 1 ]; then
    echo "[PLAN ONLY] Would permit new APT dependency packages only if"
    echo "[PLAN ONLY]     the running DevCloud GA kernel package is below"
    echo "[PLAN ONLY]     ${AMD_DEVCLOUD_MINIMUM_FIXED_KERNEL_PACKAGE_VERSION}."
else
    # shellcheck disable=SC2119 # The selector deliberately accepts no arguments.
    if ! _system_upgrade_option="$(
        select_amd_devcloud_system_upgrade_option_dont_wrap
    )"; then
        exit 1
    fi
    if [ -n "${_system_upgrade_option}" ]; then
        AMD_DEVCLOUD_SYSTEM_UPGRADE_ARGUMENTS+=("${_system_upgrade_option}")
    fi
fi
readonly AMD_DEVCLOUD_SYSTEM_UPGRADE_ARGUMENTS
run_stage "${MILESTONES_DIR}" "${AMD_DEVCLOUD_SYSTEM_UPGRADE_STAGE_NAME}" \
    "${AMD_DEVCLOUD_SYSTEM_UPGRADE_ARGUMENTS[@]}"
run_stage "${MILESTONES_DIR}" "${AMD_DEVCLOUD_TMUX_STAGE_NAME}"
reboot_with_ack_dont_wrap \
    "${MILESTONES_DIR}" "${AMD_DEVCLOUD_SYSTEM_UPGRADE_REBOOT_NAME}"
# shellcheck disable=SC2119 # The verifier deliberately accepts no arguments.
verify_amd_devcloud_kernel_security_floor_dont_wrap
run_stage "${MILESTONES_DIR}" \
    "${AMD_DEVCLOUD_REPOSITORY_BOOTSTRAP_STAGE_NAME}"
ensure_amd_devcloud_repository_bootstrap_hold_dont_wrap
run_stage "${MILESTONES_DIR}" "${AMD_DEVCLOUD_DRIVER_STAGE_NAME}"
reboot_with_ack_dont_wrap \
    "${MILESTONES_DIR}" "${AMD_DEVCLOUD_DRIVER_REBOOT_NAME}"
# shellcheck disable=SC2119 # The verifier deliberately accepts no arguments.
verify_amd_devcloud_post_driver_state_dont_wrap
run_stage "${MILESTONES_DIR}" "${AMD_DEVCLOUD_ROCM_USERLAND_STAGE_NAME}"
ensure_amd_devcloud_rocm_path_profile_dont_wrap "${CURR_HOME_DIR}"
# shellcheck disable=SC2119 # The reporter deliberately accepts no arguments.
print_amd_devcloud_rocm_paths_dont_wrap
run_stage "${MILESTONES_DIR}" ensure_pinned_cmake \
    "${AMD_DEVCLOUD_EXPECTED_DISTRO_CODENAME}" "${CMAKE_APT_PIN_VER}"
if (( DO_PACKAGED_AMD_RAPIDS_ENV )); then
    run_stage "${MILESTONES_DIR}" ensure_oneapi_tbb_libs "${ONEAPI_TBB_PIN_VER}"
fi
run_stage "${MILESTONES_DIR}" ensure_apt_with_custom_conf \
    "${CURR_HOME_DIR}" "${APT_PKGS_LISTS_PATH}"
run_stage "${MILESTONES_DIR}" ensure_base_dl_virtualenv \
    "${DEEP_LEARN_VIRTENV_DIR}" \
    "${AMD_DEVCLOUD_PYTORCH_ROCM_WHEEL_VERSION}" \
    "${TORCH_PYPKGS_LISTS_PATH}" \
    "${NON_TORCH_DL_PYPKGS_LISTS_PATH}" "${TORCHCODEC_PIN_VER}"
if (( DO_PACKAGED_AMD_RAPIDS_ENV )); then
    run_stage "${MILESTONES_DIR}" \
        "${AMD_DEVCLOUD_PACKAGED_RAPIDS_STAGE_NAME}" \
        "${PACKAGED_AMD_RAPIDS_VIRTENV_DIR}" \
        "${PACKAGED_AMD_RAPIDS_PYPKGS_LIST_PATH}"
fi

if [ "${SHOW_PLAN_ONLY:-0}" -eq 1 ]; then
    if (( DO_PACKAGED_AMD_RAPIDS_ENV )); then
        echo "[PLAN ONLY] Would complete the DevCloud common minimum baseline"
        echo "[PLAN ONLY]     and optional packaged AMD RAPIDS environment setup."
    else
        echo "[PLAN ONLY] Would complete the DevCloud common minimum baseline setup."
    fi
else
    if (( DO_PACKAGED_AMD_RAPIDS_ENV )); then
        echo "DevCloud common minimum baseline and optional packaged AMD RAPIDS"
        echo "environment setup stages completed."
    else
        echo "DevCloud common minimum baseline setup stages completed."
    fi
fi

cd "${OLD_CWDIR}" || {
    echo "ERROR: unable to return to the initial working directory!" >&2
    exit 1
}
