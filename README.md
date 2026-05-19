# KillSwitch v3

> "I haven't tested the NUCLEAR tier because I don't want to cut my own head off."

Built by [castilloworks.ai](https://castilloworks.ai)

---

KillSwitch is a data destruction toolkit. You run it on a machine you're done with — before you sell it, hand it back to a lease, decommission it, or just need it gone cleanly. It covers Linux, macOS, Windows, and ChromeOS, and it comes in five tiers from a basic user-data wipe up to scorched earth.

This is a proof of concept. The NUCLEAR tier is written and has been reviewed for correctness, but I have not run it on live hardware. Deliberately. The lower tiers (LITE through EXTREME) are stubs — the architecture is laid out, the implementation is open for community contribution.

If you're here to read the code, understand what it does, or help build it out, welcome. If you're about to run NUCLEAR on something, make sure you know what you're doing and that you've read this top to bottom first.

---

## Structure

Four folders, one per OS. Five tiers per OS.

```
linux/      macOS/      windows/      chromeos/
  LITE        LITE        LITE          LITE
  PRO         PRO         PRO           PRO
  CORPORATE   CORPORATE   CORPORATE     CORPORATE
  EXTREME     EXTREME     EXTREME       EXTREME
  NUCLEAR     NUCLEAR     NUCLEAR       NUCLEAR
```

| Tier | Status | Scope |
|---|---|---|
| LITE | Stub | User files, browser data, surface traces |
| PRO | Stub | LITE + swap, logs, temp files |
| CORPORATE | Stub | PRO + free space overwrite, audit trails |
| EXTREME | Stub | CORPORATE + multi-pass overwrite, shadow copies |
| NUCLEAR | Written, reviewed, untested | Full disk, boot, firmware, NVRAM, self-destruct |

---

## Before you run anything

Every NUCLEAR script defaults to test mode. Without `--live` it prints what it would do and exits — nothing is touched.

```bash
bash KillSwitch_Linux_NUCLEAR.sh           # safe, shows detected hardware
bash KillSwitch_Linux_NUCLEAR.sh --live    # live, irreversible
```

Run without `--live` first. On Linux and ChromeOS it will tell you exactly which storage devices it detected so there are no surprises.

**Windows is the exception.** The `.bat` file executes as soon as you run it as Administrator. Read it before you double-click anything.

---

## How NUCLEAR works, per OS

### Linux

The script starts by disabling swap and flushing the kernel cache — that clears RAM artifacts before anything else runs. Swap partitions get wiped separately with `dd urandom` first, then the main loop detects every block device on the system: SATA (`sd`), NVMe (`nvme`), eMMC (`mmcblk`), virtio (`vd`), and IDE (`hd`). Each one gets three passes — random, zero, random. After the loop, the MBR and the first 100MB of each disk get another targeted pass to make sure partition tables and boot sectors are gone regardless of what the loop caught.

EFI variables are cleared by stripping the immutable flag off each file in `/sys/firmware/efi/efivars/` with `chattr -i` before deleting them. Skipping that step is a common mistake — the files are write-protected by default and the deletion silently fails without it.

The boot directory gets overwritten with `dd urandom` then deleted. Logs, journal, shell history, and cache are wiped. The script deletes itself, calls `sync`, and then `echo o > /proc/sysrq-trigger` — an immediate forced power-off that bypasses every shutdown hook so nothing can write anything back.

**Limitation:** Requires root. On some hardware with locked firmware, EFI variable deletion will fail silently even with the immutable flag stripped.

---

### macOS

The most important step happens first: `xartutil --erase-all`. On any Mac with a T2 chip or Apple Silicon, the internal SSD is hardware-encrypted and the key lives in the Secure Enclave. Destroying that key makes the ciphertext on the drive permanently unreadable — even if someone physically removes the NAND and puts it in another machine, they have garbage. That one command is arguably more thorough than any amount of disk overwriting.

From there, the script branches based on architecture. On Intel Macs it dynamically detects all connected disks, does a 3-pass `dd urandom` wipe on each, then runs `diskutil secureErase 4` — a 7-pass DOD wipe — as a second layer. On Apple Silicon it destroys all APFS containers via `diskutil apfs deleteContainer` and overwrites the internal disk with `dd urandom`. NVRAM is cleared, the Preboot volume is wiped, user data and logs are deleted, and the machine is halted.

**Limitation:** `xartutil` requires either SIP disabled or running from Recovery OS — it may fail silently from a standard boot. For Apple Silicon, a complete internal SSD wipe from a running OS isn't possible by design; the encryption key destruction is what matters, and that holds. If you need 100% certainty on Apple Silicon internal storage, use DFU mode with Apple Configurator 2.

---

### Windows

Windows is the messiest platform to wipe from a running session because the OS actively holds locks on its own critical files. The script works around this methodically.

Shadow copies are destroyed first using both `vssadmin` and `wmic` — two separate calls because neither one is fully reliable on all Windows versions. Hibernation is disabled and `hiberfil.sys` is gone. The pagefile can't be deleted while Windows is running, so instead the script sets `ClearPageFileAtShutdown` in the registry — it gets wiped on the forced shutdown at the end.

All user profiles are taken over with `takeown`, permissions are reset, and they're removed with `rd /s /q` (not `del` — `del` leaves directories behind). Every Windows event log is cleared via `wevtutil`. Registry keys that track recently opened files, typed paths, run history, and user activity are deleted. Free space on every available drive is overwritten with `cipher /w` — the built-in 3-pass DOE standard — followed by a PowerShell pass using a cryptographic RNG to fill remaining space.

At the end, `diskpart` removes the partition table from disk 0 and runs `clean all` (full sector zero wipe) on any secondary drives. The script deletes itself and forces an immediate shutdown.

**Limitation:** Disk 0 (the drive Windows boots from) cannot be sector-wiped while the OS is running. `diskpart clean` removes the partition table and makes it unbootable, but it doesn't overwrite every sector. Everything accessible gets destroyed — it's the raw disk blocks underneath the running OS that can't be reached. For a complete C: wipe, boot from external media and run `diskpart clean all` against disk 0.

---

### ChromeOS

ChromeOS is locked down by default. This script only works in Developer Mode — in standard consumer mode most of these commands will be blocked without any error message. That's the first thing to verify.

The script detects storage type automatically: NVMe (`/dev/nvme0n1`) on newer Chromebooks, eMMC (`/dev/mmcblk0`) on older ones. Whatever it finds gets three passes of `dd urandom`. The TPM is cleared with `tpmc clear` and the NV index is removed, which wipes stored keys and certificates. User data, logs, and history are deleted.

For firmware: the script checks the chip size via `flashrom`, generates a random-data image of that exact size, and writes it. This requires hardware write protection to be physically disabled — either the WP screw or the CR50 security chip. If write protection is on, `flashrom` will fail. The script checks for this and reports it rather than silently continuing. The embedded controller is rebooted via `ectool reboot_ec`. The script self-deletes and triggers a force reboot.

**Limitation:** Developer Mode required. Hardware write protection must be physically disabled for firmware wipe. NVMe detection was added in this version — older script versions only targeted eMMC and would miss the storage device entirely on newer Chromebooks.

---

## Contributing

The four NUCLEAR scripts are the foundation. What's missing is everything between doing nothing and going nuclear — the LITE through EXTREME tiers are empty shells waiting for implementation.

If you have solid knowledge of data sanitization on any of these platforms, contributions are open. PowerShell is preferred over batch for any new Windows work. VM testing of NUCLEAR behavior on any platform would be valuable — it can't replicate firmware paths but it can validate the rest of the logic before anyone runs it on real hardware.

An Apple Silicon DFU mode companion script that walks through the Configurator 2 process would round out the macOS side properly.

---

## Disclaimer

These scripts will destroy data. Run them on hardware you own and intend to wipe. Don't run them on anything else. The author is not responsible for what you do with this.

---

MIT License — castilloworks.ai
