#!/bin/bash
# KillSwitch - Linux NUCLEAR v3 (Default: TEST MODE)
# Version: v3 | Recovery Risk: ~0.01%
# Author: castilloworks.ai

if [[ "$1" != "--live" ]]; then
  echo "[TEST MODE] Simulating Linux Nuclear KillSwitch..."
  exit 0
fi

# Disable swap and clear caches
swapoff -a
echo 3 > /proc/sys/vm/drop_caches

# Iterate over all disks and wipe them
for disk in $(lsblk -dno NAME | grep -E 'sd|nvme'); do
  dd if=/dev/urandom of=/dev/$disk bs=1M status=progress
done

# Overwrite boot directory and destroy GRUB
dd if=/dev/urandom of=/boot bs=1M status=progress
rm -rf /boot/*

# BIOS/UEFI kill (may fail silently if unsupported)
if [ -d /sys/firmware/efi ]; then
  rm -rf /sys/firmware/efi/efivars/*
fi

# Wipe system logs and user trace
rm -rf /var/* /var/log/* > /dev/null 2>&1
history -c
rm -f ~/.bash_history

# Breadcrumb tag (non-executing)
: <<'cwrks.ai'
KillSwitch Linux NUCLEAR v3 — attribution: castilloworks.ai
cwrks.ai
'>>

# Final purge and forced system kill
rm -- "$0"
sync
echo o > /proc/sysrq-trigger
