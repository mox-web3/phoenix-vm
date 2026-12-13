@echo off
setlocal EnableExtensions
title Phoenix OS - Secure Launcher

set "D=%~dp0"
if "%D:~-1%"=="\" set "D=%D:~0,-1%"

set "Q=C:\Program Files\qemu\qemu-system-x86_64.exe"
if not exist "%Q%" (
    for /f "delims=" %%I in ('where qemu-system-x86_64.exe 2^>nul') do set "Q=%%I"
)

set "KEY=%D%\gw_key"
set "RDP=%TEMP%\Phoenix_Session.rdp"
set "GWLOG=%TEMP%\phoenix-gw.log"
set "KLOG=%TEMP%\phoenix-kali.log"
cd /d "%D%"

if not exist "%Q%" goto F_QEMU
if not exist "gateway-phoenix.qcow2" goto F_GW
if not exist "kali-phoenix.qcow2" goto F_KALI

if exist "%KEY%" icacls "%KEY%" /inheritance:r /grant:r "%USERNAME%:R" >nul 2>&1

rem ---- Auto-RAM allocation based on host memory ----
set "GWRAM=1024"
set "KRAM=4096"
set "KSMP=4"
for /f %%R in ('powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory/1GB)"') do (
    if %%R lss 12 (
        set "GWRAM=768"
        set "KRAM=2048"
        set "KSMP=2"
    )
)
echo [OK] Auto-RAM configured: Whonix %GWRAM%MB ^| Kali %KRAM%MB (%KSMP% cores)

set "KCPU=Skylake-Client,-hypervisor"
set "KSMCPU=manufacturer=Intel,version=Core i7,max-speed=3200,current-speed=3200"
echo %PROCESSOR_IDENTIFIER% | findstr /i "AMD" >nul && (set "KCPU=EPYC,-hypervisor" & set "KSMCPU=manufacturer=AMD,version=EPYC,max-speed=3200,current-speed=3200")

rem ---- Hardened RDP profile: clipboard, drives, printers, USB, audio disabled ----
(
echo full address:s:127.0.0.1:3395
echo username:s:kali
echo prompt for credentials:i:1
echo authentication level:i:0
echo enablecredsspsupport:i:0
echo smart sizing:i:1
echo dynamic resolution:i:1
echo screen mode id:i:2
echo redirectclipboard:i:0
echo redirectdrives:i:0
echo redirectprinters:i:0
echo redirectcomports:i:0
echo redirectsmartcards:i:0
echo redirectposdevices:i:0
echo usbdevicestoredirect:s:
echo devicestoredirect:s:
echo camerastoredirect:s:
echo audiomode:i:2
echo audiocapturemode:i:0
) > "%RDP%"

rem ---- 1. Whonix Gateway ----
call :ALIVE whonix-phoenix.pid
if %errorlevel%==0 goto GW_WAIT0
if exist whonix-phoenix.pid del whonix-phoenix.pid
if exist "%GWLOG%" del "%GWLOG%" >nul 2>&1
echo [..] Starting Whonix Gateway...
powershell -NoProfile -WindowStyle Hidden -Command "Start-Process '%Q%' -ArgumentList '-name Phoenix-Gateway -pidfile whonix-phoenix.pid -machine q35 -accel whpx,kernel-irqchip=off -cpu qemu64 -smp 2 -m %GWRAM% -drive file=gateway-phoenix.qcow2,if=virtio,format=qcow2 -netdev user,id=n0,ipv6=off,hostfwd=tcp:127.0.0.1:2244-:22 -device virtio-net-pci,netdev=n0 -netdev socket,id=n1,udp=127.0.0.1:5598,localaddr=127.0.0.1:5597 -device virtio-net-pci,netdev=n1,mac=70:85:C2:4A:91:24 -device virtio-rng-pci -monitor none -serial none -parallel none -display none' -RedirectStandardError '%GWLOG%' -WindowStyle Hidden"

:GW_WAIT0
set /a N=0
:GW_WAIT
call :BANNER 2244
if %errorlevel%==0 goto GW_READY
set /a N+=1
if %N% geq 50 goto F_GWBOOT
timeout /t 3 /nobreak >nul
goto GW_WAIT

:GW_READY
if exist "%GWLOG%" del "%GWLOG%" >nul 2>&1
echo [OK] Whonix Gateway is online.
if not exist "%KEY%" goto K_START
echo [..] Verifying Tor connection...
set /a N=0
:TOR_WAIT
call :TORCHECK
if %errorlevel%==0 goto TOR_OK
set /a N+=1
if %N% geq 24 goto TOR_BAD
timeout /t 5 /nobreak >nul
goto TOR_WAIT

