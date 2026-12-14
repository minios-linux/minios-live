# Release Notes v6.0.5

The ISO images on GitHub are based on Debian 13 (Trixie). The Ubuntu Flux fix applies to images built from the updated MiniOS Live sources.

## 1. Boot and desktop startup

- **Booting from an ISO file:** Fixed a problem that could drop MiniOS into an emergency shell when GRUB loaded an ISO using `from=`. Tested with ISO files on ext4, FAT32 and NTFS in both BIOS and UEFI mode. (#163)
- **Ubuntu Flux:** Fixed a black screen on Noble and Resolute when Xorg started before its virtual terminal was active.

## 2. Audio

- **Built-in speakers and microphones:** Graphical editions now include ALSA routing profiles where available. Debian and Devuan builds also include Intel audio firmware needed by some Bay Trail devices. (#142, #172)

## 3. Module conversion

- **AUFS-NG:** The updated driver lets `sb2dir` and `dir2sb` swap a module file and a directory in place when both exist only in the writable layer. The swap is refused if either name hides an entry in a lower layer.
- **Extraction errors:** `sb2dir` now shows the original extraction error. If a module contains `.wh.*` files that AUFS reserves for tracking deletions, the message suggests extracting to a separate filesystem such as tmpfs or ext4. (#170)

## 4. Building MiniOS

- Added the `minios-live` package to the MiniOS repository for building custom MiniOS ISO images.
