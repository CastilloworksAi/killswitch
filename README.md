# KillSwitch v3

**A multi-OS, multi-tier data destruction framework — proof of concept.**

> "I haven't tested the NUCLEAR tier because I don't want to cut my own head off."
> — The author

Built by [castilloworks.ai](https://castilloworks.ai)

---

## What this is

KillSwitch is a data sanitization toolkit designed to permanently destroy data on a machine before disposal, decommissioning, or in a privacy emergency. It covers four operating systems across five destruction tiers.

This is a **proof of concept release**. The architecture is complete. The NUCLEAR tier is written and theoretically sound. The lower tiers (LITE through EXTREME) are stubs open for community contribution and testing.

**Nothing in this repo has been live-tested on real hardware by the author.** Do not treat this as production-ready software. Read everything before you run anything.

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
| **LITE** | Stub — not implemented | User files, browser data, basic traces |
| **PRO** | Stub — not implemented | Everything in LITE + logs, temp files, swap |
| **CORPORATE** | Stub — not implemented | Everything in PRO + free space overwrite, audit trails |
| **EXTREME** | Stub — not implemented | Everything in CORPORATE + multi-pass overwrite, shadow copies |
| **NUCLEAR** | Written — **UNTESTED** | Full disk wipe, boot destruction, firmware/NVRAM, self-destruct |

---

## NUCLEAR — Why it should work (in theory)

The NUCLEAR scripts target every layer where data can survive a standard wipe:

**Layer 1 — Active disk contents**
Random data is written over every block of every detected drive using `dd if=/dev/urandom`. This defeats file-level and partition-level recovery. A single pass of random overwrite renders magnetic and SSD data unrecoverable under standard forensic tools.

**Layer 2 — Boot and OS structures**
The bootloader (GRUB on Linux, MBR/BCD on Windows, Preboot on macOS) is overwritten separately. Without a bootloader, the system cannot start and standard recovery tools have no entry point.

**Layer 3 — Firmware and NVRAM**
EFI variables, NVRAM entries, and platform-specific firmware paths are cleared. This removes boot device preferences, stored keys, and hardware-level identifiers that could survive a full disk wipe.

**Layer 4 — Logs, swap, and traces**
System logs, shell history, swap files, and pagefile are wiped before the main destruction sequence to prevent partial forensic reconstruction from memory artifacts.

**Layer 5 — Self-destruct**
Each NUCLEAR script deletes itself after execution, removing the tool from the forensic record.

**Why it's untested:**
Running NUCLEAR on your own machine to verify it works means verifying that your machine is now a brick. There is no controlled way to test full NUCLEAR execution without destroying the test environment. Virtual machine testing can validate partial behavior but cannot replicate firmware wipe paths on real hardware.

---

## Safety mechanism

Every NUCLEAR script defaults to **TEST MODE**. Nothing destructive executes unless you explicitly pass the `--live` flag.

```bash
# Safe — prints what it would do, touches nothing
bash KillSwitch_Linux_NUCLEAR.sh

# Live — irreversible, no recovery
bash KillSwitch_Linux_NUCLEAR.sh --live
```

**Windows NUCLEAR runs immediately when executed as Administrator. Read the script before running it.**

---

## Legitimate use cases

- Wiping a personal device before selling or donating
- Decommissioning corporate hardware
- Emergency data destruction for privacy or legal reasons
- Security research and forensic testing
- Learning how OS-level data destruction works

---

## Contributing

The lower tiers (LITE through EXTREME) are open stubs. If you have experience with data sanitization on any of the four supported OS platforms, contributions are welcome.

Priorities:
- Linux LITE through EXTREME implementation
- macOS LITE through EXTREME implementation
- Windows LITE through EXTREME implementation
- VM-based testing of NUCLEAR behavior on any platform

---

## Disclaimer

This software is provided for educational and research purposes. You are solely responsible for any use of these scripts. The author accepts no liability for data loss, hardware damage, or any other consequence of running this software. Do not run any tier of KillSwitch on hardware you do not own or have explicit authorization to wipe.

---

## License

MIT — free to use, modify, and share with attribution.

---

*KillSwitch v3 — castilloworks.ai*