:TOR_BAD
call :WARN "Tor failed to connect in Whonix Gateway. Kali will not have internet access."
goto K_START

:TOR_OK
echo [OK] Tor connected.

rem ---- 2. Kali Workstation ----
:K_START
call :ALIVE kali-phoenix.pid
if %errorlevel%==0 goto K_WAIT0
if exist kali-phoenix.pid del kali-phoenix.pid
if exist "%KLOG%" del "%KLOG%" >nul 2>&1
echo [..] Starting Kali Workstation...
powershell -NoProfile -WindowStyle Hidden -Command "Start-Process '%Q%' -ArgumentList '-name Phoenix-Kali -pidfile kali-phoenix.pid -machine q35 -accel whpx,kernel-irqchip=off -cpu %KCPU% -smp %KSMP% -m %KRAM% -smbios type=0,vendor=AMI,version=P3.40,date=08/14/2024 -smbios type=1,manufacturer=ASRock,product=B550M-Pro4,version=1.0,serial=M80A9C041822,uuid=6b1f2c84-9d3a-4e57-8a21-0c5e7f9b3d46 -smbios type=2,manufacturer=ASRock,product=B550M-Pro4,version=Rev1.0,serial=210984736201 -smbios type=3,manufacturer=ASRock,version=1.0 -smbios type=4,%KSMCPU% -smbios type=17,manufacturer=Kingston,loc_pfx=DIMM,bank=BANK0,speed=3200,part=KHX3200C16D4 -drive file=kali-phoenix.qcow2,if=virtio,format=qcow2 -netdev user,id=n0,ipv6=off,restrict=on,hostfwd=tcp:127.0.0.1:2242-:22,hostfwd=tcp:127.0.0.1:3395-:3389 -device virtio-net-pci,netdev=n0,mac=70:85:C2:4A:91:22 -netdev socket,id=n1,udp=127.0.0.1:5597,localaddr=127.0.0.1:5598 -device virtio-net-pci,netdev=n1,mac=70:85:C2:4A:91:23 -monitor none -serial none -parallel none -display none' -RedirectStandardError '%KLOG%' -WindowStyle Hidden"

:K_WAIT0
set /a N=0
:K_WAIT
call :BANNER 2242
if %errorlevel%==0 goto K_READY
set /a N+=1
if %N% geq 50 goto F_KALIBOOT
timeout /t 3 /nobreak >nul
goto K_WAIT

:K_READY
if exist "%KLOG%" del "%KLOG%" >nul 2>&1
timeout /t 5 /nobreak >nul
echo [OK] Kali Workstation ready. Launching RDP...
echo.
echo ======================================================
echo   PHOENIX OS - CONNECTION INFO
echo   RDP (Auto) : 127.0.0.1:3395  (login: kali / kali)
echo   Kali SSH   : ssh -p 2242 -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL kali@127.0.0.1
echo   Whonix SSH : ssh -p 2244 -i "%D%\gw_key" -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL user@127.0.0.1
echo ======================================================
echo.
start "" mstsc.exe "%RDP%"
echo [OK] Watchdog active. Monitoring Tor + live RDP/SSH connections...
set /a T=0
set "LAST_CONN="
set "A_RDP=0"
set "A_KSSH=0"
set "A_GWSSH=0"

rem ---- 3. Watchdog + Live Connection Monitor ----
:WATCH
timeout /t 10 /nobreak >nul
call :ALIVE whonix-phoenix.pid
if not %errorlevel%==0 goto W_GWDOWN
call :BANNER 2244
if %errorlevel%==0 goto W_K
timeout /t 10 /nobreak >nul
call :BANNER 2244
if not %errorlevel%==0 goto W_GWSSH

:W_K
call :ALIVE kali-phoenix.pid
if not %errorlevel%==0 goto W_KALIDOWN

call :CONNCHECK
title Phoenix Watchdog ^| RDP: %RDP_C% ^| Kali SSH: %KSSH_C% ^| Whonix SSH: %GWSSH_C%
if not "%LAST_CONN%"=="%RDP_C%-%KSSH_C%-%GWSSH_C%" (
    echo [%TIME:~0,8%] [LIVE] RDP: %RDP_C% ^| Kali SSH: %KSSH_C% ^| Whonix SSH: %GWSSH_C%
    set "LAST_CONN=%RDP_C%-%KSSH_C%-%GWSSH_C%"
)

if %RDP_C% gtr 1 (
    if "%A_RDP%"=="0" (
        set "A_RDP=1"
        call :WARN "SECURITY ALERT: %RDP_C% active RDP connections detected on Kali (port 3395)!"
    )
) else (
    set "A_RDP=0"
)

