# Release Notes v6.0.3

[![SourceForge mirror](https://a.fsdn.com/con/app/sf-download-button)](https://sourceforge.net/projects/minios-linux/files/v6.0.3/)

## 1. Saved sessions

- On aufs-ng, `savechanges` can now save a session after a copied-up file is renamed or hard-linked. Previously it stopped when it encountered the directory marker `trusted.aufs_ng.impure`. The marker is omitted from the saved module; unknown aufs-ng attributes are still rejected. ([#169](https://github.com/minios-linux/minios-live/issues/169))

## 2. Xfce desktop

- Xfce now shows the edition’s default wallpaper on displays without a matching preset. For example, laptops reporting `LVDS1` instead of `LVDS-1` previously showed a blank background. A wallpaper you selected yourself, or a background you explicitly disabled, stays as configured.
- The default menu favorites now use the application launchers installed by the distribution, including on systems that still use Exo.

## 3. Live modules

- In `merged` mode, MiniOS refreshes system caches when the set of live modules changes, including in an existing saved session. This lets applications find fonts, icons and image loaders from newly added modules and removes stale cache entries when modules are disabled. The refresh still runs in the background at boot.
- During a session, `sb` refreshes only the affected cache groups and icon themes. It refuses to detach a module that supplies a loaded driver and reports the driver name.

## 4. Image formats

- Graphical editions now include WebP and HEIF image loaders where the distribution provides them. On Trixie, these also let GdkPixbuf applications open HEIC and AVIF photos.

## 5. Build compatibility

- Updated the Beowulf and Chimaera APT sources and the Bullseye kernel security source for archived packages.
- Updated Realtek DKMS builds for Bookworm 6.1 and Noble 6.8 kernels. Resolute builds omit the vendor `rtl88x2bu` driver when the stock 7.0 kernel provides `rtw88_8822bu`.
