#!/bin/bash
# Debian 13 (trixie), terminal only: no desktop, serial console on ttyAMA0.
#
#     build/debian-terminal.sh OUT
set -euo pipefail
. "$(dirname "$0")/lib.sh"

out="$1"
work=/var/tmp/debian-terminal
root="$work/rootfs"
mirror=http://deb.debian.org/debian
rm -rf "$work"
mkdir -p "$work"

mmdebstrap --arch=arm64 --variant=important --mode=root \
    --include=linux-image-arm64,systemd-sysv,systemd-resolved,dbus,sudo,locales,ca-certificates,cloud-init,network-manager,openssh-server \
    trixie "$root" \
    "deb $mirror trixie main contrib non-free-firmware" \
    "deb $mirror trixie-updates main contrib non-free-firmware" \
    "deb http://security.debian.org/debian-security trixie-security main contrib non-free-firmware"

# No display manager: boot to the multi-user target and let systemd's serial
# getty put the login prompt on ttyAMA0.
in_root "$root" systemctl set-default multi-user.target
in_root "$root" apt-mark hold linux-image-arm64 "$(basename "$(ls -d "$root"/lib/modules/* | head -1)" | sed 's/^/linux-image-/')"
echo 'LANG=C.UTF-8' > "$root/etc/default/locale"
common_rootfs "$root"
in_root "$root" apt-get clean
rm -rf "$root"/var/lib/apt/lists/*

normalize_kernel "$(ls "$root"/boot/vmlinuz-* | head -1)" "$work/vmlinuz"
cp "$(ls "$root"/boot/initrd.img-* | head -1)" "$work/initrd.img"
make_ext4_disk "$root" "$work/disk.img"
rm -rf "$root"

package_image "$work" "$out" debian-terminal "Debian" "13" "Terminal" "console=ttyAMA0 root=/dev/vda rw"
