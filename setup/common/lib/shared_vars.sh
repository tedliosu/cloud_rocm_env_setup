
# shellcheck shell=bash
# This file is sourced by setup and validation entry scripts; standalone
#     analysis cannot see its consumers.
# shellcheck disable=SC2034

_CURR_USERNAME="$(whoami)"
CURR_HOME_DIR="/home/${_CURR_USERNAME}"
if [ "${_CURR_USERNAME}" = "root" ]; then
    CURR_HOME_DIR="/root"
fi
if [ -d "${CURR_HOME_DIR}" ]; then
    readonly CURR_HOME_DIR
else
    echo "ERROR: expected directory '$CURR_HOME_DIR' does not exist!" >&2
    exit 1
fi
readonly DEEP_LEARN_VIRTENV_DIR="${CURR_HOME_DIR}/deep_learn_pyenv"
readonly GPU_ARR_VIRTENV_DIR="${CURR_HOME_DIR}/gpgpu_arr_pyenv"
readonly PACKAGED_AMD_RAPIDS_VIRTENV_DIR="${CURR_HOME_DIR}/packaged_amd_rapids_pyenv"
readonly CUPY_REPO_LOCAL_DIR="${CURR_HOME_DIR}/local_cupy_repo_clone"
readonly COMFYUI_REPO_LOCAL_DIR="${CURR_HOME_DIR}/local_comfyui_clone"
_PROJ_ETC_DIR_RELPATH="../../common/etc"
readonly MILESTONES_DIR_RELPATH="../state_trackers"
readonly LOGS_DIR_RELPATH="../logs"
readonly CUPY_BUILD_LOG_RELPATH="${LOGS_DIR_RELPATH}/cupy_build.log"
readonly APT_ONLY_REQS_TXT_RELPATH="${_PROJ_ETC_DIR_RELPATH}/common_apt_reqs.txt"
readonly TORCH_ONLY_REQS_TXT_RELPATH="${_PROJ_ETC_DIR_RELPATH}/torch_requirements.txt"
readonly NON_TORCH_REQS_TXT_RELPATH="${_PROJ_ETC_DIR_RELPATH}/other_ml_requirements.txt"
readonly GPU_ARR_REQS_TXT_RELPATH="${_PROJ_ETC_DIR_RELPATH}/gpu_arr_non_cupy_requirements.txt"
PYTHON_SECURITY_CONSTRAINTS_PATH="$(realpath -- "${BASH_SOURCE[0]%/*}/../etc/python_security_constraints.txt")"
readonly PYTHON_SECURITY_CONSTRAINTS_PATH
# pip resolves isolated build requirements separately from workload packages.
readonly -a PYTHON_SECURITY_CONSTRAINT_ARGS=(
    --constraint "${PYTHON_SECURITY_CONSTRAINTS_PATH}"
    --build-constraint "${PYTHON_SECURITY_CONSTRAINTS_PATH}"
)
readonly PRE_COMFYUI_PIP_FREEZE_RECS="${LOGS_DIR_RELPATH}/before_comfyui.deep_learn_pyenv.txt"
readonly POST_COMFYUI_PIP_FREEZE_RECS="${LOGS_DIR_RELPATH}/after_comfyui.deep_learn_pyenv.txt"

# Match the ROCm Torch 2.11.0 wheel's setuptools bound when selecting from
#     PyPI before the vendor install. Recheck this bound with the Torch pin.
readonly TORCH_SETUPTOOLS_REQ="setuptools<82"
readonly TORCHCODEC_PIN_VER="0.11.0"
readonly COMFYUI_UPSTREAM_COMMIT="acd718598eca0b944a1a7a82072a9dec40d3d4f7" # v0.19.0
readonly CUPY_UPSTREAM_COMMIT="2c7c8a5d8b85fbc676012f5f03f05dd18d6469db" # v14.1.1
# Review both lists against .gitmodules when updating the CuPy commit.
readonly CUPY_UPSTREAM_SUBMODULE_CONFIG='submodule.third_party/cccl.path third_party/cccl
submodule.third_party/cccl.url https://github.com/NVIDIA/cccl.git
submodule.third_party/jitify.path third_party/jitify
submodule.third_party/jitify.url https://github.com/NVIDIA/jitify.git
submodule.third_party/dlpack.path third_party/dlpack
submodule.third_party/dlpack.url https://github.com/dmlc/dlpack.git
submodule.third_party/xsf.path third_party/xsf
submodule.third_party/xsf.url https://github.com/scipy/xsf.git'
readonly -a CUPY_UPSTREAM_SUBMODULE_PATHS=(
    third_party/cccl
    third_party/jitify
    third_party/dlpack
    third_party/xsf
)

# pip 26.3.1 wheel URL from https://pypi.org/project/pip/26.3.1/#files.
# Its PyPI publish attestation identifies pypa/pip at commit
# b95c41a579e8dd1cbe06fd2ecd290599acd77d08 for this wheel and digest.
readonly PIP_BOOTSTRAP_WHEEL_URL="https://files.pythonhosted.org/packages/81/58/267b69da183283de67d6f1567dca30b7725f556a5a96451a096e426097e4/pip-26.3.1-py3-none-any.whl"
readonly PIP_BOOTSTRAP_WHEEL_SHA256="5a08f47025d7d2502ca1434017098ba9ad26ab253cbfde8065aa4accc0d22afb"

readonly ONEAPI_TBB_PIN_VER="2023.0"
readonly ONEAPI_TCM_PIN_VER="1.5"

# Deliberately shared by the supported Ubuntu 24.04 baseline recipes. Move this
#     to provider variables if their OS generations or CMake requirements split.
readonly CMAKE_APT_PIN_VER="4.4.2-0kitware1ubuntu24.04.1"

# Exact artifact inspected against Kitware's published primary fingerprint
# 4DBEBE3EEC96E7B8C6EC5BE99E92FDC6C5B9BA75.
readonly KITWARE_APT_KEY_URL="https://apt.kitware.com/keys/kitware-archive-latest.asc"
readonly KITWARE_APT_KEY_SHA256="801bc629e356c3c96f184351272914222ce427777400fa7d1baed3ab180b3e3b"

# Bundle from Intel's oneAPI APT guide. Its active key
# E9BF0AFC46D6E8B7DA5882F1BAC6F0C353D04109 verified the 2026-12-21 InRelease.
readonly INTEL_ONEAPI_APT_KEY_URL="https://apt.repos.intel.com/intel-gpg-keys/GPG-PUB-KEY-INTEL-SW-PRODUCTS.PUB"
readonly INTEL_ONEAPI_APT_KEY_SHA256="db932ba032a71f732dc415eef5f4f185fc7ae768487d7a357bc2772746b6c48c"

# Entry scripts consume these as sourced shell values and pass selected values
#     explicitly. Clear any inherited export attributes so they do not leak to
#     unrelated child processes.
export -n CURR_HOME_DIR DEEP_LEARN_VIRTENV_DIR GPU_ARR_VIRTENV_DIR
export -n PACKAGED_AMD_RAPIDS_VIRTENV_DIR
export -n CUPY_REPO_LOCAL_DIR COMFYUI_REPO_LOCAL_DIR MILESTONES_DIR_RELPATH
export -n LOGS_DIR_RELPATH CUPY_BUILD_LOG_RELPATH
export -n APT_ONLY_REQS_TXT_RELPATH TORCH_ONLY_REQS_TXT_RELPATH
export -n NON_TORCH_REQS_TXT_RELPATH GPU_ARR_REQS_TXT_RELPATH
export -n PYTHON_SECURITY_CONSTRAINTS_PATH PYTHON_SECURITY_CONSTRAINT_ARGS
export -n TORCH_SETUPTOOLS_REQ
export -n PRE_COMFYUI_PIP_FREEZE_RECS POST_COMFYUI_PIP_FREEZE_RECS
export -n TORCHCODEC_PIN_VER COMFYUI_UPSTREAM_COMMIT CUPY_UPSTREAM_COMMIT
export -n CUPY_UPSTREAM_SUBMODULE_CONFIG CUPY_UPSTREAM_SUBMODULE_PATHS
export -n PIP_BOOTSTRAP_WHEEL_URL PIP_BOOTSTRAP_WHEEL_SHA256
export -n ONEAPI_TBB_PIN_VER ONEAPI_TCM_PIN_VER CMAKE_APT_PIN_VER
export -n KITWARE_APT_KEY_URL KITWARE_APT_KEY_SHA256
export -n INTEL_ONEAPI_APT_KEY_URL INTEL_ONEAPI_APT_KEY_SHA256
