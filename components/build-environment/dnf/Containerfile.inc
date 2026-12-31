# A package script that starts a service fails the dnf install because no systemd runs during the image build.
# With SYSTEMD_OFFLINE set, systemctl skips the start and still enables or disables the unit.
# An ENV would carry the variable into the running system.
ARG SYSTEMD_OFFLINE=1
