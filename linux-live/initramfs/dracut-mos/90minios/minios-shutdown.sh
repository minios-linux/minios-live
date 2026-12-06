#!/bin/sh
# Shutdown script for initramfs. It's automatically started by
# dracut's shutdown hook when system is powering off/rebooting.
# Purpose of this script is to unmount everything cleanly.
#
# Author: Tomas M <http://www.linux-live.org/>
# Author: crims0n <crims0n@minios.dev>

# ANSI color codes
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
RED='\033[0;31m'
WHITE='\033[1;37m'
RESET='\033[0m'

# Detect shutdown type from kernel command line or environment
SHUTDOWN_TYPE="shutdown"
if grep -q "reboot" /proc/cmdline 2>/dev/null || [ "$1" = "reboot" ]; then
    SHUTDOWN_TYPE="reboot"
elif cat /proc/1/cmdline 2>/dev/null | grep -q "reboot"; then
    SHUTDOWN_TYPE="reboot"
fi

# Resolve the active persistence session from the boot-time runtime authority.
# boot-state survives switch_root explicitly; minios-session-state is only a
# compatibility fallback because not every shutdown-initramfs keeps that file.
shutdown_dynblk_device_valid() {
    local INDEX
    case "$1" in /dev/dynblk*) ;; *) return 1 ;; esac
    INDEX=${1#/dev/dynblk}
    case "$INDEX" in '' | *[!0-9]*) return 1 ;; esac
    [ "$INDEX" -le 255 ]
}

resolve_shutdown_persistence() {
    local BOOT_STATE CANDIDATE STATE STATE_CONF STATE_SESSION LEVEL
    SHUTDOWN_SESSION=""
    SHUTDOWN_CONF=""
    SHUTDOWN_BOOT_STATE=""
    SHUTDOWN_MODE=""
    SHUTDOWN_DYNBLK_DEVICE=""
    SHUTDOWN_ENCRYPTION="none"
    SHUTDOWN_CRYPT_MAPPER="none"
    SHUTDOWN_LOOP_DEVICE="none"

    for BOOT_STATE in \
        /minios-persistence/boot-state \
        /run/initramfs/minios-persistence/boot-state \
        /oldroot/run/initramfs/minios-persistence/boot-state \
        /oldsys/run/initramfs/minios-persistence/boot-state; do
        [ -f "$BOOT_STATE" ] && break
    done
    if [ -f "$BOOT_STATE" ]; then
        SHUTDOWN_BOOT_STATE="$BOOT_STATE"
        LEVEL=$(sed -n 's/^boot_level=//p' "$BOOT_STATE" | tail -n 1)
        [ "$LEVEL" = ok ] || return 1
        SHUTDOWN_SESSION=$(sed -n 's/^session=//p' "$BOOT_STATE" | tail -n 1)
        SHUTDOWN_MODE=$(sed -n 's/^mode=//p' "$BOOT_STATE" | tail -n 1)
        SHUTDOWN_DYNBLK_DEVICE=$(sed -n 's/^dynblk_device=//p' "$BOOT_STATE" | tail -n 1)
        SHUTDOWN_ENCRYPTION=$(sed -n 's/^encryption=//p' "$BOOT_STATE" | tail -n 1)
        SHUTDOWN_CRYPT_MAPPER=$(sed -n 's/^crypt_mapper=//p' "$BOOT_STATE" | tail -n 1)
        SHUTDOWN_LOOP_DEVICE=$(sed -n 's/^loop_device=//p' "$BOOT_STATE" | tail -n 1)
    else
        for STATE in /minios-session-state /run/initramfs/minios-session-state \
                     /oldroot/run/initramfs/minios-session-state; do
            [ -f "$STATE" ] && break
        done
        [ -f "$STATE" ] || return 1
        SHUTDOWN_SESSION=$(sed -n 's/^SESSION=//p' "$STATE" | tail -n 1)
    fi
    case "$SHUTDOWN_SESSION" in '' | *[!0-9]*) return 1 ;; esac

    for STATE in /minios-session-state /run/initramfs/minios-session-state \
                 /oldroot/run/initramfs/minios-session-state; do
        [ -f "$STATE" ] || continue
        STATE_SESSION=$(sed -n 's/^SESSION=//p' "$STATE" | tail -n 1)
        [ "$STATE_SESSION" = "$SHUTDOWN_SESSION" ] || continue
        STATE_CONF=$(sed -n 's/^CONF=//p' "$STATE" | tail -n 1)
        for CANDIDATE in "$STATE_CONF" "/run/initramfs$STATE_CONF" \
                         "/oldroot/run/initramfs$STATE_CONF"; do
            [ -f "$CANDIDATE" ] || continue
            SHUTDOWN_CONF="$CANDIDATE"
            break 2
        done
    done
    if [ -z "$SHUTDOWN_CONF" ]; then
        for CANDIDATE in \
            /memory/data/minios/changes/session.conf \
            /run/initramfs/memory/data/minios/changes/session.conf \
            /oldroot/run/initramfs/memory/data/minios/changes/session.conf \
            /oldsys/run/initramfs/memory/data/minios/changes/session.conf; do
            [ -f "$CANDIDATE" ] || continue
            SHUTDOWN_CONF="$CANDIDATE"
            break
        done
    fi
    [ -n "$SHUTDOWN_CONF" ] || return 1
    [ -n "$SHUTDOWN_MODE" ] || SHUTDOWN_MODE=$(sed -n \
        "s/^session_mode\[$SHUTDOWN_SESSION\]=//p" "$SHUTDOWN_CONF" | tail -n 1)
    return 0
}

