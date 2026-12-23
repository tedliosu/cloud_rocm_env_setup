#!/bin/bash

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=../lib/shared_vars.sh
. "../lib/shared_vars.sh"
# shellcheck source=../lib/util_funcs.sh
. "../lib/util_funcs.sh"

TEST_DIR="$(mktemp --directory)"
readonly TEST_DIR
trap 'rm --recursive --force -- "${TEST_DIR}"' EXIT
readonly TEST_ORIGIN="${TEST_DIR}/origin"
readonly TEST_CHECKOUT="${TEST_DIR}/checkout"
readonly TEST_UPDATE="${TEST_DIR}/submodule-update"

git init --quiet --initial-branch=fixture "${TEST_ORIGIN}"
git -C "${TEST_ORIGIN}" -c user.name=fixture -c user.email=fixture@example.invalid \
    -c commit.gpgSign=false commit --quiet --allow-empty -m pinned
_pinned_commit="$(git -C "${TEST_ORIGIN}" rev-parse HEAD)"
git -C "${TEST_ORIGIN}" -c user.name=fixture -c user.email=fixture@example.invalid \
    -c commit.gpgSign=false commit --quiet --allow-empty -m newer
_branch_head="$(git -C "${TEST_ORIGIN}" rev-parse HEAD)"

clone_pinned_git_source "${TEST_ORIGIN}" "${_pinned_commit}" "${TEST_CHECKOUT}"
if [ "$(git -C "${TEST_CHECKOUT}" rev-parse HEAD)" != "${_pinned_commit}" ] ||
    [ "$(git -C "${TEST_CHECKOUT}" config --local --get http.followRedirects)" != false ] ||
    verify_git_checkout_commit "${TEST_CHECKOUT}" "${_branch_head}" 2>/dev/null; then
    echo "FAILED: the clone did not enforce the selected commit and redirect policy!" >&2
    exit 1
fi

cat > "${TEST_CHECKOUT}/.gitmodules" <<'EOF'
[submodule "third_party/cccl"]
    path = third_party/cccl
    url = https://github.com/NVIDIA/cccl.git
[submodule "third_party/jitify"]
    path = third_party/jitify
    url = https://github.com/NVIDIA/jitify.git
[submodule "third_party/dlpack"]
    path = third_party/dlpack
    url = https://github.com/dmlc/dlpack.git
[submodule "third_party/xsf"]
    path = third_party/xsf
    url = https://github.com/scipy/xsf.git
EOF

(
    git() {
        case "$*" in
            "-C ${TEST_CHECKOUT} config --file .gitmodules --get-regexp "^'submodule\.')
                command git "$@"
                ;;
            "-C ${TEST_CHECKOUT} -c http.followRedirects=false submodule update --init --checkout -- third_party/cccl third_party/jitify third_party/dlpack third_party/xsf")
                touch "${TEST_UPDATE}"
                ;;
            *) return 64 ;;
        esac
    }
    _update_pinned_cupy_submodules "${TEST_CHECKOUT}"
    [ -f "${TEST_UPDATE}" ]
    rm -- "${TEST_UPDATE}"
    command git -C "${TEST_CHECKOUT}" config --file .gitmodules \
        submodule.third_party/xsf.url https://github.com/unreviewed/xsf.git
    if _update_pinned_cupy_submodules "${TEST_CHECKOUT}" 2>/dev/null ||
        [ -e "${TEST_UPDATE}" ]; then
        echo "FAILED: CuPy tried to fetch an unreviewed submodule!" >&2
        exit 1
    fi
)

echo "PASSED pinned Git checkout and CuPy submodule source tests!"
