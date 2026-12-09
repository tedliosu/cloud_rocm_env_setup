#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(dirname "${BASH_SOURCE[0]}")"
readonly SCRIPT_DIR

# util_funcs.sh resolves its global helper relative to a setup entry point's
# working directory, so reproduce that sourcing layout from this test directory.
cd "${SCRIPT_DIR}"
# shellcheck source=../lib/util_funcs.sh
. "../lib/util_funcs.sh"

declare -a TEST_SUDO_CALLS=()
TEST_APT_UPDATE_STATUS=0
TEST_APT_UPGRADE_STATUS=0

# Usage: sudo <expected apt-get invocation>
# Inputs: Positional command arguments and the test status globals; no stdin.
# Outputs: Records the flattened invocation; writes nothing.
# Returns: Selected update or upgrade fixture status, or 64 for another call.
sudo() {
    TEST_SUDO_CALLS+=("$*")
    case $* in
        "--set-home apt-get update")
            return "${TEST_APT_UPDATE_STATUS}"
            ;;
        "--set-home env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get upgrade --with-new-pkgs --assume-yes")
            return "${TEST_APT_UPGRADE_STATUS}"
            ;;
        "--set-home env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get upgrade --assume-yes")
            return "${TEST_APT_UPGRADE_STATUS}"
            ;;
        *)
            return 64
            ;;
    esac
}

# Usage: reset_update_fixture
# Inputs: None; resets the mutable test globals.
# Outputs: None.
# Returns: 0.
reset_update_fixture() {
    TEST_SUDO_CALLS=()
    TEST_APT_UPDATE_STATUS=0
    TEST_APT_UPGRADE_STATUS=0
}

reset_update_fixture
apt_get_sys_update
if [ "${#TEST_SUDO_CALLS[@]}" -ne 2 ]; then
    echo "FAILED: successful system update did not run both APT operations!" >&2
    exit 1
fi
if [ "${TEST_SUDO_CALLS[1]}" != \
    "--set-home env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get upgrade --assume-yes" ]; then
    echo "FAILED: default system update allowed new dependency packages!" >&2
    exit 1
fi

reset_update_fixture
apt_get_sys_update --allow-new-dependencies
if [ "${#TEST_SUDO_CALLS[@]}" -ne 2 ] ||
    [ "${TEST_SUDO_CALLS[1]}" != \
        "--set-home env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get upgrade --with-new-pkgs --assume-yes" ]; then
    echo "FAILED: opt-in system update omitted --with-new-pkgs!" >&2
    exit 1
fi

reset_update_fixture
TEST_APT_UPDATE_STATUS=23
if apt_get_sys_update --allow-new-dependencies; then
    echo "FAILED: system update accepted an APT metadata failure!" >&2
    exit 1
fi
if [ "${#TEST_SUDO_CALLS[@]}" -ne 1 ]; then
    echo "FAILED: package upgrade ran after an APT metadata failure!" >&2
    exit 1
fi

reset_update_fixture
TEST_APT_UPGRADE_STATUS=24
if apt_get_sys_update --allow-new-dependencies; then
    echo "FAILED: system update accepted an APT package-upgrade failure!" >&2
    exit 1
fi
if [ "${#TEST_SUDO_CALLS[@]}" -ne 2 ]; then
    echo "FAILED: package-upgrade failure fixture did not exercise both calls!" >&2
    exit 1
fi

reset_update_fixture
if apt_get_sys_update --unexpected >/dev/null 2>&1; then
    echo "FAILED: system update accepted an unknown option!" >&2
    exit 1
fi
if [ "${#TEST_SUDO_CALLS[@]}" -ne 0 ]; then
    echo "FAILED: rejected system-update option still invoked sudo!" >&2
    exit 1
fi

echo "PASSED shared system-update tests!"