shutdown_loop_device_valid() {
    local INDEX
    case "$1" in /dev/loop*) ;; *) return 1 ;; esac
    INDEX=${1#/dev/loop}
    case "$INDEX" in '' | *[!0-9]*) return 1 ;; esac
}

detach_shutdown_encryption() {
    local ATTEMPT
    resolve_shutdown_persistence || return 0
    [ "$SHUTDOWN_ENCRYPTION" = luks ] || return 0
    [ "$SHUTDOWN_CRYPT_MAPPER" = "minios-perch-$SHUTDOWN_SESSION" ] || return 1
    command -v cryptsetup >/dev/null 2>&1 || return 1
    ATTEMPT=1
    while [ -e "/dev/mapper/$SHUTDOWN_CRYPT_MAPPER" ] && [ "$ATTEMPT" -le 3 ]; do
        cryptsetup close "$SHUTDOWN_CRYPT_MAPPER" >/dev/null 2>&1 && break
        sleep 1
        ATTEMPT=$((ATTEMPT + 1))
    done
    [ ! -e "/dev/mapper/$SHUTDOWN_CRYPT_MAPPER" ] || return 1
    case "$SHUTDOWN_MODE" in
    raw | dynfilefs)
        shutdown_loop_device_valid "$SHUTDOWN_LOOP_DEVICE" || return 1
        if losetup -a 2>/dev/null | grep -q "^$SHUTDOWN_LOOP_DEVICE:"; then
            losetup -d "$SHUTDOWN_LOOP_DEVICE" >/dev/null 2>&1 || return 1
        fi
        ;;
    dynblk | vmdk) [ "$SHUTDOWN_LOOP_DEVICE" = none ] || return 1 ;;
    *) return 1 ;;
    esac
}

