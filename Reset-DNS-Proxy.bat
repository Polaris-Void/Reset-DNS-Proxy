@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Network Troubleshooter - DNS and Proxy Reset
color 0B

:: ============================================================================
:: Reset-DNS-Proxy
:: After an explicit confirmation, resets DNS on every network adapter
:: (including hidden ones, one by one) to automatic (DHCP), disables the
:: Windows system proxy (HKCU + HKLM ProxyEnable = 0), turns off automatic
:: proxy detection (AutoDetect = 0 in HKCU + HKLM), removes the PAC
:: auto-configuration script address (AutoConfigURL in HKCU + HKLM, printed
:: before removal), resets the WinHTTP proxy to direct access, flushes the
:: DNS cache, and re-reads the proxy values to verify them. Every step is
:: checked and reported honestly; the final message only claims success if
:: every step succeeded.
:: The proxy server address itself (ProxyServer) is NOT deleted.
:: Manual DNS servers and the previous WinHTTP proxy are NOT backed up.
:: ============================================================================

:: 1. Confirm before anything changes (before the UAC prompt, so the user
::    knows exactly what approving elevation will do). The elevated copy
::    is started with /elevated and does not ask a second time.
if /i "%~1"=="/elevated" goto :CheckAdmin
echo ==============================================================
echo          Network Troubleshooter: DNS ^& Proxy Reset
echo ==============================================================
echo.
echo This will, after administrator approval:
echo   - Reset DNS to automatic (DHCP) on ALL network adapters
echo     (manual DNS servers are removed and NOT backed up)
echo   - Disable the system proxy and automatic proxy detection
echo     (ProxyEnable = 0 and AutoDetect = 0, HKCU + HKLM)
echo   - Delete the PAC script address (AutoConfigURL, HKCU + HKLM);
echo     the current address is printed first, not saved anywhere
echo   - Reset the WinHTTP proxy to direct access (shown first,
echo     not backed up) and flush the DNS cache
echo.
echo IMPORTANT: approve the UAC prompt with YOUR OWN account.
echo The per-user proxy settings (HKCU) belong to the account that
echo approves elevation; approving as a different administrator
echo leaves your own proxy settings untouched.
echo.
choice /c YN /n /m "Continue? [Y/N]: "
if not errorlevel 1 goto :Cancelled
if errorlevel 2 goto :Cancelled
goto :CheckAdmin

:Cancelled
echo.
echo Cancelled. No changes were made.
pause
color
exit /b 2

