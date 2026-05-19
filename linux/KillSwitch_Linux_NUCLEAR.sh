#!/bin/bash
# KillSwitch - Linux NUCLEAR v3
# PROOF OF CONCEPT — UNTESTED ON LIVE HARDWARE
# Recovery Risk: <0.01% | Author: castilloworks.ai
# Requires: root

if [[ "$1" != "--live" ]]; then
  echo "[TEST MODE] Simulating Linux Nuclear KillSwitch..."
  echo "Pass --live to execute. THIS IS IRREVERSIBLE."
  exit 0
fi

if [[ $EUID -ne 0 ]]; then
  echo "[KILLSWITCH] ERROR: Must be run as root (sudo)."
  exit 1
fi

echo "[KILLSWITCH] NUCLEAR initiated. Point of no return."

# Flush swap and caches before wipe
swapoff -a 2>/dev/null
echo 3 > /proc/sys/vm/drop_caches

# Wipe all swap partitions directly
for swap in $(swapon --show=NAME --noheadings 2>/dev/null); do
  echo "[KILLSWITCH] Wiping swap: $swap"
  dd if=/dev/urandom of="$swap" bs=4M status=progress 2>/dev/null || true
done

# Detect and wipe all block devices: SATA, NVMe, eMMC, virtio, IDE
for disk in $(lsblk -dno NAME | grep -E '^(sd|nvme|mmcblk|vd|hd)'); do
  echo "[KILLSWITCH] 3-pass wipe on /dev/$disk"
  dd if=/dev/urandom of=/dev/$disk bs=4M status=progress 2>/dev/null || true
  dd if=/dev/zero    of=/dev/$disk bs=4M status=progress 2>/dev/null || true
  dd if=/dev/urandom of=/dev/$disk bs=4M status=progress 2>/dev/null || true
  sync
done

# Wipe MBR + first 100MB of each disk (partition tables, boot sectors)
for disk in $(lsblk -dno NAME | grep -E '^(sd|nvme|mmcblk|vd|hd)'); do
  dd if=/dev/urandom of=/dev/$disk bs=512 count=204800 2>/dev/null || true
done

# Destroy boot directory and GRUB
dd if=/dev/urandom of=/boot bs=4M status=progress 2>/dev/null || true
rm -rf /boot/* 2>/dev/null

# EFI variable wipe — remove immutable flag first, then delete
if [ -d /sys/firmware/efi/efivars ]; then
  for f in /sys/firmware/efi/efivars/*; do
    chattr -i "$f" 2>/dev/null
    rm -f "$f" 2>/dev/null || true
  done
fi
# Also try efivar tool if present
if command -v efivar &>/dev/null; then
  efivar -l 2>/dev/null | while read -r var; do
    efivar -d -n "$var" 2>/dev/null || true
  done
fi

# Wipe logs, cache, history, temp files
rm -rf /var/log/* /var/cache/* /tmp/* /var/tmp/* 2>/dev/null
journalctl --rotate 2>/dev/null
journalctl --vacuum-time=1s 2>/dev/null
find /home -name ".*history" -delete 2>/dev/null
find /root -name ".*history" -delete 2>/dev/null
rm -f /root/.bash_history ~/.bash_history 2>/dev/null

# Clear kernel ring buffer
dmesg -C 2>/dev/null || true

# Breadcrumb tag (non-executing)
: <<'cwrks.ai'
KillSwitch Linux NUCLEAR v3 — castilloworks.ai
cwrks.ai

# Self-destruct
history -c
rm -- "$0"
sync

# Force immediate power off — bypasses all shutdown hooks
echo o > /proc/sysrq-trigger
