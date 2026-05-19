#!/bin/bash
# KillSwitch - ChromeOS NUCLEAR v3
# PROOF OF CONCEPT — UNTESTED ON LIVE HARDWARE
# Recovery Risk: ~0% (with HW WP disabled) | Author: castilloworks.ai
# Requires: Developer Mode enabled, root, crosh/VT2 terminal
#
# HARDWARE WRITE PROTECTION NOTE:
#   Firmware wipe requires physical HW WP disabled (WP screw or CR50 command).
#   Without it, flashrom will fail silently. All other wipe steps still execute.

if [[ "$1" != "--live" ]]; then
  echo "[TEST MODE] Simulating ChromeOS Nuclear KillSwitch..."
  echo ""
  echo "REQUIREMENTS CHECKLIST:"
  echo "  [?] Developer Mode enabled (Esc+Refresh+Power at boot)"
  echo "  [?] Running from crosh (Ctrl+Alt+T) or VT2 (Ctrl+Alt+F2) as root"
  echo "  [?] Hardware write protection disabled (optional — needed for firmware wipe)"
  echo ""
  echo "DEVICE DETECTION (what would be wiped):"
  [ -b /dev/nvme0n1 ] && echo "  Storage: NVMe (/dev/nvme0n1)" || true
  [ -b /dev/mmcblk0 ] && echo "  Storage: eMMC (/dev/mmcblk0)" || true
  exit 0
fi

if [[ $EUID -ne 0 ]]; then
  echo "[KILLSWITCH] ERROR: Must be run as root."
  exit 1
fi

echo "[KILLSWITCH] ChromeOS NUCLEAR initiated."

# Detect storage device — NVMe (newer Chromebooks) or eMMC (older)
DISK=""
if [ -b /dev/nvme0n1 ]; then
  DISK="/dev/nvme0n1"
  echo "[KILLSWITCH] NVMe storage detected: $DISK"
elif [ -b /dev/mmcblk0 ]; then
  DISK="/dev/mmcblk0"
  echo "[KILLSWITCH] eMMC storage detected: $DISK"
else
  echo "[KILLSWITCH] ERROR: No supported storage device found."
  exit 1
fi

# 3-pass disk wipe
for pass in 1 2 3; do
  echo "[KILLSWITCH] Disk wipe pass $pass/3 on $DISK..."
  dd if=/dev/urandom of=$DISK bs=4M status=progress 2>/dev/null || true
  sync
done

# TPM wipe — removes all stored keys
echo "[KILLSWITCH] Clearing TPM..."
tpmc clear 2>/dev/null || true
tpmc nvundefine 0x1001 2>/dev/null || true

# Firmware overwrite — only works if HW WP is disabled
# Creates a random-data image matching the chip size, then writes it
if command -v flashrom &>/dev/null; then
  echo "[KILLSWITCH] Attempting firmware overwrite..."
  CHIP_SIZE_KB=$(flashrom -p host 2>/dev/null | grep -oP '\d+(?=\s*kB)' | tail -1)
  if [ -n "$CHIP_SIZE_KB" ]; then
    dd if=/dev/urandom bs=1024 count="$CHIP_SIZE_KB" of=/tmp/ks_fw.bin 2>/dev/null
    flashrom -p host --write /tmp/ks_fw.bin 2>/dev/null && \
      echo "[KILLSWITCH] Firmware wiped." || \
      echo "[KILLSWITCH] Firmware wipe failed — hardware write protection likely enabled."
    rm -f /tmp/ks_fw.bin
  else
    echo "[KILLSWITCH] Could not determine chip size — firmware wipe skipped."
  fi
else
  echo "[KILLSWITCH] flashrom not found — firmware wipe skipped."
fi

# Reboot embedded controller
ectool reboot_ec 2>/dev/null || true

# User data and logs
rm -rf /home/chronos/user/* /home/chronos/.config 2>/dev/null
rm -rf /var/log/* /tmp/* /var/tmp/* 2>/dev/null
history -c 2>/dev/null
rm -f ~/.bash_history 2>/dev/null

# Breadcrumb tag (non-executing)
: <<'cwrks.ai'
KillSwitch ChromeOS NUCLEAR v3 — castilloworks.ai
cwrks.ai

# Self-destruct
rm -- "$0"
sync

# Force reboot
echo b > /proc/sysrq-trigger 2>/dev/null || reboot -f
