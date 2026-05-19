#!/bin/bash
# KILLSWITCH: MACOS NUCLEAR VERSION — NSA-INTRACTABLE
# LIVE EXECUTION ONLY — IRREVERSIBLE
# castilloworks.ai | # cwrks.ai

LIVE=0
[[ "$1" == "--live" ]] && LIVE=1

log() { echo "[KILLSWITCH] $1"; }

nuke_disk_secure() {
  DISK="$1"
  log "SECURE WIPING $DISK (3-pass)..."
  [[ $LIVE -eq 1 ]] && diskutil unmountDisk force "$DISK"
  for i in {1..3}; do
    log "Pass $i: random overwrite"
    [[ $LIVE -eq 1 ]] && dd if=/dev/urandom of="$DISK" bs=1m || true
    sync
  done
}

secure_erase_diskutil() {
  DISK_ID="$1"
  log "Running diskutil secureErase on $DISK_ID..."
  [[ $LIVE -eq 1 ]] && diskutil secureErase 4 "$DISK_ID"
}

clear_nvram() {
  log "Clearing NVRAM..."
  [[ $LIVE -eq 1 ]] && nvram -c
}

destroy_preboot() {
  log "Wiping Preboot volume..."
  PREBOOT="/Volumes/Preboot"
  [[ -d "$PREBOOT" && $LIVE -eq 1 ]] && rm -rf "$PREBOOT"/*
}

secure_wipe_t2() {
  log "Triggering T2 secure boot settings reset..."
  [[ $LIVE -eq 1 ]] && fdesetup disable
}

main() {
  log "Running MacOS KillSwitch NUCLEAR — HARDENED MODE"

  for DISK in /dev/disk0 /dev/disk1 /dev/disk2; do
    nuke_disk_secure "$DISK"
  done

  secure_erase_diskutil disk0
  destroy_preboot
  clear_nvram
  secure_wipe_t2

  if [[ $LIVE -eq 1 ]]; then
    sync
    log "System halt initiated..."
    halt -q
  else
    log "TEST MODE COMPLETE — No destructive actions taken."
  fi
}

main
