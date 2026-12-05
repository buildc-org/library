#!/usr/bin/env bash
# GENERATED FILE, do not edit.
set -euxo pipefail

COMPONENT_DIR=/ctx/components/container-environment/builder/buildah
export COMPONENT_DIR

source /ctx/lib/packages.helper.sh

install_packages 'buildah'

# ---- witness for buildah ----
if [ ! -e '/usr/bin/buildah' ]; then
    echo "component container-environment/builder/buildah provides buildah, and its witness /usr/bin/buildah is missing" >&2
    exit 1
fi
