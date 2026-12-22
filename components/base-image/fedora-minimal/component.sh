# This base ships no systemd tmpfiles line for /var/tmp. The image keeps only the /var paths that a tmpfiles line declares.
printf 'q /var/tmp 1777 root root 30d\n' > /usr/lib/tmpfiles.d/fedora-minimal-var-tmp.conf
