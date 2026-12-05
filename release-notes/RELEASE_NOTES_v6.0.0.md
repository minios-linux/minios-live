# Release Notes v6.0.0

MiniOS 6 updates the desktop and expands what you can do with a portable system. The main Debian 13-based editions feature a redesigned Xfce desktop with a new taskbar for pinning applications and previewing windows, automatic and fractional interface scaling, and the OpenGL-enabled `xfwm4-gl` window manager. The lightweight Flux edition has an updated file manager, compositor, and application menu, with improved support for running as a regular user.

Key persistence additions are grow-on-demand DynBlk containers with on-write compression, SquashFS snapshot sessions, and LUKS2 encryption. The system and supported sessions can be copied to RAM independently, with session changes saved back to storage later. DynFileFS introduces a new storage format with rollback snapshots.

New additions include MiniOS Store, Module Manager, Image Builder, and offline Help. AUFS-NG allows modules to be added and removed while the system is running on supported stock Debian kernels, and the installer offers a choice between a modular live system and a Classic installation to disk.

On release day, the Debian 13-based Standard, Toolbox, Ultra, and Flux builds are planned for publication in the [Releases](https://github.com/minios-linux/minios-live/releases) section of this repository and on the [MiniOS website](https://minios.dev/). Builds based on other distributions and copies on the [SourceForge mirror](https://sourceforge.net/projects/minios-linux/) are planned for later.

**Installation:** as in previous versions, upgrading an existing MiniOS installation is not supported. Install MiniOS 6 from scratch. Before transferring saved sessions and custom modules from the previous system, read the [Compatibility](#8-compatibility) section.

[Desktops](#1-desktops-and-editions) · [Distributions and hardware](#2-distributions-and-hardware) · [Boot](#3-boot-and-kernel-selection) · [Installation and settings](#4-installation-and-system-settings) · [Sessions](#5-saving-and-protecting-sessions) · [Modules and images](#6-modules-and-custom-images) · [Applications and help](#7-applications-recovery-and-help) · [Compatibility](#8-compatibility) · [Builds](#9-building-minios)

## 1. Desktops and editions

- MiniOS 6 editions feature new wallpapers, and the login screen and panels have been updated. In the Elementary theme, the size of icons on toolbars and avatars on HiDPI screens has been corrected.
- The LXQt and Xfce builds based on Debian 13 and Devuan Excalibur use an improved LightDM login screen; the Xfce minimal profile is the exception. It automatically adjusts the interface scaling, including fractional scaling, to suit the active monitor without reducing the resolution or interrupting login.
- A separate category for MiniOS tools has been added to the applications menu. The graphical management utilities use shared dialogs, password input fields, progress indicators, and styling for light and dark themes.

### Xfce desktop

- Xfce now prefers the Greybird-MiniOS theme over standard Greybird. The MiniOS variant styles the new taskbar and the “Show Desktop” strip. Selection is more visible in file dialogs, and the wider window borders are easier to grab with the mouse.
- The screensaver is disabled by default in new Xfce profiles.

The following Xfce changes apply to builds based on **Debian 13 Trixie and Devuan Excalibur**:

- The new taskbar lets you pin applications and view thumbnails of grouped windows. A narrow “Show Desktop” strip lets you quickly minimize windows.
- Xfce adds automatic and fractional interface scaling for HiDPI. With automatic selection, the session-wide scale is determined by the primary display and applied to text, controls, window borders, and the mouse pointer. You can try another scale in Display settings, available from the desktop context menu; if you do not confirm it, the previous settings will be restored.
- Instead of `xfwm4`, MiniOS uses `xfwm4-gl` — a version of the window manager with OpenGL support, adapted for the MiniOS desktop.
- OpenGL is used for window compositing by default, with XRender as a fallback. An active full-screen application can bypass the compositor when rendering, without disabling compositing on other monitors.
- In OpenGL mode, you can configure background blur for translucent windows, panels, and thumbnails, as well as minimization effects. Smooth changes in opacity and scale work in both OpenGL and XRender. The Whisker menu has a separate, brief animation.
- The `Alt`+`Tab` switcher and taskbar use the same thumbnail style. During Peek previews, other windows are dimmed or hidden, while the previewed window does not receive focus. Saved thumbnails can be displayed for minimized windows.
- When the interface scale changes, windows stay in place. Resizing a window no longer causes rendering to freeze at the start; borders do not disappear, and fragments of the previous image are no longer left around the edges.

### Flux desktop

Flux updates desktop components also used in [Slax 2026.11](https://www.slax.org/blog/49064-Slax-2026-11-is-out.html).

- PCManFM handles file management, desktop icons, wallpapers, and the context menu, even without the additional application module. The key combination `Ctrl`+`Alt`+`Space` opens the Fluxbox menu. The sidebar shows the desktop folder and unmounted drives. PCManFM no longer automatically mounts removable media or runs files from them.
- After a file is renamed or replaced in PCManFM, no stale entries remain, and the selection is preserved when rows are reordered. If a folder or drive cannot be opened, the file list is cleared, but the Back button continues to work.
- Picom replaces Compton. Regular windows and dialogs now have rounded top corners, outlines, and smooth transitions. The compositor starts regardless of whether a wallpaper is set; when a window closes, its title bar remains visible until the animation finishes.
- After a display change, maximized windows account for the panel's position, and stale entries no longer appear in the panel menu when switching from multiple monitors to one. Audio works without systemd. Flux runs as the live system's regular user and requests administrator privileges as needed.
- The Focus menu groups applications by category, puts installed apps first, and marks those that can be installed on request. Long labels and icons are retained on older systems, and existing launch settings are not replaced. To run a terminal command from the search bar, prefix it with `>`.
- If Firefox or Firefox ESR is already installed, the launcher uses it. Otherwise, it offers a browser and language packs for the current release. If Firefox ESR is not available in the Ubuntu repositories, consent is requested before adding the Mozilla Team repository.

### LXQt builds

The changes apply to LXQt build profiles; no separate official edition with this desktop environment is announced in the release plan above.

- The MiniOS theme, edition wallpapers, Qt and GTK application styling, and bottom panel layout have been updated.
- LightDM is now used for login and Light Locker for screen locking instead of SLiM. Keyboard layout and sound configuration now also work in SysVinit sessions.
- MiniOS management applications are included in LXQt builds from Standard onward. Toolbox and Ultra use the same application set for both editions.

## 2. Distributions and hardware

### Base distributions

- The builder supports new base distributions: Ubuntu 26.04 Resolute and Devuan Beowulf, Chimaera, Daedalus, and Excalibur.
- MiniOS 6 can build 32-bit (i386) systems based on Debian 13 Trixie. For i386 systems based on Trixie and Devuan Excalibur, the builder automatically selects the MiniOS kernel because Debian 13 does not provide its own kernel for i386. This is a capability of the MiniOS builder, not a restoration of official Debian support for standalone i386 systems; processor requirements are listed in the [Compatibility](#8-compatibility) section.
- In Debian 13 images, the backports repository is enabled by default; in Devuan Excalibur, it is not.

### Drivers and hardware

- Fixed the installation of additional drivers on 32-bit systems, updated Ubuntu firmware, and improved support for Realtek USB Wi-Fi adapters. Intel graphics firmware has been added to Debian 13 and Devuan Excalibur.
- Separate Linux 6.12 driver packages have been prepared for the Huawei MateBook E 2023. They are not included in the standard kernel build profile. The cameras require amd64 and systemd. The built-in display driver remains experimental: colored stripes may still be visible on the screen.
- The repository provides `macbook-charge-limit` for limiting battery charge on supported Intel-based MacBooks. It is installed separately and does not support Apple Silicon.

## 3. Boot and kernel selection

- The boot menu lists the available startup modes. In BIOS mode, the `F1` key opens help, while on multilingual media, the `F2` key lets you select a language.
- The **Start MiniOS** option resumes the default compatible session or can create one if writable media is available. If storage cannot be prepared, MiniOS may warn you and continue running in RAM.
- Keyboard navigation, countdown, appearance, and translations have been updated in the BIOS and UEFI menus.
- The signed EFI boot chain has been updated for compatible Debian and Ubuntu images on amd64.
- The Ventoy Persistence Plugin can use the selected ext4 image directly with AUFS or OverlayFS. If it cannot be activated, MiniOS displays a warning and continues running in RAM.
- The boot menu uses the system's saved language unless another language is explicitly selected at startup.
- Automatic login to text consoles is disabled by default in new configurations. Login to the graphical environment is configured separately.
- When searching for the base system, media containing only additional modules are skipped.
- If multiple disks containing MiniOS are connected, GRUB may pass the UUID of the boot filesystem. In that case, when booting locally, MiniOS checks that disk before searching the others. An explicitly specified `from=` parameter takes precedence.
- If a disk contains multiple copies of MiniOS, the configuration tools, session utilities, store, and image builder use the copy from which the system was booted, including when it is in a non-standard directory. The `minios-data-path` command prints the path to the active system directory, even if it is in RAM.
- Apple USB keyboards work during the early stages of boot, including when selecting a session and entering a password.
- The built-in Mini Commander (`mc`) supports UTF-8 filenames and editing files in the boot console.

### MiniOS Kernel Manager

- The manager detects kernels distributed across multiple Debian or Ubuntu packages. It can download suitable packages from a repository or assemble a boot bundle from local `.deb` files.
- When changing the kernel, compatibility with encrypted sessions is checked. Active kernels are protected from modification; if the new kernel cannot be enabled, the changes are rolled back.
- Kernel updates are written to the selected writable boot media. Boot entries for other MiniOS installations are preserved.
- Before switching to a kernel from a repository, selected compatible drivers can be included in its bundle. Kernel series is taken into account when selecting them; earlier compatible Realtek packages are used when necessary.
- The `minios-kernel` command is now distributed separately from the graphical application.

## 4. Installation and system settings

### MiniOS Installer

- The new **Classic installation** mode unpacks the system to disk. The desktop, regular applications, and MiniOS appearance are preserved, while live-system tools are removed. To preserve the live environment and its modules, choose **Modular installation**.
- The installer can use the entire disk, unallocated space, or space freed by shrinking a suitable final ext2, ext3, ext4, or NTFS partition. Classic installation also offers manual partitioning in the graphical wizard.
- In Modular mode, the system can be written directly to `/minios` on an existing ext2, ext3, ext4, FAT32, or NTFS partition without formatting or resizing it. The NTFS partition must be unencrypted, properly unmounted, and writable. Before making any changes, the installer checks whether the source image supports selecting the boot filesystem by UUID.
- On ext2 and FAT32, only a new installation in a directory is possible. Where replacement is supported, it requires separate confirmation: **all contents of `/minios` are deleted**, including personal files, saved sessions, and custom modules.
- The wizard and the `minios-deploy --source` command support installation from a separate local MiniOS ISO image in Modular mode only. The installer protects the disk containing the source ISO and verifies the copied files before activating the boot entry.
- Automatic whole-disk modular installation uses MBR. This installation supports booting in both BIOS and UEFI, even if the installer itself was started via UEFI.
- During Modular installation, you can create a new encrypted session on the target disk without copying or switching the current session. For wired networking on the installed system, you can configure DHCP or a static IPv4 address.
- Custom modules are selected independently. When a system layer is selected, only the underlying system layers it requires are added.
- Before confirmation, the wizard displays the planned partition and boot changes. When sharing UEFI, the previous default boot entry is preserved. For supported installations in BIOS mode alongside Linux, a new entry is added to the existing GRUB menu without replacing the disk's boot code.
- A failed bootloader update can be rolled back. For Classic installation with a separate `/boot` partition, the GRUB configuration is now tied to the correct filesystem.
- Before partitioning the disk in Classic mode, the installer checks whether the selected modules contain boot packages and can download any that are missing. After installation, the X11 desktop starts under the user selected during installation.
- Classic installation also supports MiniOS 5 system modules with a full `dpkg` status file. Before changing the disk, the installer checks package versions and removals against the selected modules’ file lists. It rejects combinations of snapshots whose origin or order it cannot verify.
- The standalone `minios-deploy` command lets you review the installation plan without writing to disk.

### MiniOS Configurator

- Settings are grouped by category. The Configurator shows which changes will take effect after a reboot and which require a new session. Detecting the current settings and saving changes no longer block the interface.
- Logs, downloaded APT packages, and supported browser caches can be moved to RAM independently to reduce writes to the storage medium. This is disabled by default: the data remains in the current session’s storage. Moving APT and browser caches requires at least 1 GiB of available memory and no active swap outside zRAM. Browser profiles and the package database are not moved.
- Modular installation defaults to the Convenient security profile; Classic installation defaults to Balanced. Balanced disables automatic login, requires a password for administrative actions, and prohibits SSH login as root. Strict additionally disables password-based SSH login and the XRDP service. Both profiles tighten X11 access controls.

### System services and access to MiniOS resources

- In SysVinit builds, Chrony is responsible for automatic time synchronization.
- Beeps from the built-in PC speaker are disabled by default.
- If the usual access to the MiniOS website, package repository, store, or release files on GitHub is unavailable, the NetworkManager handler can select an alternative address. Before an address is used, its HTTPS certificate, the size of a test file, and the file’s checksum are verified. User entries in `/etc/hosts` remain unchanged; service entries are removed during the next check that confirms the usual access has been restored. A full successful check of all four resources downloads about 4 MiB of test data; failed attempts and checks of alternative addresses may increase traffic.

## 5. Saving and protecting sessions

DynBlk and DynFileFS save changes in growing containers. During normal operation, these containers reside on storage media; they can also be copied into RAM and written back later. In SquashFS mode, changes always accumulate in memory and are saved as a compressed snapshot. LUKS2 encryption is a separate capability for supported container modes.

### DynBlk

- The new DynBlk driver provides a block device directly through the kernel, without FUSE or loop devices. In its native format, DynBlk can compress data as it is written without loading the entire block allocation map into memory.
- Sparse, split VMDK images are also supported (`twoGbMaxExtentSparse`), without parent images or snapshot chains. The session manager imports MiniOS session archives, not arbitrary virtual machine disks.
- Like DynFileFS, a DynBlk container grows as data is written, can consist of multiple files on removable media without a separate Linux partition, and allows unused space to be reclaimed.
- DynBlk is supported at boot, in the installer, and in the session manager. When creating an unencrypted session at boot, you can choose from the available compression methods.
- When creating a new session without explicitly selecting a mode, the bootloader prefers directory-based storage. If the filesystem is unsuitable for this, as with FAT32, NTFS, or exFAT, DynBlk is used when available; otherwise, MiniOS uses DynFileFS. The mode of an existing session is not changed automatically. If the selected container cannot be mounted, booting may continue in RAM.
- On NTFS, DynBlk supports the kernel driver `ntfs3`, but not `ntfs-3g`.

### DynFileFS

- MiniOS uses the DynFileFS storage format **600** with FUSE 3. Space for data and index pages is allocated as needed, and the in-memory index cache is limited in size. An existing session opens at its saved size unless an increase is requested.
- DynFileFS supports automatic and named snapshots for rollback. Snapshots share data with the active container and do not replace a separate backup.
- In MiniOS, the format 500 converter has been updated to support format 400. Compatible containers are converted in place to format 600, without copying data. An interrupted conversion can be retried. Before opening an old container, see the [Compatibility](#8-compatibility) section.
- MiniOS adds TRIM for unencrypted sessions and snapshot-aware space reclamation. The session manager can reclaim space while the system is running without moving data in use or deleting snapshots. Blocks still referenced by snapshots remain occupied. Space that could not be returned to the storage device may be reused inside the container. Additional compaction can free up more space at the cost of extra write operations.
- If a potentially dangerous overwrite or space-reclamation error occurs, DynFileFS stops making further changes to the container and does not commit a potentially corrupted state.

### SquashFS snapshots

- In the new SquashFS mode, session changes accumulate in RAM. By default, a compressed snapshot is saved on shutdown; it can also be saved manually or at scheduled intervals. The desktop shows saving progress and displays a warning when space is low.
- Each completed snapshot replaces the previous one; no rollback history is kept. If saving is interrupted, MiniOS can resume from the last fully written snapshot.
- When there is sufficient memory, the working copy used to save a snapshot is held in RAM; otherwise, it is placed on suitable disk storage. The new compressed snapshot is written to the medium once, verified, and only then replaces the previous one; space for both snapshots is needed before replacement. Boot diagnostics for a session on the medium are stored separately from the snapshot and are unaffected by its saving.
- A completed SquashFS snapshot can be restored from a writable FAT, exFAT, or NTFS medium. To create and save snapshots, the session medium itself must support the required Linux metadata: owners, permissions, links, and special files.

### Sessions in RAM

- The system and a saved session can be copied to RAM independently of each other. You can copy a selected session or all supported session containers.
- A running Raw, DynFileFS, DynBlk, VMDK, or SquashFS session copied to memory at boot can be written back to the original medium or saved there under a new number, leaving the original unchanged. This is a separate save operation, not ordinary copying of a mounted container.
- The session manager and the notification area icon show whether the original medium is connected and writable. You can monitor the copying progress and cancel the operation before the final save stage.
- If there is not enough memory to copy the session, MiniOS reports this and continues using the session on the medium.

### Encrypted sessions

- LUKS2 password protection is available for Raw, DynFileFS, DynBlk, and VMDK sessions. It is not available for directory sessions or SquashFS snapshots.
- Encryption protects the filesystem inside the container. Boot files, external container metadata, and other files on the storage medium remain outside this protection. This does not encrypt the entire disk or the root partition in a Classic installation. DynBlk compression is unavailable when encryption is enabled.
- Directories from the boot medium are not linked or bound into an encrypted session: files saved in the corresponding session directories remain inside the protected storage.
- After three incorrect passphrases, booting stops. MiniOS does not open another session or continue without saving changes.

### MiniOS Session Manager

- Support has been added for encrypted storage, DynBlk, and split VMDK files. Export, ordinary copying, cloning, conversion, and growth cannot be performed on a running session. Running SquashFS sessions and sessions copied to RAM have separate save operations, as described above.
- A detached encrypted container can be cloned without unlocking it. Encryption and passphrases are preserved, unlike when logical files are exported to an archive.
- Inactive sessions in containers can be mounted for reading and writing. They remain mounted after the application is closed and can be managed again the next time it is launched.
- The passphrase of a detached encrypted session can be changed in the application or from the command line without re-encrypting the files.
- You can now create a session and select it for the next boot in a single operation.
- Unused space can be freed in DynFileFS, DynBlk, and VMDK without stopping the current session. For encrypted storage, only blocks already known to the driver to be free are released: TRIM is not automatically enabled through encryption. Growing a non-running session expands both the container and its filesystem; shrinking is not supported.
- When encrypted sessions and DynFileFS sessions are accessed read-only, the ext4 journal is no longer replayed. Exporting, copying session files, and converting to another storage mode are rejected for containers using older DynFileFS formats to avoid updating them in place.
- The `minios-session` command and the automatic saving tools can be installed separately from the graphical application.

### Resetting an incompatible session

When selecting an incompatible session, you can reset system-installed software and decide separately whether to keep system settings. In either case, home directories, personal settings, accounts, passwords, and programs in the home directory are preserved. Files manually installed in arbitrary directories may also remain, so this is not a complete removal of programs. The reset is performed only at the user's explicit choice and requires space for a second copy of the data being preserved.

## 6. Modules and custom images

### AUFS-NG

- The PorteuX team [created AUFS-NG](https://github.com/porteux/porteux/releases/tag/v2.8) from scratch as a replacement for classic AUFS. The ability to change the set of module layers while the system is running has been retained.
- MiniOS adapted AUFS-NG for Linux 6.12 as a separate driver. On supported stock 64-bit Debian 6.12-series kernels, modules can be loaded and unloaded without rebooting or modifying the kernel itself.
- When the source filesystem reports holes in a sparse file, copying it into the writable layer preserves them. Applications watching a directory still receive notifications after layers change; if a new layer hides the directory, they are notified of its removal.

### MiniOS Module Manager

A graphical application for viewing, extracting, and creating modules from packages, scripts, directories, a configured environment, or session changes. The set of active modules and the set for the next boot are managed separately. Modules can be loaded and unloaded without rebooting when using AUFS or AUFS-NG; with OverlayFS, the set for the next boot can be managed.

- A local module can be added to the set for the next boot directly from its information window. Custom modules can be disabled without being deleted and enabled again.
- File ownership and special files are preserved during extraction and rebuilding. The operation can be canceled.

### Working with modules

- Module settings are merged by default in all editions: MiniOS takes into account user accounts from loaded modules and updates caches. Previously, the default behavior depended on the edition.
- With the default module format, MiniOS rebuilds the installed-package list from the active modules and preserves local package selections. With legacy modules, `simple` uses the full package list visible in the live filesystem; `merged` reconciles the module lists with saved changes. Package operations cannot run concurrently with module activation or removal.
- At boot, additional modules and replacements for system modules from writable media are taken into account, even if the system is copied to RAM. An external replacement takes precedence over the original system module.
- `sb2dir` can extract regular files without administrator privileges and refuses to overwrite an existing directory. To preserve ownership and special files, extraction with elevated privileges is used. The `savechanges` command supports exact capture of supported changes, filtering with the `clean` profile, and saving selected paths. The `clean` profile restricts the included directories but does not guarantee that the selected files contain no secrets.
- Thunar actions for creating and extracting modules show operation progress, can be canceled, and preserve file ownership. Installing these actions no longer requires replacing the user's own actions.

### MiniOS Image Builder

A graphical application for creating a bootable ISO from a running system, a MiniOS ISO image, or an optical disc. The project saves the selected modules, settings, boot menus, and appearance. When building from a running system, active replacements for system modules are used; other external modules can be included optionally.

Session changes can be added only when building from a running system, provided all source modules and all active external modules are selected. This option is unavailable when an ISO or optical disc is selected separately. For automated builds, use the command `minios-image-compose`.

Image Builder can also remaster MiniOS 5 sources with legacy package records and preserve both UEFI boot images when the source provides them.

## 7. Applications, recovery and help

- Standard, Toolbox, and Ultra include MiniOS Store, Module Manager, Image Builder, and Help. Module Manager and Image Builder are described in the [Modules and custom images](#6-modules-and-custom-images) section.
- In Ubuntu Bionic-based Xfce builds from Standard onward, MiniOS Installer, Configurator, Session Manager, Kernel Manager, and Drive Utility are installed alongside the new management tools.
- In Toolbox and Ultra builds for amd64, VSCodium is installed from the signed VSCodium package repository.
- In Ubuntu Bionic, the Firefox module uses standard Firefox and the corresponding language packs instead of Firefox ESR.

### MiniOS Store

A web catalog of applications with search, screenshots, and an installation cart. Applications can be installed directly or assembled into MiniOS modules by selecting base system layers. The graphical installer can open `minios-store://` links even without the local Store service. The available applications depend on the base distribution. If a recipe requires license acceptance, the store requests it before installation.

The store saves modules to the selected boot medium if it can confirm that the medium is writable. Otherwise, the modules remain in the current session. If the session is temporary, they will be lost when the system shuts down.

### Drive Utility

- ATA and NVMe secure erase commands have been added for supported SSDs. Discard/TRIM is available as a separate erase method that does not overwrite the entire drive.
- Device checks and erase method selection help prevent accidentally writing data to the wrong drive. If the device cannot be identified unambiguously or safely unmounted, the utility stops.
- Unsafe handling of device paths and labels during mounting has been fixed. If image creation fails, an incomplete file is no longer left on disk.
- The ability to create and restore LZ4 images has been restored in Ubuntu Bionic. Reading Zstandard-compressed images has been fixed.

### Transume

A Clonezilla-based application for backing up, restoring, and cloning disks and individual partitions. It works with local and network storage and supports backup encryption and image verification. The contents of supported unencrypted Partclone images can be browsed without restoring them. Transume is included in Toolbox and Ultra where its dependencies are available; the supported base platform is Debian 13.

### Rescuezilla

- Added a missing dependency that prevented Image Explorer from mounting backups. When connecting to network storage, you can choose between NFSv3 and NFSv4.
- Fixed crashes on startup, handling of the active swap area during cloning and restoration, and shutdown and reboot errors after operations.

### MiniOS Help

The new application lets you read the MiniOS documentation and search it in eight languages without a browser or an internet connection.

## 8. Compatibility

### i386 processors

Debian 13 packages for i386 [require SSE2](https://www.debian.org/releases/trixie/release-notes/issues.en.html#reduced-support-for-i386). The availability of a 32-bit MiniOS image does not mean it is compatible with all older processors: its custom kernel does not eliminate the requirements of Debian software.

### Boot media and installation

- Secure Boot requires signed EFI files and the corresponding signed distribution kernel. The unsigned MiniOS kernel, including in MiniOS builds for i386, does not support Secure Boot. With Secure Boot enabled, DynBlk and VMDK modes are unavailable, DynFileFS continues to work, and systems without a trusted AUFS driver use OverlayFS.
- For a modular installation on an entire disk of 2 TiB or larger, you must explicitly select UEFI/GPT. Modular installation on GPT supports booting only in UEFI mode.
- The Ventoy Persistence Plugin uses one persistent environment per image, without numbered MiniOS sessions, Session Manager, or session copying via `perchtoram`. If an already initialized image is mounted with a different union filesystem, MiniOS will continue running in RAM. When booting normally through Ventoy, the standard MiniOS session workflow is preserved.

### Session containers and backups

- **Before mounting an old DynFileFS session, back up the detached container and update the boot initramfs.** On the first writable mount, format 400 or 500 is converted to 600 in place. Older utilities will not be able to open the result. The split size specified when creating the container must be an even number of MiB (the default 4000 MiB is suitable). If the size is odd, conversion is rejected without changes.
- An archive created by exporting from the session manager **is not encrypted**, even if the source session was encrypted. Importing also creates an unencrypted session by default. To protect restored files, you must explicitly select LUKS encryption. Unlike exporting, physically cloning a detached container preserves its encryption.
- Unsaved changes to a session in RAM are lost. Copying a container to RAM does not by itself enable saving on shutdown; automatic saving is governed by a separate SquashFS policy. Sessions in directories are not copied to memory: such a request usually creates a new, empty session in a container. When resetting a session in a directory, copying is disabled to preserve the retained data. To write changes, including under a new session number, the original medium must be available and writable, and its UUID must match the one recorded at boot.
- A SquashFS session reset becomes permanent only after the session is saved.

### Custom modules and scripts

- Modules that contain package records must all use the same format: either a full `dpkg` status file or per-package records. A live system can boot an entirely legacy set without conversion; data-only modules work with either format. When switching formats, rebuild the full module chain instead of reusing cached modules.
- Instead of `sb2iso`, ISO creation is now handled by MiniOS Image Builder and its command-line tool `minios-image-compose`.
- The old commands `rmsbdir`, `sb rm`, and `sb rmdir` no longer delete directories recursively.

## 9. Building MiniOS

- The release automation is configured to build Debian 13 editions: Flux and Standard for amd64 and i386, and Toolbox and Ultra for amd64. Before an ISO is uploaded to the build repository, its checksum is verified.
- With the default `DECOMPOSE_DPKG_STATUS=true`, building live systems requires an up-to-date `minios-dpkg-state` package on the build machine. Each module stores only its own changes to the package database, which the build system combines before running APT. The legacy `DECOMPOSE_DPKG_STATUS=false` format does not require the package on the build machine. Both formats support `simple` and `merged` module modes; downloaded packages remain available for reuse.
- With incremental builds, completed module files are reused until a layer needs to be rebuilt. Rebuilding a regular system layer requires rebuilding the layers above it; rebuilding the kernel layer separately does not.
- Distribution kernels can now be taken from a separately selected release, a package with an exact version, or a snapshot of the Debian repository. When building with a pinned MiniOS kernel version, the exact package of the installed kernel is recorded.
- By default, initramfs is now built with Dracut instead of LiveKit. LiveKit is still available. In addition to the local console, output can be enabled through a serial port. Dracut does not inherit settings tied to the build machine. Package lookup by exact version has been fixed in Bionic.
- Builds with Ubuntu Pro are supported for Bionic, Focal, Jammy, and Noble, but not yet for Resolute. The build system checks both Extended Security Maintenance (ESM) repositories, can use eligible kernel updates, and does not include subscription credentials in the resulting image.
- EFI package downloads are retried after temporary errors, without weakening verification.
- In custom build scripts, replace the deprecated `--kernel-aufs` option with `--minios-kernel`. ISO image names no longer include the `-aufs` suffix.
