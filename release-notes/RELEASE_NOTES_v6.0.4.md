# Release Notes v6.0.4

[![SourceForge mirror](https://a.fsdn.com/con/app/sf-download-button)](https://sourceforge.net/projects/minios-linux/files/v6.0.4/)

The ISO images on GitHub are based on Debian 13 (Trixie). The Resolute and Daedalus fixes below apply to images built from the updated MiniOS Live sources.

## 1. Desktop and application startup

- **Debian 13 (Trixie):** Fixed an Xorg crash that prevented the desktop from starting on some Intel Pineview netbooks. Eugen, who reported the issue, confirmed that the desktop now starts on his Atom N450 with GMA 3150 graphics. The fix comes from [libpciaccess](https://gitlab.freedesktop.org/xorg/lib/libpciaccess/-/commit/0b8b5f2c4632e5e0204acfd2ea892220bd8db606) ([Debian bug #1114853](https://bugs.debian.org/1114853)).
- **Ubuntu 26.04 (Resolute):** Restored automatic login in all four editions. Previously, Flux stopped at a text login prompt and Xfce showed the login screen. The replacement 6.0.3 Resolute images already include this login fix.
- **Devuan Daedalus Flux Minimum (i386):** MiniOS Installer and MiniOS Configurator now open from the Flux menu. Previously, both applications could install successfully but fail to start with `Not authorized`.

## 2. Installation and MiniOS Store

- **Disk selection on Resolute:** MiniOS Installer can now select a separate target disk while keeping the live drive protected. Previously, duplicate mounts of the live medium could block disk selection altogether.
- **Classic installation:** MiniOS Installer downloads APT indexes and boot packages directly to the target disk. Previously, a second copy of the indexes could fill `/tmp` and stop installation even when the target had plenty of free space.
- **Network access:** The installer checks repository access before changing the disk and retries failed downloads. Keep the network connected until installation finishes. If a required download fails after the target filesystem is prepared, installation stops without undoing disk changes. Only single-system installations that erase the entire disk can fall back to an offline bootloader when optional downloads fail.
- **MiniOS Store:** Classic installation now keeps the Store and its dependencies. On a classic system, the Store installs software directly and hides the option to create `.sb` modules. Live sessions still offer both options.

## 3. Module extraction

- On the live AUFS filesystem, `sb2dir example.sb` could fail with just `Invalid argument` when it tried to replace the archive with a directory of the same name. The error now explains that the filesystem cannot make that swap and suggests a separate output path. For example, `sb2dir example.sb example-extracted` extracts the files into a new directory and keeps the archive. ([#170](https://github.com/minios-linux/minios-live/issues/170))
