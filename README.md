<div align="center">

English | [فارسی](README.FA.md)

# Reset-DNS-Proxy

**One click back to automatic DNS and no system proxy.**

A small self-elevating batch script that undoes the most common causes of “connected but no internet”: it resets DNS on **every** network adapter to automatic (DHCP), disables the Windows system proxy, removes any PAC auto-configuration script (`AutoConfigURL`), resets the WinHTTP proxy to direct access, and flushes the DNS cache.

[![offline 100%](https://img.shields.io/badge/offline-100%25-0b7d72)](#safety)
[![zero dependencies](https://img.shields.io/badge/dependencies-0-2ea44f)](#requirements)
[![no telemetry](https://img.shields.io/badge/telemetry-none-0b7d72)](#safety)
[![Persian and English](https://img.shields.io/badge/i18n-fa%20%C2%B7%20en-d4a72c)](#features)
[![Apache 2.0 license](https://img.shields.io/badge/license-Apache--2.0-blue)](#license)

</div>

---

## Features

- **DNS reset on all adapters** — `Set-DnsClientServerAddress -ResetServerAddresses`, back to DHCP-assigned servers
- **System proxy disabled** — `ProxyEnable = 0` in both HKCU and HKLM Internet Settings
- **PAC script removed** — a leftover `AutoConfigURL` (HKCU) is printed, then deleted; it can keep routing traffic through a proxy even with the proxy switch off
- **WinHTTP proxy reset** — `netsh winhttp reset proxy` back to direct access (the current WinHTTP proxy is shown first)
- **DNS cache flushed** — `ipconfig /flushdns`, so changes apply immediately, no reboot
- **Self-elevating** — checks with `fsutil` and relaunches through UAC if needed; cancelling the prompt is reported and means no changes
- Every step is checked: `[+]` / `[-]` per stage, and the final message only claims success if every step succeeded

## Requirements

Windows 10/11 with PowerShell (built in). Administrator rights are requested automatically — approve the prompt with your own account, because the per-user proxy settings (HKCU) belong to the account that approves elevation.

## Usage

1. Download `Reset-DNS-Proxy.bat` (or the whole repository ZIP).
2. Double-click it and approve the UAC prompt.
3. Read the per-step `[+]` / `[-]` results. “All tasks completed successfully” means every step succeeded; otherwise the failed steps are counted. Press any key to close.
4. Reconnect or refresh your browser — DNS is now automatic and the system proxy is off.

## What it changes

<table width="100%">
<thead><tr><th align="left">Change</th><th align="left">Where</th><th align="left">Undo</th></tr></thead>
<tbody>
<tr><td align="left">DNS servers reset to automatic (DHCP) on all adapters</td><td align="left">Adapter IPv4/IPv6 DNS settings</td><td align="left">Set custom DNS again in Settings → Network, or `Set-DnsClientServerAddress`</td></tr>
<tr><td align="left">System proxy disabled (`ProxyEnable=0`)</td><td align="left">HKCU + HKLM `...\Internet Settings`</td><td align="left">Re-enable the proxy in Settings → Network & Internet → Proxy</td></tr>
<tr><td align="left">PAC auto-configuration script removed (`AutoConfigURL` deleted, after being printed)</td><td align="left">HKCU `...\Internet Settings`</td><td align="left">Re-enter the printed address in Settings → Network & Internet → Proxy → Use setup script</td></tr>
<tr><td align="left">WinHTTP proxy reset to direct access</td><td align="left">WinHTTP proxy configuration (`netsh winhttp`)</td><td align="left">Set it again with `netsh winhttp set proxy ...`</td></tr>
<tr><td align="left">DNS resolver cache flushed</td><td align="left">In-memory cache</td><td align="left">Nothing to undo — it refills automatically</td></tr>
</tbody></table>


## Safety

- ⚠️ **Custom DNS is removed** (e.g. 1.1.1.1 / 8.8.8.8 or a filtering DNS). Note your current servers first if you may want them back — the script does not save them.
- ⚠️ If your workplace or school **requires** a proxy, disabling it will cut your connection there; re-enable it afterwards.
- The proxy server address itself (`ProxyServer`) is kept in the registry — only the on/off switch is set to off, so re-enabling restores it as it was. The PAC script address (`AutoConfigURL`) is different: it is **deleted**, after being printed in the window so you can note it down. It is not saved anywhere else.
- The WinHTTP proxy is reset to direct access; its previous value is shown in the window before the reset but not saved.
- VPN clients with their own DNS/proxy handling are not touched.

## FAQ

**Will this fix “No internet” with a working Wi-Fi?**
Often, yes — if the cause was a stale manual DNS or a leftover proxy from removed software. It does not fix driver, router or ISP problems.

**Do I need to restart?**
No. The cache flush applies the change immediately.

**Does it change my IP address settings?**
No — only DNS server assignment and the proxy switch.

## License

Released under the [Apache License 2.0](LICENSE). See [SECURITY.md](SECURITY.md) for the security policy and disclaimer.
