@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Network Troubleshooter - DNS and Proxy Reset
color 0B

:: ============================================================================
:: Reset-DNS-Proxy
:: Resets DNS on every network adapter to automatic (DHCP), disables the
:: Windows system proxy (HKCU + HKLM ProxyEnable = 0), removes the PAC
:: auto-configuration script address (HKCU AutoConfigURL, printed before
:: removal), resets the WinHTTP proxy to direct access, and flushes the
:: DNS cache. Every step is checked and reported honestly; the final
:: message only claims success if every step succeeded.
:: The proxy server address itself (ProxyServer) is NOT deleted.
:: ============================================================================

:: 1. Request Administrative Privileges (needed for DNS, HKLM and WinHTTP).
::    Approve the prompt with your own account: HKCU belongs to the account
::    that approves elevation.
fsutil dirty query %SystemDrive% >nul 2>&1
if not errorlevel 1 goto :Elevated
echo Requesting administrative privileges...
powershell -NoProfile -Command "try { Start-Process -FilePath '%~f0' -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
if errorlevel 1 (
    echo [ERROR] Elevation was cancelled or failed. No changes were made.
    pause
    exit /b 1
)
exit /b 0

:Elevated
:: 2. Set current directory to the script location
pushd "%~dp0"

set "FAIL=0"

echo ==============================================================
echo          Network Troubleshooter: DNS ^& Proxy Reset
echo ==============================================================
echo.

:: 3. Reset DNS to Automatic (DHCP)
echo [*] Resetting DNS configurations to Automatic (DHCP)...
powershell -NoProfile -Command "try { Get-NetAdapter -ErrorAction Stop | Set-DnsClientServerAddress -ResetServerAddresses -ErrorAction Stop } catch { Write-Host $_.Exception.Message; exit 1 }"
if errorlevel 1 (
    echo     [-] Failed to reset DNS on one or more adapters.
    set /a FAIL+=1
) else (
    echo     [+] DNS set to automatic for all network adapters.
)
echo.

:: 4. Disable System Proxy (per-user and machine-wide switches)
echo [*] Disabling System Proxy...
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyEnable /t REG_DWORD /d 0 /f >nul 2>&1
if errorlevel 1 (
    echo     [-] Failed to disable the per-user proxy switch ^(HKCU^).
    set /a FAIL+=1
) else (
    echo     [+] Per-user proxy switch disabled ^(HKCU ProxyEnable = 0^).
)
reg add "HKLM\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyEnable /t REG_DWORD /d 0 /f >nul 2>&1
if errorlevel 1 (
    echo     [-] Failed to disable the machine-wide proxy switch ^(HKLM^).
    set /a FAIL+=1
) else (
    echo     [+] Machine-wide proxy switch disabled ^(HKLM ProxyEnable = 0^).
)
echo.

:: 5. Remove the PAC auto-configuration script address, if one is set.
::    A leftover AutoConfigURL can keep routing traffic through a proxy
::    even with ProxyEnable = 0. The current address is printed first so
::    it can be noted down; it is not saved anywhere else.
echo [*] Checking for a PAC auto-configuration script ^(AutoConfigURL^)...
set "PACURL="
for /f "tokens=1,2*" %%A in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v AutoConfigURL 2^>nul ^| findstr /i /c:"AutoConfigURL"') do set "PACURL=%%C"
if not defined PACURL goto :PacAbsent
echo     Current AutoConfigURL: "%PACURL%"
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v AutoConfigURL /f >nul 2>&1
if errorlevel 1 (
    echo     [-] Failed to remove AutoConfigURL.
    set /a FAIL+=1
) else (
    echo     [+] AutoConfigURL removed.
)
goto :PacDone
:PacAbsent
echo     [+] No AutoConfigURL was set. Nothing to remove.
:PacDone
echo.

:: 6. Reset the WinHTTP proxy (used by Windows Update and many services,
::    separate from the per-user proxy above) to direct access.
echo [*] Resetting WinHTTP proxy to direct access...
netsh winhttp show proxy
netsh winhttp reset proxy >nul 2>&1
if errorlevel 1 (
    echo     [-] Failed to reset the WinHTTP proxy.
    set /a FAIL+=1
) else (
    echo     [+] WinHTTP proxy reset to direct access.
)
echo.

:: 7. Flush DNS Cache
echo [*] Flushing DNS cache to apply changes...
ipconfig /flushdns >nul 2>&1
if errorlevel 1 (
    echo     [-] Failed to flush the DNS cache.
    set /a FAIL+=1
) else (
    echo     [+] DNS cache flushed successfully.
)
echo.

echo ==============================================================
if "%FAIL%"=="0" (
    echo                All tasks completed successfully.
) else (
    echo     Completed with %FAIL% failed step^(s^). See [-] lines above.
)
echo ==============================================================
pause
if "%FAIL%"=="0" exit /b 0
exit /b 1
