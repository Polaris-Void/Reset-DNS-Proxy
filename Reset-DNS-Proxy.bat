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
:: Per-connection (VPN/dial-up) proxy settings, HTTP_PROXY-style
:: environment variables and Group Policy proxy settings are NOT touched.
:: ============================================================================

:: 1. Confirm before anything changes (before the UAC prompt, so the user
::    knows exactly what approving elevation will do). The elevated copy
::    is started with /elevated plus a one-time token file that only the
::    confirming parent creates in %TEMP%; it does not ask a second time
::    only when that token is present, and the token is deleted on use.
::    A bare /elevated argument (shortcut, other script, ...) has no
::    token, so it falls through to the confirmation below like any
::    other start - the argument alone never skips confirmation.
set "CONFIRMED=0"
if /i not "%~1"=="/elevated" goto :Confirm
if "%~2"=="" goto :Confirm
rem Token must be a 32-character hex GUID (it becomes part of a file
rem path, so anything else is rejected before the path is built).
set "TOK_CHECK=%~2"
if "%TOK_CHECK:~31,1%"=="" goto :Confirm
if not "%TOK_CHECK:~32,1%"=="" goto :Confirm
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:0=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:1=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:2=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:3=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:4=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:5=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:6=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:7=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:8=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:9=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:a=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:b=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:c=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:d=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:e=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:f=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:A=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:B=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:C=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:D=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:E=%"
if defined TOK_CHECK set "TOK_CHECK=%TOK_CHECK:F=%"
if defined TOK_CHECK goto :Confirm
set "TOKEN_FILE=%TEMP%\ResetDNS-Proxy-%~2.token"
if not defined TEMP goto :Confirm
if not exist "%TOKEN_FILE%" goto :Confirm
rem The file must also contain the token itself, not just exist with a
rem guessed name; it is deleted on use either way (one-time).
set "TOKEN_CONTENT="
set /p TOKEN_CONTENT=<"%TOKEN_FILE%"
del "%TOKEN_FILE%" >nul 2>&1
if not "%TOKEN_CONTENT%"=="%~2" goto :Confirm
set "CONFIRMED=1"
goto :CheckAdmin
:Confirm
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
set "CONFIRMED=1"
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
if /i "%~1"=="/elevated" if "%CONFIRMED%"=="1" (
    echo [ERROR] Still not running as administrator after elevation.
    echo         No changes were made. Right-click the file and choose
    echo         "Run as administrator" with your own account.
    pause
    color
    exit /b 1
)
echo Requesting administrative privileges...
set "RESET_SELF=%~f0"
rem One-time token: an unguessable GUID whose file (containing the GUID
rem itself) proves to the elevated copy that this parent already showed
rem the confirmation and got a Y. If it cannot be created, the elevated
rem copy simply asks again (safe fallback).
set "RESET_TOKEN="
for /f "delims=" %%T in ('powershell -NoProfile -Command "[guid]::NewGuid().ToString('N')" 2^>nul') do set "RESET_TOKEN=%%T"
set "TOKEN_FILE=%TEMP%\ResetDNS-Proxy-%RESET_TOKEN%.token"
if defined TEMP if defined RESET_TOKEN (>"%TOKEN_FILE%" echo %RESET_TOKEN%) 2>nul
if not defined TEMP set "RESET_TOKEN="
if defined TEMP if not exist "%TOKEN_FILE%" set "RESET_TOKEN="
rem Wait for the elevated copy and propagate its real exit code, so a
rem caller (automation, another script) never sees success before the
rem work is done, nor when the elevated window is cancelled or fails.
powershell -NoProfile -Command "try { $a=@('/elevated'); if($env:RESET_TOKEN){ $a+=@($env:RESET_TOKEN) }; $p=Start-Process -FilePath $env:RESET_SELF -ArgumentList $a -Verb RunAs -Wait -PassThru -ErrorAction Stop; exit $p.ExitCode } catch { exit 1 }"
set "CHILD_EXIT=%ERRORLEVEL%"
if defined TEMP if exist "%TOKEN_FILE%" del "%TOKEN_FILE%" >nul 2>&1
if "%CHILD_EXIT%"=="2" (
    echo Cancelled in the elevated window. No changes were made.
    color
    exit /b 2
)
if not "%CHILD_EXIT%"=="0" (
    echo [ERROR] Elevation was cancelled, or the elevated copy reported
    echo         a failure ^(exit code %CHILD_EXIT%^). See its window above.
    pause
    color
    exit /b %CHILD_EXIT%
)
color
exit /b 0

:Elevated
:: 3. Set current directory to the script location (not strictly needed;
::    every command below uses absolute registry paths).
set "PUSHED=0"
pushd "%~dp0"
if errorlevel 1 (
    echo [WARN] Could not switch to the script folder; continuing anyway.
) else (
    set "PUSHED=1"
)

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
if "%PUSHED%"=="1" popd
pause
color
if "%FAIL%"=="0" exit /b 0
exit /b 1