# Verify that the normal-root shutdown service saved a shutdown-policy
# SquashFS session before filesystem teardown.
verify_shutdown_squashfs_save() {
    local POLICY MARKER SAVED_SESSION

    resolve_shutdown_persistence || return 0
    [ "$SHUTDOWN_MODE" = squashfs ] || return 0
    POLICY=$(sed -n "s/^session_policy\[$SHUTDOWN_SESSION\]=//p" "$SHUTDOWN_CONF" | tail -n 1)
    [ -n "$POLICY" ] || POLICY=manual
    [ "$POLICY" = shutdown ] || return 0

    SHUTDOWN_SAVE_MARKER=""
    for MARKER in \
        /minios-persistence/shutdown-save-complete \
        /run/initramfs/minios-persistence/shutdown-save-complete \
        /oldroot/run/initramfs/minios-persistence/shutdown-save-complete \
        /oldsys/run/initramfs/minios-persistence/shutdown-save-complete \
        /sysroot/run/initramfs/minios-persistence/shutdown-save-complete; do
        [ -f "$MARKER" ] || continue
        SHUTDOWN_SAVE_MARKER="$MARKER"
        break
    done
    if [ -n "$SHUTDOWN_SAVE_MARKER" ]; then
        SAVED_SESSION=$(sed -n 's/^session=//p' "$SHUTDOWN_SAVE_MARKER" | tail -n 1)
        if [ "$SAVED_SESSION" = "$SHUTDOWN_SESSION" ]; then
            SQUASHFS_METADATA_FINALIZED=1
            return 0
        fi
    fi

    echo -e "${WHITE}[${RED}!${WHITE}]${RESET} SquashFS session #$SHUTDOWN_SESSION was not saved before filesystem teardown." >/dev/console
    return 1
}

detach_dynblk_device() {
    local DEVICE ATTEMPT
    DEVICE="$1"
    shutdown_dynblk_device_valid "$DEVICE" || return 1
    command -v dynblk >/dev/null 2>&1 || return 1
    ATTEMPT=1
    while [ "$ATTEMPT" -le 3 ]; do
        if dynblk unload "$DEVICE" --execute >/dev/null 2>&1; then
            return 0
        fi
        sleep 1
        ATTEMPT=$((ATTEMPT + 1))
    done
    return 1
}

detach_shutdown_dynblk() {
    resolve_shutdown_persistence || return 0
    { [ "$SHUTDOWN_MODE" = dynblk ] || [ "$SHUTDOWN_MODE" = vmdk ]; } || return 0
    [ -d /sys/module/dynblk ] || return 0
    command -v dynblk >/dev/null 2>&1 || {
        echo -e "${WHITE}[${RED}!${WHITE}]${RESET} The DynBlk persistence backend is active but its control tool is unavailable." >/dev/console
        return 1
    }
    shutdown_dynblk_device_valid "$SHUTDOWN_DYNBLK_DEVICE" || {
        echo -e "${WHITE}[${RED}!${WHITE}]${RESET} The active DynBlk device is missing from the boot persistence state." >/dev/console
        return 1
    }
    if detach_dynblk_device "$SHUTDOWN_DYNBLK_DEVICE"; then
        return 0
    fi
    echo -e "${WHITE}[${RED}!${WHITE}]${RESET} Could not detach DynBlk persistence before unmounting its backing store." >/dev/console
    return 1
}

drain_remaining_dynblk() {
    local SYS DEVICE FAILED FOUND
    [ -d /sys/module/dynblk ] || return 0
    FAILED=0
    FOUND=0
    for SYS in /sys/block/dynblk[0-9]*; do
        [ -e "$SYS" ] || continue
        DEVICE="/dev/${SYS##*/}"
        shutdown_dynblk_device_valid "$DEVICE" || continue
        FOUND=1
        if ! detach_dynblk_device "$DEVICE"; then
            echo -e "${WHITE}[${RED}!${WHITE}]${RESET} Could not detach remaining DynBlk device $DEVICE." >/dev/console
            FAILED=1
        fi
    done
    [ "$FOUND" -eq 0 ] || [ "$FAILED" -eq 0 ]
}

detach_free_loops() {
    losetup -a | cut -d : -f 1 | while read LOOP; do
        if [ "${SHUTDOWN_ENCRYPTION:-none}" = luks ] && \
                [ "$LOOP" = "${SHUTDOWN_LOOP_DEVICE:-none}" ] && \
                [ -e "/dev/mapper/${SHUTDOWN_CRYPT_MAPPER:-none}" ]; then
            continue
        fi
        losetup -d "$LOOP" 2>/dev/null
    done
}