:CheckAdmin
:: 2. Request Administrative Privileges (needed for DNS, HKLM and WinHTTP).
::    The script path travels in an environment variable, so a path with
::    an apostrophe (e.g. C:\Users\O'Brien\...) cannot break the command.
fsutil dirty query %SystemDrive% >nul 2>&1
if not errorlevel 1 goto :Elevated
if /i "%~1"=="/elevated" (
    echo [ERROR] Still not running as administrator after elevation.
    echo         No changes were made. Right-click the file and choose
    echo         "Run as administrator" with your own account.
    pause
    color
    exit /b 1
)
echo Requesting administrative privileges...
set "RESET_SELF=%~f0"
powershell -NoProfile -Command "try { Start-Process -FilePath $env:RESET_SELF -ArgumentList '/elevated' -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
if errorlevel 1 (
    echo [ERROR] Elevation was cancelled or failed. No changes were made.
    pause
    color
    exit /b 1
)
exit /b 0

:Elevated
:: 3. Set current directory to the script location (not strictly needed;
::    every command below uses absolute registry paths).
pushd "%~dp0"
if errorlevel 1 echo [WARN] Could not switch to the script folder; continuing anyway.

set "FAIL=0"
set "IS_KEY=Software\Microsoft\Windows\CurrentVersion\Internet Settings"

echo ==============================================================
echo          Network Troubleshooter: DNS ^& Proxy Reset
echo ==============================================================
echo.

:: 4. Reset DNS to Automatic (DHCP), adapter by adapter so one failing
::    (e.g. disconnected or virtual) adapter does not stop the rest.
echo [*] Resetting DNS configurations to Automatic (DHCP)...
powershell -NoProfile -Command "$ok=0; $bad=0; $ads=@(Get-NetAdapter -IncludeHidden -ErrorAction SilentlyContinue); if($ads.Count -eq 0){ Write-Host '    No network adapters were found.'; exit 1 }; foreach($a in $ads){ try{ Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ResetServerAddresses -ErrorAction Stop; $ok++ }catch{ $bad++; Write-Host ('    Adapter failed: ' + $a.Name + ' - ' + $_.Exception.Message) } }; Write-Host ('    Adapters reset: ' + $ok + ', failed: ' + $bad); if($bad -gt 0){ exit 1 }"
if errorlevel 1 (
    echo     [-] DNS was not reset on every adapter. See lines above.
    set /a FAIL+=1
) else (
    echo     [+] DNS set to automatic for all network adapters.
)
echo.

:: 5. Disable System Proxy and automatic detection (per-user + machine).
echo [*] Disabling System Proxy and automatic proxy detection...
call :SetDwordZero "HKCU\%IS_KEY%" ProxyEnable "per-user proxy switch (HKCU ProxyEnable = 0)"
call :SetDwordZero "HKLM\%IS_KEY%" ProxyEnable "machine-wide proxy switch (HKLM ProxyEnable = 0)"
call :SetDwordZero "HKCU\%IS_KEY%" AutoDetect "per-user automatic detection (HKCU AutoDetect = 0)"
call :SetDwordZero "HKLM\%IS_KEY%" AutoDetect "machine-wide automatic detection (HKLM AutoDetect = 0)"
echo.

:: 6. Remove the PAC auto-configuration script address (HKCU + HKLM).
::    A leftover AutoConfigURL can keep routing traffic through a proxy
::    even with ProxyEnable = 0. Current addresses are printed first.
echo [*] Checking for a PAC auto-configuration script (AutoConfigURL)...
call :RemovePac "HKCU\%IS_KEY%" HKCU
call :RemovePac "HKLM\%IS_KEY%" HKLM
echo.

:: 7. Reset the WinHTTP proxy (used by Windows Update and many services,
::    separate from the per-user proxy above) to direct access.
echo [*] Resetting WinHTTP proxy to direct access...
echo     Current WinHTTP proxy:
netsh winhttp show proxy
if errorlevel 1 echo     [WARN] Could not read the current WinHTTP proxy.
netsh winhttp reset proxy >nul 2>&1
if errorlevel 1 (
    echo     [-] Failed to reset the WinHTTP proxy.
    set /a FAIL+=1
) else (
    echo     [+] WinHTTP proxy reset to direct access. Result now:
    netsh winhttp show proxy
)
echo.

:: 8. Flush DNS Cache
echo [*] Flushing DNS cache to apply changes...
ipconfig /flushdns >nul 2>&1
if errorlevel 1 (
    echo     [-] Failed to flush the DNS cache.
    set /a FAIL+=1
) else (
    echo     [+] DNS cache flushed successfully.
)
echo.

:: 9. Verify by reading the proxy values back.
echo [*] Verifying proxy settings...
call :VerifyZero "HKCU\%IS_KEY%" ProxyEnable HKCU
call :VerifyZero "HKLM\%IS_KEY%" ProxyEnable HKLM
call :VerifyZero "HKCU\%IS_KEY%" AutoDetect HKCU
call :VerifyZero "HKLM\%IS_KEY%" AutoDetect HKLM
call :VerifyAbsent "HKCU\%IS_KEY%" AutoConfigURL HKCU
call :VerifyAbsent "HKLM\%IS_KEY%" AutoConfigURL HKLM
echo.

echo ==============================================================
if "%FAIL%"=="0" (
    echo                All tasks completed successfully.
) else (
    echo     Completed with %FAIL% failed step^(s^). See [-] lines above.
)
echo ==============================================================
popd
pause
color
if "%FAIL%"=="0" exit /b 0
exit /b 1

:: ============================================================================
:: Subroutines. FAIL is shared with the main body (no setlocal here).
:: ============================================================================

:SetDwordZero
rem %1 = registry key   %2 = value name   %3 = label
reg add "%~1" /v "%~2" /t REG_DWORD /d 0 /f >nul 2>&1
if errorlevel 1 (
    echo     [-] Failed to set %~3.
    set /a FAIL+=1
) else (
    echo     [+] %~3.
)
exit /b 0

:RemovePac
rem %1 = registry key   %2 = hive label
set "PACURL="
for /f "tokens=1,2*" %%A in ('reg query "%~1" /v AutoConfigURL 2^>nul') do (
    if /i "%%A"=="AutoConfigURL" set "PACURL=%%C"
)
if not defined PACURL (
    echo     [+] No AutoConfigURL was set in %~2. Nothing to remove.
    exit /b 0
)
echo     Current AutoConfigURL in %~2: "%PACURL%"
reg delete "%~1" /v AutoConfigURL /f >nul 2>&1
if errorlevel 1 (
    echo     [-] Failed to remove AutoConfigURL from %~2.
    set /a FAIL+=1
) else (
    echo     [+] AutoConfigURL removed from %~2.
)
exit /b 0

:VerifyZero
rem %1 = registry key   %2 = value name   %3 = hive label
set "VVAL="
for /f "tokens=1,2,3" %%A in ('reg query "%~1" /v "%~2" 2^>nul') do (
    if /i "%%A"=="%~2" set "VVAL=%%C"
)
if /i "%VVAL%"=="0x0" (
    echo     [+] Verified %~3 %~2 = 0.
) else (
    echo     [-] Verification failed: %~3 %~2 is not 0 ^(read: %VVAL%^).
    set /a FAIL+=1
)
exit /b 0

:VerifyAbsent
rem %1 = registry key   %2 = value name   %3 = hive label
reg query "%~1" /v "%~2" >nul 2>&1
if errorlevel 1 (
    echo     [+] Verified %~3 %~2 is absent.
) else (
    echo     [-] Verification failed: %~3 %~2 still exists.
    set /a FAIL+=1
)
exit /b 0
