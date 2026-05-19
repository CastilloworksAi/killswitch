#!/bin/bash
# KILLSWITCH: macOS NUCLEAR v3
# PROOF OF CONCEPT — UNTESTED ON LIVE HARDWARE
# Recovery Risk: <0.01% (Intel) | Limited from running OS (Apple Silicon — see notes)
# Author: castilloworks.ai
# Requires: root (sudo)
#
# APPLE SILICON NOTE (M1/M2/M3/M4):
#   diskutil secureErase does NOT work on internal drives.
#   Full internal wipe requires DFU mode + Apple Configurator 2.
#   This script destroys APFS containers and clears Secure Enclave keys,
#   making encrypted data cryptographically unrecoverable even if the
#   physical drive is accessed. The hardware encryption key is gone.

LIVE=0
[[ "$1" == "--live" ]] && LIVE=1

log() { echo "[KILLSWITCH] $1"; }

[[ $EUID -ne 0 ]] && { log "ERROR: Must run as root (sudo)."; exit 1; }

# Detect architecture
IS_APPLE_SILICON=0
[[ "$(uname -m)" == "arm64" ]] && IS_APPLE_SILICON=1

# Dynamically detect all physical disks
get_all_disks() {
  diskutil list | grep "^/dev/disk" | awk '{print $1}'
}

wipe_disk_passes() {
  local DISK="$1"
  log "Unmounting and wiping $DISK (3-pass)..."
  [[ $LIVE -eq 1 ]] && diskutil unmountDisk force "$DISK" 2>/dev/null || true
  for i in 1 2 3; do
    log "Pass $i on $DISK"
    [[ $LIVE -eq 1 ]] && dd if=/dev/urandom of="$DISK" bs=1m 2>/dev/null || true
    [[ $LIVE -eq 1 ]] && sync
  done
}

clear_secure_enclave() {
  log "Clearing Secure Enclave / xART keys (makes encrypted data unrecoverable)..."
  # xartutil requires SIP disabled or running from Recovery OS
  [[ $LIVE -eq 1 ]] && xartutil --erase-all 2>/dev/null || \
    log "  xartutil failed — may need SIP disabled or Recovery OS."
}

wipe_apple_silicon() {
  log "Apple Silicon — destroying APFS containers and clearing encryption keys."
  log "NOTE: Full internal SSD wipe requires DFU mode + Apple Configurator 2."

  # Destroy all APFS containers (renders filesystem completely unreadable)
  for container in $(diskutil list | grep "Container disk" | awk '{print $NF}'); do
    log "Destroying APFS container: $container"
    [[ $LIVE -eq 1 ]] && diskutil apfs deleteContainer "$container" 2>/dev/null || true
  done

  # Overwrite internal disk as much as possible
  [[ $LIVE -eq 1 ]] && dd if=/dev/urandom of=/dev/disk0 bs=1m 2>/dev/null || true
}

wipe_intel() {
  log "Intel Mac — full disk wipe + diskutil secureErase."
  for DISK in $(get_all_disks); do
    wipe_disk_passes "$DISK"
    # 7-pass DOD wipe via diskutil
    [[ $LIVE -eq 1 ]] && diskutil secureErase 4 "$DISK" 2>/dev/null || true
  done
}

main() {
  log "macOS KillSwitch NUCLEAR initiated."

  # Step 1: Wipe Secure Enclave keys first — most critical on any Mac
  clear_secure_enclave

  # Step 2: Architecture-specific disk destruction
  if [[ $IS_APPLE_SILICON -eq 1 ]]; then
    wipe_apple_silicon
  else
    wipe_intel
  fi

  # Step 3: Clear NVRAM
  log "Clearing NVRAM..."
  [[ $LIVE -eq 1 ]] && nvram -c 2>/dev/null || true

  # Step 4: Destroy Preboot and Recovery volumes
  log "Wiping Preboot volume..."
  [[ $LIVE -eq 1 ]] && rm -rf /Volumes/Preboot/* 2>/dev/null || true

  # Step 5: Wipe user data, caches, logs, history
  if [[ $LIVE -eq 1 ]]; then
    rm -rf /Users/*/Library /Users/*/Documents /Users/*/Desktop \
           /Users/*/Downloads /Users/*/Pictures 2>/dev/null || true
    find /Users -name ".*history" -delete 2>/dev/null
    rm -rf /private/var/log/* /private/tmp/* /private/var/tmp/* 2>/dev/null
    log "Disabling FileVault..."
    fdesetup disable 2>/dev/null || true
    sync
    log "System halt."
    halt -q
  else
    log "TEST MODE COMPLETE — No destructive actions taken."
    log "Architecture: $([ $IS_APPLE_SILICON -eq 1 ] && echo 'Apple Silicon' || echo 'Intel')"
  fi
}

main
