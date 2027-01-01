#!/bin/bash

source /ctx/lib/kernel.helper.sh

KERNEL_DEVEL_PKG=kernel-devel-matched
KERNEL_DEVEL_REPO=()
if [ -f /usr/lib/kernel-build/kernel-devel-package ]; then
    KERNEL_DEVEL_PKG="$(cat /usr/lib/kernel-build/kernel-devel-package)"
elif [ -f /usr/lib/kernel-build/kernel-package ] \
    && [ "$(cat /usr/lib/kernel-build/kernel-package)" != kernel-core ]; then
    echo "/usr/lib/kernel-build/kernel-package names $(cat /usr/lib/kernel-build/kernel-package), but no component wrote /usr/lib/kernel-build/kernel-devel-package" >&2
    exit 1
fi
if [ -f /usr/lib/kernel-build/kernel-devel-repo ]; then
    KERNEL_DEVEL_REPO=(--enablerepo="$(cat /usr/lib/kernel-build/kernel-devel-repo)")
fi

KERNEL_DEVEL_ADDED=()

kernel_devel_install() {
    local package
    for package in "$KERNEL_DEVEL_PKG" "$@"; do
        rpm -q "$package" > /dev/null || KERNEL_DEVEL_ADDED+=("$package")
    done
    dnf5 -y install "${KERNEL_DEVEL_REPO[@]}" "${KERNEL_DEVEL_PKG}-$(kver)" "$@"
}

# `dnf5 remove` also removes every package that depends on a removed package.
# A package that an earlier layer installed can have dependents that the image keeps.
kernel_devel_remove() {
    local package added remove=()
    for package in "$KERNEL_DEVEL_PKG" "$@"; do
        for added in "${KERNEL_DEVEL_ADDED[@]}"; do
            [ "$package" != "$added" ] || remove+=("$package")
        done
    done
    [ "${#remove[@]}" -eq 0 ] || dnf5 -y remove --noautoremove "${remove[@]}"
}