if %KSSH_C% gtr 1 (
    if "%A_KSSH%"=="0" (
        set "A_KSSH=1"
        call :WARN "SECURITY ALERT: %KSSH_C% active SSH connections detected on Kali (port 2242)!"
    )
) else (
    set "A_KSSH=0"
)

if %GWSSH_C% gtr 0 (
    if "%A_GWSSH%"=="0" (
        set "A_GWSSH=1"
        call :WARN "SECURITY ALERT: %GWSSH_C% active SSH connection detected on Whonix Gateway (port 2244)!"
    )
) else (
    set "A_GWSSH=0"
)

set /a T+=10
if %T% lss 60 goto WATCH
set /a T=0
if not exist "%KEY%" goto WATCH
call :TORCHECK
if %errorlevel%==0 goto WATCH
timeout /t 15 /nobreak >nul
call :TORCHECK
if %errorlevel%==0 goto WATCH
goto W_TORDOWN

:W_GWDOWN
call :WARN "WHONIX GATEWAY STOPPED! Kali internet is disconnected. Stop all work immediately."
goto END
:W_GWSSH
call :WARN "Whonix Gateway is not responding (SSH down). Network may be disrupted."
goto END
:W_KALIDOWN
call :WARN "Kali Workstation VM has stopped."
goto END
:W_TORDOWN
call :WARN "Tor disconnected in Whonix Gateway! Pause your session in Kali."
goto END

:END
echo.
echo [!] Session ended or warning triggered. You may close this window.
pause
exit /b 1

:F_QEMU
echo [FAIL] QEMU not found. Install QEMU for Windows from: https://qemu.weilnetz.de/w64/
goto F_END
:F_GW
echo [FAIL] Missing image: gateway-phoenix.qcow2
goto F_END
:F_KALI
echo [FAIL] Missing image: kali-phoenix.qcow2
goto F_END
:F_GWBOOT
echo [FAIL] Whonix Gateway failed to boot (SSH 2244 timeout). Kali was not started.
if exist "%GWLOG%" (
    echo --- QEMU Gateway Error ---
    type "%GWLOG%"
    del "%GWLOG%" >nul 2>&1
)
goto F_END
:F_KALIBOOT
echo [FAIL] Kali Workstation failed to boot (SSH 2242 timeout).
if exist "%KLOG%" (
    echo --- QEMU Kali Error ---
    type "%KLOG%"
    del "%KLOG%" >nul 2>&1
)
:F_END
pause
exit /b 1

rem ---- Subroutines ----
:ALIVE
if not exist "%~1" exit /b 1
set /p P=<"%~1"
tasklist /fi "PID eq %P%" | findstr /i qemu >nul
exit /b %errorlevel%

:BANNER
powershell -NoProfile -Command "try{$c=New-Object Net.Sockets.TcpClient('127.0.0.1',%~1);$s=$c.GetStream();$s.ReadTimeout=3000;$b=New-Object byte[] 4;$n=$s.Read($b,0,4);$c.Close();if($n -eq 4 -and [Text.Encoding]::ASCII.GetString($b) -eq 'SSH-'){exit 0}else{exit 1}}catch{exit 1}"
exit /b %errorlevel%

:CONNCHECK
set "RDP_C=0"
set "KSSH_C=0"
set "GWSSH_C=0"
for /f "tokens=1,2,3" %%A in ('powershell -NoProfile -Command "$r=@(Get-NetTCPConnection -LocalPort 3395 -State Established -EA SilentlyContinue).Count;$k=@(Get-NetTCPConnection -LocalPort 2242 -State Established -EA SilentlyContinue).Count;$g=@(Get-NetTCPConnection -LocalPort 2244 -State Established -EA SilentlyContinue).Count;Write-Output ($r.ToString()+' '+$k.ToString()+' '+$g.ToString())"') do (
    set "RDP_C=%%A"
    set "KSSH_C=%%B"
    set "GWSSH_C=%%C"
)
exit /b 0

:TORCHECK
ssh -p 2244 -i "%KEY%" -o BatchMode=yes -o ConnectTimeout=8 -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL user@127.0.0.1 "curl --socks5-hostname 127.0.0.1:9050 -s --max-time 10 https://check.torproject.org/api/ip" 2>nul | findstr /c:"true" >nul
exit /b %errorlevel%

:WARN
powershell -NoProfile -Command "Add-Type -AssemblyName PresentationFramework;[void][System.Windows.MessageBox]::Show('%~1','PHOENIX OS SECURITY','OK','Warning')"
exit /b 0