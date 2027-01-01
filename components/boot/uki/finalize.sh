kver="$(ls /usr/lib/modules)"
units='usr/lib/systemd/system'
listing="$(mktemp)"
lsinitrd "/usr/lib/modules/${kver}/initramfs.img" > "$listing"
for dropin in 'dev-gpt\x2dauto\x2droot.device.d/50-wait-for-pin.conf' \
    'systemd-cryptsetup@root.service.d/50-stop-after-last-entry.conf'; do
    if ! grep -qF " ${units}/${dropin}" "$listing"; then
        echo "The initramfs of kernel ${kver} does not hold ${dropin}. Without it, the PIN entry at boot can time out or wait for ever. The component that provides initramfs-rebuild must include the dracut module gpt-root-wait." >&2
        exit 1
    fi
done
rm "$listing"
