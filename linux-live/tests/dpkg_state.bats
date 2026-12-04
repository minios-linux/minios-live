#!/usr/bin/env bats

setup() {
    ROOT=$(CDPATH= cd -- "$BATS_TEST_DIRNAME/../.." && pwd)
    source "$ROOT/linux-live/minioslib"
    WORK_DIR="$BATS_TEST_TMPDIR/work"
    INSTALL_DIR="$WORK_DIR/core"
    mkdir -p "$INSTALL_DIR/var/lib/dpkg" "$INSTALL_DIR/usr/bin"
    printf 'Package: core\nStatus: install ok installed\nArchitecture: amd64\nVersion: 1\n\n' >"$INSTALL_DIR/var/lib/dpkg/status"
    touch "$INSTALL_DIR/usr/bin/minios-dpkg-state"
    chmod +x "$INSTALL_DIR/usr/bin/minios-dpkg-state"
    CONTAINER=false
    YELLOW= ENDCOLOR=
    DISTRIBUTION_ARCH=amd64 LIVEKITNAME=minios BEXT=sb
    COMP_TYPE=zstd ADDITIONAL_COMP_OPTS=
    DECOMPOSE_DPKG_STATUS=true
    current_process() { :; }
    copy_build_scripts() { :; }
    information() { :; }
    error() { printf '%s\n' "$*" >&2; }
    chroot() { printf '12.0.0'; }
    minios_module_dpkg_state() { command minios-dpkg-state "$@"; }
}