close_owned_crypt() {
    local MAPPER STATUS=0 STATE=/run/initramfs/minios-crypt
    [ -d "$STATE" ] || return 0
    [ -f "$STATE/mapper" ] && MAPPER=$(cat "$STATE/mapper")
    if [ -n "$MAPPER" ] && [ -b "/dev/mapper/$MAPPER" ] && ! cryptsetup close "$MAPPER" 2>/dev/null; then
        STATUS=1
    fi
    [ "$STATUS" -ne 0 ] || rm -rf "$STATE"
    return "$STATUS"
}

# systemd-shutdown can remount the persistence superblock read-only before
# entering dracut. Only reopen the known ext4 store from this boot, after its
# union and native session branch have gone away.
reopen_native_metadata() {
    local STORE=/memory/perch/minios/changes IDENTITY
    local AUTH="$SHUTDOWN_BOOT_STATE"
    [ "$SHUTDOWN_MODE" = native ] && [ -f "$AUTH" ] || return 1
    grep -Fxq "boot_id=$(cat /proc/sys/kernel/random/boot_id)" "$AUTH" &&
        grep -Fxq durable=1 "$AUTH" && grep -Fxq writable=1 "$AUTH" || return 1
    IDENTITY="$(sed -n 's/^sessions_device=//p' "$AUTH"):$(sed -n 's/^sessions_inode=//p' "$AUTH")"
    [ "$(stat -Lc '%d:%i' "$STORE")" = "$IDENTITY" ] || return 1
    [ "$(readlink -f "$STORE/session.conf")" = "$STORE/session.conf" ] || return 1
    awk -F= -v id="$SHUTDOWN_SESSION" '
        $1=="running" {r++; if ($2!=id) bad=1}
        $1=="session_mode[" id "]" {m++; if ($2!="native") bad=1}
        $1=="session_state[" id "]" {s++; if ($2!="dirty") bad=1}
        END {exit (bad || r!=1 || m!=1 || s!=1)}
    ' "$STORE/session.conf" || return 1
    DEV=$(awk -v root="$ROOT" '$2 == root && $3 == "ext4" {print $1}' /proc/mounts)
    [ -b "$DEV" ] || return 1
    # Refuse to clear dirty state if a relocated union or session mount remains.
    awk -v branch="/minios/changes/$SHUTDOWN_SESSION" '
        $4 == branch || index($4, branch "/") == 1 || / - (aufs|overlay|overlayfs) / {busy=1}
        END {exit busy}
    ' /proc/self/mountinfo || return 1
    CONF="$STORE/session.conf"
    set -- $(awk -v root="$ROOT" '$4 == "/" && $5 == root {print $6, $NF}' /proc/self/mountinfo)
    [ "$#" = 2 ] || return 1
    OPTIONS=$1
    SUPER_OPTIONS=$2
    case "${OPTIONS%%,*}:${SUPER_OPTIONS%%,*}" in
        rw:rw) return 0 ;;
        ro:rw) REMOUNT=bind ;;
        rw:ro|ro:ro) REMOUNT=filesystem ;;
        *) return 1 ;;
    esac
    [ "$(cat "/sys/class/block/${DEV##*/}/ro")" = 0 ] &&
        [ "$(cat "/sys/fs/ext4/${DEV##*/}/errors_count")" = 0 ] || return 1
    trap 'restore_metadata_mount || { echo "MiniOS: failed to restore persistence mount flags." >/dev/console; exit 1; }' EXIT
    if [ "$REMOUNT" = bind ]; then
        mount -o "remount,bind,$OPTIONS,rw" "$DEV" "$ROOT"
    else
        mount -t ext4 -o "remount,$OPTIONS,$SUPER_OPTIONS,rw" "$DEV" "$ROOT"
    fi
}

restore_metadata_mount() {
    if [ "$REMOUNT" = filesystem ]; then
        mount -t ext4 -o "remount,$OPTIONS,$SUPER_OPTIONS" "$DEV" "$ROOT" || return 1
        [ "${OPTIONS%%,*}" != rw ] || mount -o "remount,bind,$OPTIONS" "$DEV" "$ROOT"
    else
        mount -o "remount,bind,$OPTIONS" "$DEV" "$ROOT"
    fi
}

mark_persistence_session_clean() (
    local STATE CONF SESSION TMP JSON JSON_TMP
    # Subshell-only state, also needed by the EXIT handler.
    ROOT=/memory/perch

    if resolve_shutdown_persistence; then
        CONF="$SHUTDOWN_CONF"
        SESSION="$SHUTDOWN_SESSION"
    else
        [ -z "${SHUTDOWN_BOOT_STATE:-}" ] || return 0
        for STATE in /minios-session-state /run/initramfs/minios-session-state; do
            [ -f "$STATE" ] && break
        done
        [ -f "$STATE" ] || return 0
        CONF=$(sed -n 's/^CONF=//p' "$STATE")
        SESSION=$(sed -n 's/^SESSION=//p' "$STATE")
        if [ ! -f "$CONF" ] && [ -f "/run/initramfs$CONF" ]; then
            CONF="/run/initramfs$CONF"
        fi
    fi
    [ -n "$CONF" ] && [ -n "$SESSION" ] && [ -f "$CONF" ] || return 1
    grep -qE '/(run/initramfs/)?memory/changes ' /proc/mounts 2>/dev/null && return 1

    if [ "$SHUTDOWN_MODE" = native ] && [ -n "$SHUTDOWN_BOOT_STATE" ] &&
        grep -q ' /memory/data iso9660 ' /proc/mounts &&
        grep -q ' /memory/perch ext4 ' /proc/mounts; then
        reopen_native_metadata || return 1
    fi
    TMP=$(mktemp "${CONF}.tmp.XXXXXX") || return 1
    chmod "$(stat -c %a "$CONF")" "$TMP" || { rm -f "$TMP"; return 1; }
    awk -v id="$SESSION" '
        /^running=/ { next }
        index($0, "session_state[" id "]=") == 1 { next }
        { print }
    ' "$CONF" >"$TMP" || return 1
    echo "session_state[$SESSION]=clean" >>"$TMP" || return 1

    JSON="$(dirname "$CONF")/session.json"
    JSON_TMP=""
    if command -v jq >/dev/null 2>&1 && [ -f "$JSON" ]; then
        JSON_TMP=$(mktemp "${JSON}.tmp.XXXXXX") || { rm -f "$TMP"; return 1; }
        chmod "$(stat -c %a "$JSON")" "$JSON_TMP" || { rm -f "$TMP" "$JSON_TMP"; return 1; }
        jq --arg id "$SESSION" \
            'del(.running) | .sessions[$id].state = "clean"' \
            "$JSON" >"$JSON_TMP" || { rm -f "$TMP" "$JSON_TMP"; return 1; }
        sync
    fi
    rm -f "$JSON" || { rm -f "$TMP" "$JSON_TMP"; return 1; }
    sync
    mv -f "$TMP" "$CONF" || { rm -f "$TMP" "$JSON_TMP"; return 1; }
    if [ -f "$JSON_TMP" ]; then
        mv -f "$JSON_TMP" "$JSON" || return 1
    fi
    [ -z "$STATE" ] || rm -f "$STATE"
    sync
)

# $1=dir
umount_all() {
    tac /proc/mounts | cut -d " " -f 2 | grep "^$1" | while read LINE; do
        umount "$LINE" 2>/dev/null
        detach_free_loops
    done
}

umount_changes_top() {
    local TARGET
    for TARGET in /oldroot/run/initramfs/memory/changes \
        /oldsys/run/initramfs/memory/changes /run/initramfs/memory/changes \
        /memory/changes; do
        grep -q " $TARGET " /proc/mounts 2>/dev/null || continue
        umount "$TARGET" 2>/dev/null || return 1
    done
}

SQUASHFS_SAVE_FAILED=0
SQUASHFS_METADATA_FINALIZED=0
DYNBLK_DETACH_FAILED=0
DYNBLK_DRAIN_FAILED=0
ENCRYPTION_DETACH_FAILED=0
verify_shutdown_squashfs_save || SQUASHFS_SAVE_FAILED=1

echo -e "${WHITE}[${GREEN}*${WHITE}]${RESET} Detaching loop devices..."
if command -v mdev >/dev/null 2>&1; then
    mdev -s 2>/dev/null || true
fi
detach_free_loops

echo -e "${WHITE}[${GREEN}*${WHITE}]${RESET} Unmounting union filesystem..."
umount_all /oldroot

# Remember from which device we are started, so we can eject it later
DEVICE="$(cat /proc/mounts | grep -E '/(memory|initramfs/memory)/data' | grep /dev/ | head -n1 | cut -d " " -f 1)"

echo -e "${WHITE}[${GREEN}*${WHITE}]${RESET} Relocating blocking mounts..."
NR=100
tac /proc/mounts | cut -d " " -f 2 | grep "^/oldroot/" | while read LINE; do
    NR=$((NR + 1))
    mkdir -p /move/$NR
    mount --move "$LINE" /move/$NR 2>/dev/null
    umount /oldroot 2>/dev/null
done

echo -e "${WHITE}[${GREEN}*${WHITE}]${RESET} Clearing remaining mounts..."
for i in 1 2 3 4; do
    for d in $(ls -1 /move 2>/dev/null | sort); do
        umount_all /move/$d
    done
done

echo -e "${WHITE}[${GREEN}*${WHITE}]${RESET} Unmounting memory filesystem..."
umount_changes_top || ENCRYPTION_DETACH_FAILED=1
detach_shutdown_encryption || ENCRYPTION_DETACH_FAILED=1
umount_all /oldroot/run/initramfs/memory/changes
umount_all /oldsys/run/initramfs/memory/changes
umount_all /run/initramfs/memory/changes
umount_all /memory/changes
if resolve_shutdown_persistence && { [ "$SHUTDOWN_MODE" = dynblk ] || [ "$SHUTDOWN_MODE" = vmdk ]; } && [ -d /sys/module/dynblk ]; then
    echo -e "${WHITE}[${GREEN}*${WHITE}]${RESET} Detaching DynBlk persistence..."
fi
detach_shutdown_dynblk || DYNBLK_DETACH_FAILED=1
if [ -d /sys/module/dynblk ]; then
    echo -e "${WHITE}[${GREEN}*${WHITE}]${RESET} Draining remaining DynBlk devices..."
fi
drain_remaining_dynblk || DYNBLK_DRAIN_FAILED=1
if [ "$SQUASHFS_SAVE_FAILED" -eq 0 ] && [ "$ENCRYPTION_DETACH_FAILED" -eq 0 ] && [ "$DYNBLK_DETACH_FAILED" -eq 0 ] && \
        [ "$DYNBLK_DRAIN_FAILED" -eq 0 ] && [ "$SQUASHFS_METADATA_FINALIZED" -eq 0 ]; then
    mark_persistence_session_clean || echo "MiniOS: could not finalize persistence session metadata." >/dev/console
fi
umount_all /oldroot/run/initramfs/memory
umount_all /oldsys/run/initramfs/memory
umount_all /run/initramfs/memory
umount_all /memory
close_owned_crypt

# Eject CD/DVD if booted from optical media
for i in $(cat /proc/sys/dev/cdrom/info 2>/dev/null | grep "^drive name:" | awk '{print $3}'); do
    if [ "$DEVICE" = "/dev/$i" ]; then
        echo -e "${WHITE}[${YELLOW}!${WHITE}]${RESET} Ejecting optical drive ${CYAN}/dev/$i${RESET}..."
        eject -r /dev/$i 2>/dev/null || eject /dev/$i 2>/dev/null || true
        echo -e "${WHITE}[${YELLOW}!${WHITE}]${RESET} CD/DVD tray will close in 6 seconds..."
        sleep 6
        eject -t /dev/$i 2>/dev/null || true
    fi
done

if [ "$SHUTDOWN_TYPE" = "reboot" ]; then
    echo -e "${WHITE}[${GREEN}OK${WHITE}]${RESET} System prepared for reboot"
else
    echo -e "${WHITE}[${GREEN}OK${WHITE}]${RESET} System prepared for shutdown"
fi
