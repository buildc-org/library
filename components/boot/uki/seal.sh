#!/usr/bin/env bash
set -euxo pipefail

expected_digest=$(cat /canary/digest)
expected_version=$(cat /canary/bootc-version)
cp -a /canary/root /tmp/canary
# The digest covers empty directories, modes and times that git does not keep.
mkdir -p /tmp/canary/boot /tmp/canary/sysroot
find /tmp/canary -type d -exec chmod 0755 {} +
find /tmp/canary -type f -exec chmod 0644 {} +
find /tmp/canary -exec touch -h -d @0 {} +
actual_digest=$(bootc container compute-composefs-digest /tmp/canary)
actual_version=$(bootc --version)
if [ "$actual_digest" != "$expected_digest" ]; then
    echo "The composefs digest algorithm of bootc changed and the sealed image would not install. For the same test files, '${actual_version}' computes ${actual_digest} and '${expected_version}' computed ${expected_digest}. Use '${expected_version}' in the image." >&2
    exit 1
fi

if [ -z "${COMPOSEFS_DIGEST:-}" ]; then
    echo "COMPOSEFS_DIGEST is empty. Build the image with buildc build to get the digest of the stored image." >&2
    exit 1
fi
mkdir -p /out
kver=$(ls /kernel)
sign=()
if [ -s /run/secrets/mok_privkey ]; then
    openssl x509 -in /usr/share/secureboot/sb_cert.der -inform DER \
        -out /tmp/secureboot.pem -outform PEM
    sign=(
        --signtool sbsign
        --secureboot-private-key /run/secrets/mok_privkey
        --secureboot-certificate /tmp/secureboot.pem
    )
else
    echo "No MOK key supplied, UKI is unsigned."
fi

pcr=()
if [ -s /run/secrets/pcr_privkey ]; then
    pcr=(
        --pcr-private-key /run/secrets/pcr_privkey
        --pcr-public-key /usr/share/secureboot/pcr.pub
    )
else
    echo "No PCR signing key supplied, the UKI carries no PCR policy."
fi

# bootc container ukify puts the digest of the mounted files on the kernel command line.
# bootc install checks the digest of the stored image instead and COMPOSEFS_DIGEST holds that digest.
bootc container ukify \
    --rootfs /target \
    --kernel-dir "/kernel/${kver}" \
    -- \
    --output /probe.efi
cmdline=$(objcopy -O binary --only-section=.cmdline /probe.efi /dev/stdout | tr -d '\0')
# Some bootc versions write composefs= alone and others write composefs.digest= as well.
# A sealed image must not have a ? before the digest because the ? makes the verification optional.
sealed=$(echo "$cmdline" | sed -E "s/(composefs=|composefs\.digest=v1-sha512-12:)[0-9a-f?]+/\1${COMPOSEFS_DIGEST}/g")
case "$sealed" in
    *"composefs=${COMPOSEFS_DIGEST}"*) ;;
    *)
        echo "The kernel command line from bootc has no composefs= parameter and the image cannot be sealed without it. The command line is '${sealed}'." >&2
        exit 1
        ;;
esac

bootc container ukify \
    --rootfs /target \
    --kernel-dir "/kernel/${kver}" \
    -- \
    --output "/out/${kver}.efi" \
    --cmdline "$sealed" \
    "${sign[@]}" "${pcr[@]}"
