<div align="center">

English | [فارسی](README.FA.md)

# Reset-DNS-Proxy

**One click back to automatic DNS and no system proxy.**

A small batch script that undoes the most common causes of “connected but no internet”: after showing exactly what it will do and asking for confirmation, it resets DNS on **every** network adapter (including hidden ones, one by one) to automatic (DHCP), disables the Windows system proxy and automatic proxy detection, removes any PAC auto-configuration script (`AutoConfigURL`, HKCU + HKLM), resets the WinHTTP proxy to direct access, flushes the DNS cache, and re-reads the proxy values to verify them.

[![offline 100%](https://img.shields.io/badge/offline-100%25-0b7d72)](#safety)
[![zero dependencies](https://img.shields.io/badge/dependencies-0-2ea44f)](#requirements)
[![no telemetry](https://img.shields.io/badge/telemetry-none-0b7d72)](#safety)
[![Persian and English](https://img.shields.io/badge/i18n-fa%20%C2%B7%20en-d4a72c)](#features)
[![Apache 2.0 license](https://img.shields.io/badge/license-Apache--2.0-blue)](#license)

**Direct download (V6):** [Reset-DNS-Proxy.bat](https://github.com/Polaris-Void/Reset-DNS-Proxy/releases/download/V6/Reset-DNS-Proxy.bat)

</div>

---

## Features

- **Confirmation first** — everything that will change (and what is *not* backed up) is listed before the UAC prompt; cancelling changes nothing. The elevated copy skips the second prompt only with a one-time token from the confirming parent — a bare `/elevated` argument from a shortcut or another script still gets the full confirmation
- **DNS reset on all adapters** — including hidden adapters, one by one so a single failing adapter does not stop the rest; back to DHCP-assigned servers
- **System proxy disabled** — `ProxyEnable = 0` **and** `AutoDetect = 0` (automatic WPAD detection off) in both HKCU and HKLM Internet Settings
- **PAC script removed** — a leftover `AutoConfigURL` (HKCU **and** HKLM) is printed, then deleted; it can keep routing traffic through a proxy even with the proxy switch off
- **WinHTTP proxy reset** — `netsh winhttp reset proxy` back to direct access (the current WinHTTP proxy is shown first)
- **DNS cache flushed** — `ipconfig /flushdns`, so changes apply immediately, no reboot
- **Self-elevating after confirmation** — checks with `fsutil` and relaunches through UAC if needed; cancelling the prompt is reported and means no changes. Approve it with **your own account** (the script says so in its window): HKCU belongs to whoever approves. The first window waits for the elevated one and exits with its real exit code, so automation never sees success early or on cancellation
- Every step is checked: `[+]` / `[-]` per stage, the proxy values are read back and verified at the end, and the final message only claims success if every step succeeded

## Requirements

Windows 10/11 with PowerShell (built in). Administrator rights are requested automatically — approve the prompt with your own account, because the per-user proxy settings (HKCU) belong to the account that approves elevation.

## Usage

1. Download `Reset-DNS-Proxy.bat` (or the whole repository ZIP).
2. Double-click it, read the confirmation list, answer `Y`, then approve the UAC prompt with your own account.
3. Read the per-step `[+]` / `[-]` results. “All tasks completed successfully” means every step succeeded; otherwise the failed steps are counted. Press any key to close.
4. Reconnect or refresh your browser — DNS is now automatic and the system proxy is off.

## What it changes

<table width="100%">
<thead><tr><th align="left">Change</th><th align="left">Where</th><th align="left">Undo</th></tr></thead>
<tbody>
<tr><td align="left">DNS servers reset to automatic (DHCP) on all adapters</td><td align="left">Adapter IPv4/IPv6 DNS settings</td><td align="left">Set custom DNS again in Settings → Network, or `Set-DnsClientServerAddress`</td></tr>
<tr><td align="left">System proxy and automatic detection disabled (`ProxyEnable=0`, `AutoDetect=0`)</td><td align="left">HKCU + HKLM `...\Internet Settings`</td><td align="left">Re-enable the proxy / automatic detection in Settings → Network & Internet → Proxy</td></tr>
<tr><td align="left">PAC auto-configuration script removed (`AutoConfigURL` deleted, after being printed)</td><td align="left">HKCU + HKLM `...\Internet Settings`</td><td align="left">Re-enter the printed address in Settings → Network & Internet → Proxy → Use setup script</td></tr>
<tr><td align="left">WinHTTP proxy reset to direct access</td><td align="left">WinHTTP proxy configuration (`netsh winhttp`)</td><td align="left">Set it again with `netsh winhttp set proxy ...`</td></tr>
<tr><td align="left">DNS resolver cache flushed</td><td align="left">In-memory cache</td><td align="left">Nothing to undo — it refills automatically</td></tr>
</tbody></table>


## Safety

- ⚠️ **Custom DNS is removed** (for example a filtering DNS you set by hand). Note your current servers first if you may want them back — the script does not save them, and its confirmation screen says so before anything changes.
- ⚠️ If your workplace or school **requires** a proxy, disabling it will cut your connection there; re-enable it afterwards.
- The proxy server address itself (`ProxyServer`) is kept in the registry — only the on/off switch is set to off, so re-enabling restores it as it was. The PAC script address (`AutoConfigURL`) is different: it is **deleted**, after being printed in the window so you can note it down. It is not saved anywhere else.
- The WinHTTP proxy is reset to direct access; its previous value is shown in the window before the reset but not saved.
- VPN clients with their own DNS/proxy handling are not touched. Neither are per-connection (VPN/dial-up) proxy settings, `HTTP_PROXY`-style environment variables, or Group Policy proxy settings — if one of those forces a proxy, traffic can still go through it after a successful run.

## FAQ

**Will this fix “No internet” with a working Wi-Fi?**
Often, yes — if the cause was a stale manual DNS or a leftover proxy from removed software. It does not fix driver, router or ISP problems.

**Do I need to restart?**
No. The cache flush applies the change immediately.

**Does it change my IP address settings?**
No — only DNS server assignment and the proxy switch.

## License

Released under the [Apache License 2.0](LICENSE). See [SECURITY.md](SECURITY.md) for the security policy and disclaimer.
