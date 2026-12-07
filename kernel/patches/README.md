# Kernel patches

The Wi-Fi monitor/injection support comes from **Kali NetHunter's** kernel patch set, not from this
repo. These GPL-2.0 patches are maintained upstream and are **referenced, not re-hosted**, to keep
authorship and provenance clean. Pull them from:

> `kali-nethunter-kernel/patches/4.19/`
> https://gitlab.com/kalilinux/nethunter/build-scripts/kali-nethunter-kernel

Apply, for this `4.19.191+` tree:

| Patch | Purpose |
|---|---|
| `add-wifi-injection-4.19.patch` | mac80211/cfg80211 monitor-mode channel + injection fixes |
| `fix-ath9k-naming-conflict.patch` | resolves an `ath9k`/`ath9k_htc` symbol naming clash |

**Not needed** on this tree:
- `fix-yylloc.dtc-lexer.lex.c_shipped.patch` — already fixed in `4.19.191`.
- `add-rtw88-drivers-4.19.patch` — we use the out-of-tree morrownr `88x2bu` instead
  (see [`../../drivers/rtl8822bu/`](../../drivers/rtl8822bu/)).

See [`../../docs/BUILD.md`](../../docs/BUILD.md) §3 for where these fit in the build.
