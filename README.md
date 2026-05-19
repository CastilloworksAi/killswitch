# KillSwitch v3

**A multi-OS, multi-tier data destruction framework — proof of concept.**

> "I haven't tested the NUCLEAR tier because I don't want to cut my own head off."
> — The author

Built by [castilloworks.ai](https://castilloworks.ai)

---

## What this is

KillSwitch is a data sanitization toolkit designed to permanently destroy data on a machine before disposal, decommissioning, or in a privacy emergency. It covers four operating systems across five destruction tiers.

This is a **proof of concept release**. The NUCLEAR tier scripts have been written, reviewed for correctness, and patched — but have not been executed on live hardware. The lower tiers (LITE through EXTREME) are architectural stubs open for community contribution.

**Read everything before you run anything.**

---

## Operating Systems

| OS | Folder |
|---|---|
| Linux | `/linux` |
| macOS | `/macos` |
| Windows | `/windows` |
| ChromeOS | `/chromeos` |

---

## Tiers

| Tier | Status | What it targets |
|---|---|---|
| **LITE** | Stub — open for contribution | User files, browser data, basic traces |
| **PRO** | Stub — open for contribution | LITE + logs, temp files, swap |
| **CORPORATE** | Stub — open for contribution | PRO + free space overwrite, audit trails |
| **EXTREME** | Stub — open for contribution | CORPORATE + multi-pass overwrite, shadow copies |
| **NUCLEAR** | Written + reviewed — **untested on live hardware** | Full disk wipe, boot destruction, firmware/NVRAM, self-destruct |

---

## Safety mechanism

Every NUCLEAR script defaults to **TEST MODE**. Nothing destructive runs unless you explicitly pass `--live`.

```bash
# Safe — prints what it would do, touches nothing
bash KillSwitch_Linux_NUCLEAR.sh

# Live — irreversible, no recovery
bash KillSwitch_Linux_NUCLEAR.sh --live
```

**Windows exception: runs immediately upon execution as Administrator. Read the script first.**

---

## NUCLEAR — What each script does and why it works

### Linux

**Wipe sequence:**
1. `swapoff -a` + `drop_caches` — flushes all in-memory data to prevent RAM artifacts
2. Swap partitions wiped with `dd urandom` before disk wipe
3. 3-pass disk wipe (`urandom → zero → urandom`) on all detected devices — covers SATA (`sd`), NVMe (`nvme`), eMMC (`mmcblk`), virtio (`vd`), and IDE (`hd`)
4. MBR + first 100MB overwritten separately — destroys all partition tables and boot sectors
5. EFI variables cleared via `chattr -i` + deletion (removes immutable flag first)
6. GRUB and `/boot` overwritten + deleted
7. Logs, journal, shell history, cache wiped
8. Self-deletes, `sync`, then `echo o > /proc/sysrq-trigger` — forced immediate power off, no shutdown hooks run

**Why it's unrecoverable:** Three passes of random data on modern SSDs and HDDs renders magnetic/flash data forensically unrecoverable. Partition table and bootloader destruction means no entry point for recovery tools. EFI variable wipe removes stored boot device preferences and platform keys.

**Known limitation:** Requires root. EFI variable wipe may still fail on some locked firmware implementations.

---

### macOS

**Wipe sequence:**
1. Secure Enclave / xART key erasure via `xartutil --erase-all` — **most critical step**: destroys the hardware encryption key, making all encrypted data permanently unreadable regardless of what else succeeds
2. **Intel Macs:** 3-pass `dd urandom` on all detected disks + `diskutil secureErase 4` (7-pass DOD wipe)
3. **Apple Silicon (M1/M2/M3/M4):** APFS container destruction via `diskutil apfs deleteContainer` + `dd urandom` overwrite
4. NVRAM cleared via `nvram -c`
5. Preboot volume wiped
6. User data, caches, logs, shell history deleted
7. FileVault disabled, `sync`, `halt -q`

**Why it's unrecoverable (Intel):** 3-pass random + 7-pass DOD wipe covers all data layers. NVRAM clear removes boot preferences and stored keys.

**Why it's unrecoverable (Apple Silicon):** The internal SSD uses hardware encryption tied to the Secure Enclave. Once `xartutil --erase-all` destroys the encryption key, the ciphertext on the drive is permanently meaningless — even with physical access to the NAND chips. This is the same mechanism Apple uses in their own Erase All Content and Settings feature.

**Known limitation:** `xartutil` may require SIP disabled or Recovery OS. Apple Silicon full internal wipe from a running OS is limited by design — for 100% completion, use DFU mode + Apple Configurator 2. The encryption key destruction still renders data unrecoverable in practice.

---

### Windows

**Wipe sequence:**
1. Volume Shadow Copy destruction — `vssadmin` + `wmic` dual approach eliminates all restore points
2. Hibernation disabled — removes `hiberfil.sys` (contains full RAM snapshot)
3. Pagefile wipe scheduled at shutdown via registry (`ClearPageFileAtShutdown`)
4. All user profiles deleted via `takeown` + `icacls` + `rd /s /q`
5. All Windows event logs cleared via `wevtutil`
6. Registry forensic trails wiped (RecentDocs, RunMRU, TypedPaths, UserAssist)
7. Free space overwritten on all drives via `cipher /w` (3-pass DOE standard)
8. PowerShell cryptographic RNG fill — additional random pass on all fixed drives
9. `diskpart`: partition table removed from disk 0 (system), full zero wipe (`clean all`) on disks 1+
10. Self-deletes, forced shutdown

**Why it's unrecoverable:** VSS destruction eliminates shadow copy recovery. Cipher /w + PowerShell RNG fill covers all unallocated space. Partition table removal on the system disk makes it unbootable and structurally unreadable without forensic tools. Secondary drives are fully zeroed.

**Known limitation:** The system drive (C:) cannot be sector-wiped while Windows is running from it. `diskpart clean` removes the partition table but does not overwrite every sector. For complete C: wipe, boot from external media and run `diskpart clean all` manually. This script destroys all accessible data and makes the system non-functional — it just cannot guarantee zero-fill at the sector level on the boot drive.

---

### ChromeOS

**Wipe sequence:**
1. Auto-detects storage type — NVMe (`/dev/nvme0n1`) or eMMC (`/dev/mmcblk0`)
2. 3-pass `dd urandom` wipe on detected storage device
3. TPM cleared via `tpmc clear` + NV index removal — removes all stored keys and certificates
4. Firmware overwrite via `flashrom` — generates random data matching chip size, writes it (requires hardware write protection disabled)
5. Embedded controller reboot via `ectool reboot_ec`
6. User data, logs, history wiped
7. Self-deletes, `sync`, force reboot via sysrq

**Why it's unrecoverable:** 3-pass random wipe + TPM key destruction eliminates both data and the cryptographic keys needed to interpret it. Firmware overwrite prevents OS-level recovery tools from loading.

**Known limitation:** Requires Developer Mode. Most commands are blocked in standard consumer ChromeOS. Hardware write protection (WP screw or CR50 chip) must be physically disabled for firmware wipe — `flashrom` will fail silently otherwise. Script detects and reports this.

---

## Running in test mode first (recommended)

Every NUCLEAR script runs a safe simulation when called without `--live`. On Linux and ChromeOS it also prints what hardware it detected so you know what would be targeted before committing.

```bash
# See what the script detects on your system without touching anything
bash KillSwitch_Linux_NUCLEAR.sh
bash KillSwitch_ChromeOS_NUCLEAR.sh
```

---

## Legitimate use cases

- Wiping a personal device before selling or donating
- Decommissioning corporate or leased hardware
- Emergency privacy destruction
- Security research and forensic testing
- Understanding OS-level data destruction mechanisms

---

## Contributing

The lower tiers (LITE through EXTREME) are open stubs. Contributions welcome across all four OS platforms.

**Priority targets:**
- Linux LITE → EXTREME implementation
- macOS LITE → EXTREME implementation
- Windows LITE → EXTREME (PowerShell preferred over batch)
- VM-based testing of NUCLEAR behavior on any platform
- Apple Silicon DFU mode companion script

---

## Disclaimer

This software is provided for educational and research purposes. You are solely responsible for any use of these scripts. The author accepts no liability for data loss, hardware damage, or any other consequence. Do not run any script on hardware you do not own or have explicit authorization to wipe.

---

## License

MIT — free to use, modify, and share with attribution.

---

*KillSwitch v3 — castilloworks.ai*
