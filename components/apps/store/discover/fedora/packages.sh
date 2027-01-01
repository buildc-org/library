# plasma-discover recommends an RPM backend that cannot install packages into the read-only /usr of the running system.
dnf5 install -y --setopt=install_weak_deps=False \
    plasma-discover plasma-discover-flatpak flatpak-kcm
