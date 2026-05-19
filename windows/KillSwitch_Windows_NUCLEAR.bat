@echo off
REM KillSwitch - Windows NUCLEAR HARDENED MODE v3
REM PROOF OF CONCEPT — UNTESTED ON LIVE HARDWARE
REM Author: castilloworks.ai
REM Requires: Administrator privileges
REM
REM NOTE ON SYSTEM DRIVE (C:):
REM   Windows cannot wipe the drive it is running from at the sector level.
REM   This script destroys all accessible data, partition tables on secondary
REM   drives, VSS copies, and fills free space with random data.
REM   For complete C: sector wipe, boot from external media and run diskpart.

net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [KILLSWITCH] ERROR: Must be run as administrator. Right-click, Run as administrator.
    pause
    exit /b
)

echo [KILLSWITCH] Windows KillSwitch NUCLEAR MODE
echo [KILLSWITCH] THIS IS IRREVERSIBLE. Starting in 10 seconds. Ctrl+C to abort.
timeout /t 10

REM ── Shadow Copies and VSS ──────────────────────────────────────────────────
echo [KILLSWITCH] Destroying Volume Shadow Copies...
vssadmin delete shadows /all /quiet >nul 2>&1
wmic shadowcopy delete >nul 2>&1

REM ── Disable hibernation ───────────────────────────────────────────────────
powercfg -h off >nul 2>&1

REM ── Schedule pagefile wipe at shutdown (pagefile is locked while running) ──
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" /v ClearPageFileAtShutdown /t REG_DWORD /d 1 /f >nul 2>&1

REM ── Wipe all user profiles ────────────────────────────────────────────────
echo [KILLSWITCH] Wiping user profiles...
for /D %%U in (%SystemDrive%\Users\*) do (
    if /I not "%%~nU"=="Public" (
        takeown /f "%%U" /r /d y >nul 2>&1
        icacls "%%U" /grant administrators:F /t >nul 2>&1
        rd /s /q "%%U" >nul 2>&1
    )
)

REM ── Clear event logs ──────────────────────────────────────────────────────
echo [KILLSWITCH] Clearing event logs...
for /F "tokens=*" %%1 in ('wevtutil.exe el 2^>nul') do wevtutil.exe cl "%%1" >nul 2>&1

REM ── Wipe registry forensic trails ─────────────────────────────────────────
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\RecentDocs" /f >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU" /f >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\TypedPaths" /f >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\UserAssist" /f >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows NT\CurrentVersion\Winlogon" /f >nul 2>&1

REM ── Overwrite free space on all drives (cipher /w = 3-pass DOE standard) ──
echo [KILLSWITCH] Overwriting free space on all drives...
for %%D in (C D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
    if exist %%D:\ (
        echo [KILLSWITCH]   Wiping %%D:\
        cipher /w:%%D:\ >nul 2>&1
    )
)

REM ── PowerShell: fill remaining free space with cryptographic random data ───
echo [KILLSWITCH] PowerShell random fill pass...
powershell -NoProfile -NonInteractive -Command ^
"$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create(); ^
 $buf = New-Object byte[] (4*1024*1024); ^
 foreach ($d in [System.IO.DriveInfo]::GetDrives() | Where-Object {$_.IsReady -and $_.DriveType -eq 'Fixed'}) { ^
   try { ^
     $f = [System.IO.File]::Open($d.RootDirectory.FullName + 'ks_wipe.tmp', 'Create', 'Write'); ^
     while ($d.AvailableFreeSpace -gt 4MB) { $rng.GetBytes($buf); $f.Write($buf, 0, $buf.Length) }; ^
     $f.Close(); Remove-Item ($d.RootDirectory.FullName + 'ks_wipe.tmp') -Force -EA SilentlyContinue ^
   } catch {} ^
 }" >nul 2>&1

REM ── Diskpart: clean partition tables ─────────────────────────────────────
REM   Disk 0 (system): 'clean' removes partition table, renders unbootable
REM   Disks 1+: 'clean all' zeros every sector (thorough, slow)
echo [KILLSWITCH] Destroying partition tables...
(
  echo select disk 0
  echo clean
  echo select disk 1
  echo clean all
  echo select disk 2
  echo clean all
  echo select disk 3
  echo clean all
) > %TEMP%\ks_wipe.txt
diskpart /s %TEMP%\ks_wipe.txt >nul 2>&1
del /f /q %TEMP%\ks_wipe.txt >nul 2>&1

REM ── Self-destruct and force shutdown ──────────────────────────────────────
REM Breadcrumb: KillSwitch Windows NUCLEAR v3 — castilloworks.ai
del "%~f0" >nul 2>&1
shutdown /s /f /t 0
