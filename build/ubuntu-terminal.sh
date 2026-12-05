#!/bin/bash
# Ubuntu 26.04 LTS (resolute), the base system without a desktop: a serial
# login and apt, for running tools rather than a GUI.
#
#     build/ubuntu-terminal.sh OUT
set -euo pipefail
. "$(dirname "$0")/lib.sh"

out="$1"
work=/var/tmp/ubuntu-terminal
root="$work/rootfs"
mirror=http://ports.ubuntu.com/ubuntu-ports
rm -rf "$work"
mkdir -p "$work"

# The base system from ubuntu-gnome.sh, and nothing else: the desktop
# packages it installs afterwards, and snapd, stay out.
mmdebstrap --arch=arm64 --variant=important --mode=root \
    --keyring=/usr/share/keyrings/ubuntu-archive-keyring.gpg \
    --include=initramfs-tools,linux-image-virtual,systemd-sysv,dbus,sudo,locales,ca-certificates,cloud-init,network-manager,openssh-server \
    resolute "$root" \
    "deb $mirror resolute main restricted universe" \
    "deb $mirror resolute-updates main restricted universe" \
    "deb $mirror resolute-security main restricted universe"

# No display manager, so boot to the console; NetworkManager runs the
# network, and apt needs it.
in_root "$root" systemctl set-default multi-user.target
in_root "$root" systemctl enable NetworkManager
# NetworkManager's own drop-in under /usr/lib leaves every wired device
# unmanaged, expecting netplan to own it. This image carries no netplan
# configuration and disables cloud-init's network stage, so nothing would
# bring eth0 up: the machine would boot with only a loopback interface and
# sshd, though running, would be unreachable. Let NM own wired devices.
rm -f "$root/usr/lib/NetworkManager/conf.d/10-globally-managed-devices.conf"
kernel=$(basename "$(ls -d "$root"/usr/lib/modules/* | head -1)")
in_root "$root" apt-mark hold linux-image-virtual "linux-image-$kernel" "linux-modules-$kernel"
echo 'LANG=C.UTF-8' > "$root/etc/default/locale"
common_rootfs "$root"
in_root "$root" apt-get clean
rm -rf "$root"/var/lib/apt/lists/*

normalize_kernel "$(ls "$root"/boot/vmlinuz-* | head -1)" "$work/vmlinuz"
cp "$(ls "$root"/boot/initrd.img-* | head -1)" "$work/initrd.img"
make_ext4_disk "$root" "$work/disk.img"
rm -rf "$root"

package_image "$work" "$out" ubuntu-terminal "Ubuntu" "26.04 LTS" "Terminal" "console=ttyAMA0 root=/dev/vda rw"
