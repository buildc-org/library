#!/usr/bin/env bash
# Prints the version that names the prebuilt bootc tools for this system and these pins.
# The version hashes the release codename, the source pins and build-tools.sh because each of them shapes the compiled tree.
# A change to any of them names a tarball that is not yet published.
# The layer then compiles from the pins.
set -euo pipefail

# shellcheck disable=SC1091
. /etc/os-release
inputs="$(
    {
        echo "$VERSION_CODENAME"
        printf '%s\n' "$ASSET_BOOTC_SHA256" "$ASSET_BOOTC_VENDOR_SHA256" \
            "$ASSET_BOOTUPD_SHA256" "$ASSET_BOOTUPD_VENDOR_SHA256"
        cat "$(dirname "$0")/build-tools.sh"
    } | sha256sum
)"
echo "bootc${ASSET_BOOTC_VERSION}-bootupd${ASSET_BOOTUPD_VERSION}-${VERSION_CODENAME}-${inputs:0:12}"
