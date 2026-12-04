#!/usr/bin/env bash
# GENERATED FILE, do not edit.
set -euxo pipefail

COMPONENT_DIR=/ctx/components/base-image/fedora-container
export COMPONENT_DIR

export OPT_VERSION="45"

# ---- witness for package-manager/dnf5 ----
if [ ! -e '/usr/bin/dnf5' ]; then
    echo "component base-image/fedora-container provides package-manager/dnf5, and its witness /usr/bin/dnf5 is missing" >&2
    exit 1
fi
