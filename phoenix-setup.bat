@echo off
setlocal EnableExtensions
title Phoenix OS - First-Time Setup

echo ======================================================
echo   PHOENIX OS - FIRST-TIME SYSTEM SETUP
echo ======================================================
echo.

rem ---- Safe Admin check (no auto-relaunch loop) ----
powershell -NoProfile -Command "exit ([int](-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)))"
if not %errorlevel%==0 (
    echo [!] Administrator privileges required.
    echo     Right-click Phoenix_Setup.bat and select "Run as administrator".
    echo.
    pause
    exit /b 1
)

set "NEED_REBOOT=0"

rem ---- 1. Host RAM Check ----
for /f %%R in ('powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory/1GB)"') do set "HOSTRAM=%%R"
if %HOSTRAM% geq 12 (
    echo [OK] Host RAM: %HOSTRAM% GB ^(Full mode: Kali 4GB / Whonix 1GB^)
) else if %HOSTRAM% geq 8 (
    echo [OK] Host RAM: %HOSTRAM% GB ^(Auto-RAM mode: Kali 2GB / Whonix 768MB^)
) else (
    echo [WARN] Host RAM: %HOSTRAM% GB ^(Minimum 8 GB RAM recommended^)
)

rem ---- 2. OpenSSH Client Check ----
where ssh.exe >nul 2>&1
if %errorlevel%==0 (
    echo [OK] Windows OpenSSH Client is installed.
) else (
    echo [WARN] OpenSSH Client not found. Enable it in Windows Optional Features.
)

rem ---- 3. QEMU Check & Auto-Install ----
set "Q=C:\Program Files\qemu\qemu-system-x86_64.exe"
if not exist "%Q%" (
    for /f "delims=" %%I in ('where qemu-system-x86_64.exe 2^>nul') do set "Q=%%I"
)
if exist "%Q%" (
    echo [OK] QEMU is already installed.
    goto CHECK_WHPX
)

echo [!] QEMU is not installed on this PC.
choice /C YN /M "Do you want to download and install QEMU automatically now?"
if errorlevel 2 (
    echo [INFO] Skipped. Manual download: https://qemu.weilnetz.de/w64/
    goto CHECK_WHPX
)
where winget >nul 2>&1
if not %errorlevel%==0 (
    echo [FAIL] winget not found. Please install QEMU manually: https://qemu.weilnetz.de/w64/
    goto CHECK_WHPX
)
echo [..] Installing QEMU via winget...
winget install -e --id SoftwareFreedomConservancy.QEMU --accept-source-agreements --accept-package-agreements
if %errorlevel%==0 (
    echo [OK] QEMU installed successfully.
) else (
    echo [FAIL] Auto-install failed. Download manually: https://qemu.weilnetz.de/w64/
)

rem ---- 4. WHPX Check & Auto-Enable ----
:CHECK_WHPX
echo [..] Checking Windows Hypervisor Platform ^(WHPX^)...
dism /online /get-featureinfo /featurename:HypervisorPlatform 2>nul | findstr /i "State : Enabled" >nul
if %errorlevel%==0 (
    echo [OK] Windows Hypervisor Platform ^(WHPX^) is already enabled.
    goto DONE
)

echo [!] Windows Hypervisor Platform ^(WHPX^) is currently DISABLED.
choice /C YN /M "Do you want to enable WHPX automatically now?"
if errorlevel 2 (
    echo [INFO] Skipped. Enable 'Windows Hypervisor Platform' manually in Windows Features.
    goto DONE
)
echo [..] Enabling Windows Hypervisor Platform ^(WHPX^)...
dism /online /enable-feature /featurename:HypervisorPlatform /all /norestart
if %errorlevel%==0 (
    echo [OK] WHPX enabled successfully!
    set "NEED_REBOOT=1"
) else (
    echo [FAIL] Could not enable WHPX automatically. Enable it manually in Windows Features and ensure Virtualization ^(SVM/VT-x^) is ON in BIOS.
)

:DONE
echo.
echo ======================================================
if "%NEED_REBOOT%"=="1" (
    echo   [ACTION REQUIRED] Restart your PC once, then run Phoenix_Start.bat
) else (
    echo   [READY] Setup complete! Run Phoenix_Start.bat to launch Phoenix OS.
)
echo ======================================================
echo.
pause
exit /b 0