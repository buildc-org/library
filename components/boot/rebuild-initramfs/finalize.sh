mapfile -t kvers < <(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -printf '%f\n')
if [ "${#kvers[@]}" -ne 1 ]; then
    echo "/usr/lib/modules holds ${#kvers[@]} kernel directories (${kvers[*]:-none}). A bootc image must hold exactly one." >&2
    exit 1
fi
kver="${kvers[0]}"
initramfs="/usr/lib/modules/${kver}/initramfs.img"

# dracut copies /root and logs an error if /root is a dangling link.
# In a bootc image, /root links to a directory that exists only on the booted system.
root_home="$(readlink -m /root)"
made_root_home=0
if [ ! -d "$root_home" ]; then
    mkdir -p "$root_home"
    made_root_home=1
fi
# Some Fedora base images have no dracut configuration file that names the modules ostree and bootc.
dracut --force --no-hostonly --reproducible --add "ostree bootc" \
    --kver "$kver" "$initramfs"
[ "$made_root_home" = 0 ] || rmdir "$root_home"

listing="$(mktemp)"
lsinitrd "$initramfs" > "$listing"
for path in usr/lib/ostree/ostree-prepare-root \
    usr/lib/bootc/initramfs-setup; do
    if ! grep -q "[ /]${path}\$" "$listing"; then
        echo "${initramfs} does not hold ${path}. Without it, the machine cannot mount the root filesystem and does not boot. Look for errors from dracut above this line in the build log." >&2
        exit 1
    fi
done
rm "$listing"
