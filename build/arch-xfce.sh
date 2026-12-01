#!/bin/bash
# Arch Linux ARM with Xfce, on X11 with LightDM.
#
#     build/arch-xfce.sh OUT
set -euo pipefail
. "$(dirname "$0")/lib.sh"

out="$1"
work=/var/tmp/arch-xfce
root="$work/rootfs"
rm -rf "$work"
mkdir -p "$root"

arch_base "$root" "$work"
in_root "$root" pacman -S --noconfirm --needed \
    xfce4 mousepad network-manager-applet lightdm lightdm-gtk-greeter \
    xorg-server xorg-xrandr xf86-input-libinput firefox noto-fonts mesa-utils vulkan-virtio
in_root "$root" systemctl enable lightdm
in_root "$root" systemctl set-default graphical.target
# Arch's LightDM logs in automatically only users in an "autologin" group,
# which the owner, made by cloud-init on the first boot, isn't: that line
# skips the password check, so it's kept for any normal user instead, and
# LightDM only logs in the one user it's set up for (vendor-data/arch-xfce.yaml).
# Deleting the line left the password check in, and autologin always failed.
sed -i 's/pam_succeed_if.so user ingroup autologin/pam_succeed_if.so uid >= 1000 quiet/' \
    "$root/etc/pam.d/lightdm-autologin"
grep -q 'pam_succeed_if.so uid >= 1000 quiet' "$root/etc/pam.d/lightdm-autologin" \
    || { echo "arch-xfce: lightdm-autologin has no autologin line to change" >&2; exit 1; }
x11_follows_display "$root"
arch_finish "$root"
common_rootfs "$root"

normalize_kernel "$root/boot/Image" "$work/vmlinuz"
cp "$root/boot/initramfs-linux.img" "$work/initrd.img"
make_ext4_disk "$root" "$work/disk.img"
rm -rf "$root"

package_image "$work" "$out" arch-xfce "Arch Linux" "$(date -u +%Y.%m.%d)" "Xfce" "console=ttyAMA0 root=/dev/vda rw"
