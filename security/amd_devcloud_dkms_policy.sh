# shellcheck shell=bash

# Usage: verify_amd_devcloud_dkms_policy <C-locale apt-cache policy output>
# Returns: 0 only for the pinned candidate with a single reviewed package source.
verify_amd_devcloud_dkms_policy() {
    local _distribution="${AMD_DEVCLOUD_EXPECTED_DISTRO_CODENAME}/${AMD_DEVCLOUD_AMDGPU_REPOSITORY_COMPONENT}"

    LC_ALL=C awk -v package="${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE}" \
        -v version="${AMD_DEVCLOUD_AMDGPU_DKMS_PACKAGE_VERSION}" \
        -v uri="${AMD_DEVCLOUD_AMDGPU_REPOSITORY_URI}" -v distribution="${_distribution}" '
        NR == 1 && $0 == package ":" { next }
        NR == 2 && NF == 2 && $1 == "Installed:" { next }
        NR == 3 && NF == 2 && $1 == "Candidate:" && $2 == version { next }
        NR == 4 && NF == 2 && $1 == "Version" && $2 == "table:" { next }
        NR <= 4 { exit 1 }

        # APT marks the installed version with ***. A new heading ends the previous stanza.
        (NF == 2 || (NF == 3 && $1 == "***")) && $NF ~ /^-?[0-9]+$/ {
            candidate = ($(NF - 1) == version)
            if (candidate) headings++
            next
        }
        # The local status file is not a download source.
        NF == 2 && $1 == "100" && $2 == "/var/lib/dpkg/status" { next }
        NF == 5 && $1 ~ /^-?[0-9]+$/ && $5 == "Packages" {
            if (!candidate) next
            if ($2 != uri || $3 != distribution || $4 != "amd64") exit 1
            sources++
            next
        }
        { exit 1 }
        END { if (headings != 1 || sources != 1) exit 1 }
    ' <<< "$1"
}
