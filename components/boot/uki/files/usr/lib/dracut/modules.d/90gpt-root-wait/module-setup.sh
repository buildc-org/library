#!/bin/bash

check() {
    return 0
}

depends() {
    echo systemd
}

install() {
    # shellcheck disable=SC2154
    local units="$initdir$systemdsystemunitdir"
    local device="$units/dev-gpt\\x2dauto\\x2droot.device.d"
    local unlock="$units/systemd-cryptsetup@root.service.d"
    mkdir -p "$device" "$unlock"
    # At boot, /dev/gpt-auto-root appears only after the user unlocks the disk.
    # systemd ends the boot if a device does not appear within its time limit.
    printf '[Unit]\nJobTimeoutSec=infinity\n' > "$device/50-wait-for-pin.conf"
    # Without a time limit on the device, the boot waits for ever after the last wrong PIN.
    # In the default job mode, the waiting boot jobs can cancel emergency.target.
    printf '[Unit]\nOnFailure=emergency.target\nOnFailureJobMode=replace-irreversibly\n' \
        > "$unlock/50-stop-after-last-entry.conf"
}
