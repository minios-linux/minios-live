# Release Notes v6.0.1

## 1. Encrypted sessions

- Boot now accepts the original passphrase for LUKS2 sessions created by MiniOS 6.0.0 Session Manager.
- Growing an encrypted session no longer writes its passphrase to the initramfs debug trace.
- Device errors during unlock no longer trigger repeated password prompts.

## 2. Flux desktop

- Fixed a race during startup that could leave Flux i386 on a black screen when booting in BIOS mode.
- Translated the session dialog buttons for logging out, restarting, and shutting down.

## 3. Installation

- Fixed the “The verified EFI loader is missing” error when starting a Classic installation in UEFI mode after selecting **Run from RAM**.
