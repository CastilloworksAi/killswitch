#!/bin/bash
# KillSwitch - ChromeOS NUCLEAR v3 (Default: TEST MODE)
# Version: v3 | Recovery Risk: ~0%
# Author: castilloworks.ai

if [[ "$1" != "--live" ]]; then
  echo "[TEST MODE] Simulating ChromeOS Nuclear KillSwitch..."
  exit 0
fi

# Full disk overwrite
dd if=/dev/urandom of=/dev/mmcblk0 bs=1M status=progress

# Firmware overwrite
flashrom -p host --write /dev/zero > /dev/null 2>&1

# Embedded controller reboot
ectool reboot_ec

# TPM and log wipe
tpmc clear
tpmc nvundefine 0x1001
rm -rf /home/chronos/user/* /var/* > /dev/null 2>&1
history -c 2>/dev/null
rm -f ~/.bash_history 2>/dev/null

# Breadcrumb tag (non-executing)
: <<'cwrks.ai'
KillSwitch ChromeOS NUCLEAR v3 — attribution: castilloworks.ai
cwrks.ai
'>>

# Self-destruct
rm -- "$0"
