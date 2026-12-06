# Release Notes v6.0.2

## 1. Saved sessions

- Fixed a problem on disks written directly from the MiniOS ISO with `dd`: files saved during the first boot appeared to be missing after a restart. MiniOS now mounts the `persistence` partition on the boot disk even if another disk has a partition with the same label.
- Shutting down a native session on these disks now marks it clean without the “Read-only file system” error. Saving a file, shutting down and recovering it on the next boot were verified in both BIOS and UEFI mode.

## 2. Installation

- MiniOS Installer and `minios-deploy` now exclude the disk running MiniOS from the list of installation targets even when the live image is mounted through a loop device. Selecting that disk explicitly is also rejected.

## 3. Package and build compatibility

- The Realtek `rtl8188eus`, `rtl8814au`, `rtl8821au` and `rtl88xxau` Wi-Fi driver packages now detect USB and wireless interfaces backported to older kernels, fixing DKMS build failures with those kernel headers.
- The Flux desktop compositor no longer requires a newer `xcb-util` runtime than Debian Buster provides.
- Bullseye builds now include Freexian Extended LTS updates unless built from a Debian snapshot. Devuan Beowulf builds use the Devuan archive, and Forky builds include `non-free-firmware`.
- Debian snapshots that include a security repository now use the correct suite name, such as `buster/updates` for Buster and `bullseye-security` for Bullseye. Bookworm and Sid snapshot builds continue to omit that repository.