@test "core export decomposes only the private export root" {
    command -v minios-dpkg-state >/dev/null || skip "minios-dpkg-state is not installed"
    mount() {
        # Model the merged view without requiring a privileged mount in this test.
        local destination=${!#}
        cp -a "$INSTALL_DIR/." "$destination/"
    }
    umount() { :; }
    mksquashfs() {
        [ ! -e var/lib/dpkg/status ]
        [ -f var/lib/dpkg/status.d/format ]
        command minios-dpkg-state validate "$PWD"
    }
    build_live
    [ -f "$INSTALL_DIR/var/lib/dpkg/status" ]
    [ ! -e "$INSTALL_DIR/var/lib/dpkg/status.d" ]
    [ -z "$(find "$WORK_DIR" -maxdepth 1 -name 'status-export.*' -print)" ]
}

@test "failed core export leaves the mutable source database intact" {
    command -v minios-dpkg-state >/dev/null || skip "minios-dpkg-state is not installed"
    mount() { cp -a "$INSTALL_DIR/." "${!#}/"; }
    umount() { :; }
    mksquashfs() { return 1; }
    run build_live
    [ "$status" -ne 0 ]
    [ -f "$INSTALL_DIR/var/lib/dpkg/status" ]
    [ ! -e "$INSTALL_DIR/var/lib/dpkg/status.d" ]
}

@test "old live-config cannot be exported as a new-format core" {
    chroot() { printf '11.0.5.26'; }
    run build_live
    [ "$status" -ne 0 ]
    [[ $output == *'require minios-live-config >= 12.0.0'* ]]
    [ -f "$INSTALL_DIR/var/lib/dpkg/status" ]
}

@test "legacy core export works without mounting a conversion overlay or running either converter" {
    command -v mksquashfs >/dev/null || skip "squashfs-tools is not installed"
    DECOMPOSE_DPKG_STATUS=false
    rm "$INSTALL_DIR/usr/bin/minios-dpkg-state"
    mount() { return 1; }
    chroot() { return 1; }
    minios_module_dpkg_state() { return 1; }

    build_live
    local module="$WORK_DIR/image/minios/00-core-amd64.sb"
    cmp "$INSTALL_DIR/var/lib/dpkg/status" <(unsquashfs -cat "$module" var/lib/dpkg/status)
    cmp <(printf '%s\n' 'minios-cumulative-status 1') <(unsquashfs -cat "$module" "$LEGACY_DPKG_MARKER")
    [ ! -e "$INSTALL_DIR/$LEGACY_DPKG_MARKER" ]
    validate_cached_module_dpkg_status
}

@test "legacy layer is cumulative only with the full verified package chain" {
    DECOMPOSE_DPKG_STATUS=false
    MODULE=03-apps
    OVERLAYS="$WORK_DIR/overlays"
    local image="$WORK_DIR/image/minios"
    local core="$OVERLAYS/bundles/00-core-amd64"
    local lower="$OVERLAYS/bundles/02-firmware-amd64"
    mkdir -p "$image" "$core/var/lib/dpkg" "$lower/var/lib/dpkg"
    touch "$image/00-core-amd64.sb" "$image/02-firmware-amd64.sb"
    cp "$INSTALL_DIR/var/lib/dpkg/status" "$core/var/lib/dpkg/status"
    cp "$INSTALL_DIR/var/lib/dpkg/status" "$lower/var/lib/dpkg/status"
    printf '%s\n' "$LEGACY_DPKG_MARKER_VALUE" >"$core/$LEGACY_DPKG_MARKER"
    printf '%s\n' "$LEGACY_DPKG_MARKER_VALUE" >"$lower/$LEGACY_DPKG_MARKER"
    MODULES_LIST="$lower:$core"
    legacy_module_has_complete_predecessors

    FILTER_MODULES=true
    run legacy_module_has_complete_predecessors
    [ "$status" -ne 0 ]
    FILTER_MODULES=false
    MODULES_LIST="$core"
    run legacy_module_has_complete_predecessors
    [ "$status" -ne 0 ]
    MODULES_LIST="$lower:$core"
    rm "$lower/$LEGACY_DPKG_MARKER"
    run legacy_module_has_complete_predecessors
    [ "$status" -ne 0 ]
}

@test "format-1 export drops an inherited legacy marker" {
    command -v mksquashfs >/dev/null || skip "squashfs-tools is not installed"
    local -a DPKG_EXPORT_OPTIONS=()
    local module="$WORK_DIR/format-1.sb"
    rm "$INSTALL_DIR/var/lib/dpkg/status"
    mkdir -p "$INSTALL_DIR/var/lib/dpkg/status.d"
    printf '%s\n' 'minios-dpkg-state 1' >"$INSTALL_DIR/var/lib/dpkg/status.d/format"
    printf '%s\n' "$LEGACY_DPKG_MARKER_VALUE" >"$INSTALL_DIR/$LEGACY_DPKG_MARKER"
    set_module_dpkg_export_options "$INSTALL_DIR" true
    mksquashfs "$INSTALL_DIR" "$module" -processors 1 -noappend -quiet "${DPKG_EXPORT_OPTIONS[@]}"
    local paths
    paths=$(unsquashfs -ls "$module" "$LEGACY_DPKG_MARKER")
    [[ $paths != *"/$LEGACY_DPKG_MARKER"* ]]
    cmp "$INSTALL_DIR/var/lib/dpkg/status.d/format" <(unsquashfs -cat "$module" var/lib/dpkg/status.d/format)
}

@test "legacy cache distinguishes independent extras from older unmarked system snapshots" {
    command -v mksquashfs >/dev/null || skip "squashfs-tools is not installed"
    DECOMPOSE_DPKG_STATUS=false
    BUILD_SCRIPTS_DIR="$BATS_TEST_TMPDIR/scripts"
    DESKTOP_ENVIRONMENT=xfce
    mkdir -p "$BUILD_SCRIPTS_DIR/environments/xfce/"{02-firmware,03-apps}
    build_live
    local image="$WORK_DIR/image/minios"
    local independent="$image/02-firmware-amd64.sb"
    local -a DPKG_EXPORT_OPTIONS=()
    printf '%s\n' "$LEGACY_DPKG_MARKER_VALUE" >"$INSTALL_DIR/$LEGACY_DPKG_MARKER"
    set_module_dpkg_export_options "$INSTALL_DIR" false
    mksquashfs "$INSTALL_DIR" "$independent" -processors 1 -noappend -quiet "${DPKG_EXPORT_OPTIONS[@]}"
    rm "$INSTALL_DIR/$LEGACY_DPKG_MARKER"
    local paths
    paths=$(unsquashfs -ls "$independent" "$LEGACY_DPKG_MARKER")
    [[ $paths != *"/$LEGACY_DPKG_MARKER"* ]]
    run validate_cached_module_dpkg_status
    [ "$status" -ne 0 ]
    [[ $output == *'incompatible build dpkg inventory'* ]]

    mkdir -p "$image/modules"
    cp "$independent" "$image/modules/99-extra.sb"
    record_module_dpkg_build_state "$INSTALL_DIR" "$independent" false
    validate_cached_module_dpkg_status iso

    BUILD_MODULE_FILTER_POLICY=new-policy
    run validate_cached_module_dpkg_status
    [ "$status" -ne 0 ]
    [[ $output == *'incompatible build dpkg inventory'* ]]
    unset BUILD_MODULE_FILTER_POLICY

    set_module_dpkg_export_options "$INSTALL_DIR" true
    mksquashfs "$INSTALL_DIR" "$image/03-apps-amd64.sb" -processors 1 -noappend -quiet "${DPKG_EXPORT_OPTIONS[@]}"
    run validate_cached_module_dpkg_status
    [ "$status" -ne 0 ]
    [[ $output == *'follows independent system module'* ]]
}

@test "cached legacy package modules are rejected before a partial build" {
    BUILD_SCRIPTS_DIR="$BATS_TEST_TMPDIR/scripts"
    DESKTOP_ENVIRONMENT=xfce
    mkdir -p "$WORK_DIR/image/minios"
    touch "$WORK_DIR/image/minios/00-core-amd64.sb"
    unsquashfs() { printf 'squashfs-root/var/lib/dpkg/status\n'; }
    run build_modules
    [ "$status" -ne 0 ]
    [[ $output == *'rebuild the complete module chain'* ]]
    DECOMPOSE_DPKG_STATUS=false
    run build_modules
    [ "$status" -ne 0 ]
    [[ $output == *'legacy core has no cumulative dpkg status marker'* ]]
}

@test "a decomposed module is rejected before a legacy build or boot" {
    DECOMPOSE_DPKG_STATUS=false
    mkdir -p "$WORK_DIR/image/minios"
    touch "$WORK_DIR/image/minios/00-core-amd64.sb"
    unsquashfs() { printf 'squashfs-root/var/lib/dpkg/status.d\n'; }

    run build_modules
    [ "$status" -ne 0 ]
    [[ $output == *'incompatible with DECOMPOSE_DPKG_STATUS=false'* ]]
    run build_boot
    [ "$status" -ne 0 ]
    [[ $output == *'incompatible with DECOMPOSE_DPKG_STATUS=false'* ]]
}

@test "ISO validation checks recursive runtime modules and excludes persistence" {
    DECOMPOSE_DPKG_STATUS=false
    local image="$WORK_DIR/image/minios"
    mkdir -p "$image/modules/optional/.nested" "$image/optional" "$image/changes/1"
    touch "$image/optional/90-extra.sb" "$image/changes/1/changes.sb"
    unsquashfs() { printf 'squashfs-root/var/lib/dpkg/status.d\n'; }

    validate_cached_module_dpkg_status iso
    touch "$image/modules/optional/.nested/90-extra.sb"
    validate_cached_module_dpkg_status
    run validate_cached_module_dpkg_status iso
    [ "$status" -ne 0 ]
    [[ $output == *'modules/optional/.nested/90-extra.sb'* ]]

    rm "$image/modules/optional/.nested/90-extra.sb"
    touch "$image/changes.sb"
    run validate_cached_module_dpkg_status iso
    [ "$status" -ne 0 ]
    [[ $output == *'image/minios/changes.sb'* ]]
}

@test "stripped core keeps an artifact-bound inventory outside the image" {
    command -v mksquashfs >/dev/null || skip "squashfs-tools is not installed"
    DECOMPOSE_DPKG_STATUS=false REMOVE_DPKG_DB=true
    local module="$WORK_DIR/image/minios/00-core-amd64.sb"

    build_live
    local paths
    paths=$(unsquashfs -ls "$module" var/lib/dpkg)
    [[ $paths != *$'\nsquashfs-root/var/lib/dpkg'* ]]
    cmp "$INSTALL_DIR/var/lib/dpkg/status" "$WORK_DIR/dpkg-inventory/00-core-amd64.sb/var/lib/dpkg/status"
    validate_cached_module_dpkg_status

    DECOMPOSE_DPKG_STATUS=true
    run validate_cached_module_dpkg_status
    [ "$status" -ne 0 ]
    [[ $output == *'incompatible build dpkg inventory'* ]]

    DECOMPOSE_DPKG_STATUS=false
    touch -d '1 minute ago' "$module"
    run validate_cached_module_dpkg_status
    [ "$status" -ne 0 ]
    [[ $output == *'incompatible build dpkg inventory'* ]]

    REMOVE_DPKG_DB=false
    run validate_cached_module_dpkg_status
    [ "$status" -ne 0 ]
    [[ $output == *'core module has no dpkg database'* ]]
}

@test "CondinAPT requires the converter only when the generated config enables decomposition" {
    source "$ROOT/linux-live/build.conf"
    unset DECOMPOSE_DPKG_STATUS
    common_variables
    [ "$DECOMPOSE_DPKG_STATUS" = true ]
    local config="$BATS_TEST_TMPDIR/minios_build.conf"
    local packages="$BATS_TEST_TMPDIR/packages.list"
    local map="$ROOT/linux-live/condinapt.map"
    grep 'minios-dpkg-state' "$ROOT/linux-live/scripts/00-core/packages.list" >"$packages"

    source "$ROOT/linux-live/condinapt"
    dpkg-query() { return 1; }
    generate_chroot_configuration_file "$config"
    run install_packages -C -c "$config" -l "$packages" -m "$map"
    [ "$status" -ne 0 ]
    [[ $output == *'minios-dpkg-state'* ]]

    DECOMPOSE_DPKG_STATUS=false
    generate_chroot_configuration_file "$config"
    run install_packages -C -c "$config" -l "$packages" -m "$map"
    [ "$status" -eq 0 ]
}

@test "host preflight requires the newest published Debian version for the host architecture" {
    dpkg() {
        if [[ $1 == --print-architecture ]]; then echo i386; else command dpkg "$@"; fi
    }
    curl() {
        [[ ${!#} == */binary-i386/Packages.gz ]] || return 1
        printf 'Package: minios-dpkg-state\nVersion: 12.0.10\nFilename: pool/test/latest_i386.deb\n\nPackage: unrelated\nVersion: 99\n\nPackage: minios-dpkg-state\nVersion: 12.0.9\nFilename: pool/test/old_i386.deb\n' | gzip -c
    }
    dpkg-query() { echo 'installed 12.0.9'; }
    run require_host_dpkg_state
    [ "$status" -ne 0 ]
    [[ $output == *'requires minios-dpkg-state >= 12.0.10 (i386)'* ]]
    [[ $output == *'Download: https://deb.minios.dev/debian/pool/test/latest_i386.deb'* ]]
    [[ $output == *'sudo apt install ./latest_i386.deb'* ]]
}

@test "unavailable index is not treated as an up-to-date host" {
    curl() { return 22; }
    run require_host_dpkg_state
    [ "$status" -ne 0 ]
    [[ $output == *'Cannot check the current minios-dpkg-state version'* ]]
}
