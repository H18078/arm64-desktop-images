# arm64-terminal-images

Headless arm64 Debian and Ubuntu images for [crate](https://github.com/oneamendez/crate-ios), built from the same base systems as [arm64-desktop-images](https://github.com/oneamendez/arm64-desktop-images) — without the desktop.

Each image is a kernel, an initrd and a raw ext4 disk. The VM boots straight to a serial login on `ttyAMA0`; [cloud-init](https://cloudinit.readthedocs.io/) creates the user from the NoCloud seed crate writes, and `apt` is there to install whatever the VM is for. There is no display manager, no desktop session and no vendor-data, so the app's display stays black; the Terminal view is the way in.

| Image | Distribution | Desktop |
| --- | --- | --- |
| `debian-terminal` | Debian 13 (trixie) | Terminal |
| `ubuntu-terminal` | Ubuntu 26.04 LTS (resolute) | Terminal |
| `ubuntu-24.04-terminal` | Ubuntu 24.04 LTS (noble) | Terminal |

The base package sets are the ones the desktop recipes start from, unchanged: `linux-image-arm64`, `systemd-sysv`, `systemd-resolved`, `dbus`, `sudo`, `locales`, `ca-certificates`, `cloud-init`, `network-manager` and `openssh-server` on Debian; `initramfs-tools`, `linux-image-virtual`, `systemd-sysv`, `dbus`, `sudo`, `locales`, `ca-certificates`, `cloud-init`, `network-manager` and `openssh-server` on Ubuntu. Nothing else is added. The kernel packages are held, because the kernel and initrd live outside the disk and are loaded by the engine.

## Using them with crate

The images are published as release assets with a `catalog.json`, the same format crate already reads. Point `catalogURL` in [`Sources/Crate/Install/CatalogImage.swift`](https://github.com/oneamendez/crate-ios/blob/main/Sources/Crate/Install/CatalogImage.swift) at this repository's latest release:

```swift
https://github.com/H18078/arm64-terminal-images/releases/latest/download/catalog.json
```

The catalog marks all three `venus: false`: there is no desktop to draw into, so the app uses its simple display path. The VM's serial console is reachable from crate's Terminal view.

## Building

The GitHub Actions workflow builds all three on `ubuntu-24.04-arm` runners:

**Actions → Build images → Run workflow**, with `images` set to `debian-terminal ubuntu-terminal ubuntu-24.04-terminal` and `rebuild` set to `all` for a full rebuild. The `release` job makes a draft release, each image builds in a privileged `debian:trixie` container, and `publish` writes `catalog.json` and marks the release latest.

Locally, on an arm64 Linux host with Docker:

```sh
./build/in-container.sh debian-terminal out
./build/in-container.sh ubuntu-terminal out
./build/in-container.sh ubuntu-24.04-terminal out
```

A single image needs about 4–6 GB of free disk while it builds; the release files land in `out/`.

## Relationship to upstream

This repository is a fork of [`oneamendez/arm64-desktop-images`](https://github.com/oneamendez/arm64-desktop-images). The desktop recipes are kept so upstream changes can be merged; the terminal images are additive.

```sh
git remote add upstream https://github.com/oneamendez/arm64-desktop-images.git
git fetch upstream
git merge upstream/main
```

Conflicts are expected in `build/catalog.py` (the `NO_GPU_VULKAN` set) and `.github/workflows/build.yml` (the default image list).

## Layout

- `build/<image>.sh` — one image, run inside the build container.
- `build/lib.sh` — the steps every image shares: cloud-init, serial getty, kernel normalisation, ext4, xz packaging.
- `build/catalog.py` — writes `catalog.json` from the built images.
- `build/plan.py`, `build/recipe.py` — decide what to rebuild from the previous release.
- `.github/workflows/build.yml` — build, attest, publish.