:: ============================================================================
:: Subroutines. FAIL is shared with the main body (no setlocal here).
:: ============================================================================

:SetDwordZero
rem %1 = registry key   %2 = value name   %3 = label
set "HIVE=%~1"
set "HIVE=%HIVE:~0,4%"
reg add "%~1" /v "%~2" /t REG_DWORD /d 0 /f >nul 2>&1
if errorlevel 1 (
    echo     [-] Failed to set %~3.
    set /a FAIL+=1
    set "STEPFAIL_%HIVE%_%~2=1"
) else (
    echo     [+] %~3.
)
exit /b 0

:RegValueState
rem %1 = registry key (HKCU\... or HKLM\...)   %2 = value name
rem Sets REG_STATE to present, absent or unreadable. A plain reg query
rem failure cannot tell "value does not exist" from "no permission to
rem read it"; the .NET registry API can (missing key/value returns
rem nothing, denied access throws), so an unreadable value is never
rem reported as absent.
set "REGQ_KEY=%~1"
set "REGQ_NAME=%~2"
set "REG_STATE=unreadable"
for /f "delims=" %%S in ('powershell -NoProfile -Command "try { $p=$env:REGQ_KEY; $i=$p.IndexOf([char]92); $h=$p.Substring(0,$i); $sub=$p.Substring($i+1); if($h -eq 'HKCU'){ $root=[Microsoft.Win32.Registry]::CurrentUser } elseif($h -eq 'HKLM'){ $root=[Microsoft.Win32.Registry]::LocalMachine } else { throw 'hive' }; $k=$root.OpenSubKey($sub,$false); if($null -eq $k){ 'absent' } else { try { if($k.GetValueNames() -contains $env:REGQ_NAME){ 'present' } else { 'absent' } } finally { $k.Close() } } } catch { 'unreadable' }" 2^>nul') do set "REG_STATE=%%S"
exit /b 0

:RemovePac
rem %1 = registry key   %2 = hive label
rem Presence is decided by the value existing, not by its text: an
rem empty-string AutoConfigURL is still present and is deleted, and an
rem unreadable value is a failure, never "nothing to remove".
call :RegValueState "%~1" AutoConfigURL
if "%REG_STATE%"=="absent" (
    echo     [+] No AutoConfigURL was set in %~2. Nothing to remove.
    exit /b 0
)
if not "%REG_STATE%"=="present" (
    echo     [-] Could not read AutoConfigURL in %~2 ^(permission?^); not removed.
    set /a FAIL+=1
    set "STEPFAIL_%~2_AutoConfigURL=1"
    exit /b 0
)
set "PACURL="
for /f "tokens=1,2*" %%A in ('reg query "%~1" /v AutoConfigURL 2^>nul') do (
    if /i "%%A"=="AutoConfigURL" set "PACURL=%%C"
)
if defined PACURL (
    setlocal EnableDelayedExpansion
    echo     Current AutoConfigURL in %~2: "!PACURL!"
    endlocal
) else (
    echo     Current AutoConfigURL in %~2: ^(empty string^)
)
reg delete "%~1" /v AutoConfigURL /f >nul 2>&1
if errorlevel 1 (
    echo     [-] Failed to remove AutoConfigURL from %~2.
    set /a FAIL+=1
    set "STEPFAIL_%~2_AutoConfigURL=1"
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
rem Compare and print through delayed expansion only: if the write
rem failed and a crafted string value survived, its quotes/ampersands
rem must stay inert text here, never become commands (same pattern as
rem the AutoConfigURL print in :RemovePac).
set "VOK=0"
setlocal EnableDelayedExpansion
if /i "!VVAL!"=="0x0" set "VOK=1"
if "!VOK!"=="0" echo     [-] Verification failed: %~3 %~2 is not 0 ^(read: "!VVAL!"^).
endlocal & set "VOK=%VOK%"
if "%VOK%"=="1" (
    echo     [+] Verified %~3 %~2 = 0.
) else (
    rem Do not count the same item twice when its write step already
    rem failed and was counted there.
    if not defined STEPFAIL_%~3_%~2 set /a FAIL+=1
)
exit /b 0

:VerifyAbsent
rem %1 = registry key   %2 = value name   %3 = hive label
rem "Absent" must be proven, not assumed from a failed read: an
rem unreadable value fails verification instead of passing it.
call :RegValueState "%~1" "%~2"
if "%REG_STATE%"=="absent" (
    echo     [+] Verified %~3 %~2 is absent.
) else if "%REG_STATE%"=="present" (
    echo     [-] Verification failed: %~3 %~2 still exists.
    if not defined STEPFAIL_%~3_%~2 set /a FAIL+=1
) else (
    echo     [-] Verification failed: %~3 %~2 could not be read ^(permission?^).
    if not defined STEPFAIL_%~3_%~2 set /a FAIL+=1
)
exit /b 0
