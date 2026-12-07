# AR9271 firmware (ath9k_htc) — Magisk recipe

The Atheros AR9271 (TP-Link TL-WN722N **v1**, `0cf3:9271`) needs its HTC firmware present at boot. The
custom kernel has `CONFIG_ATH9K_HTC=y` built in, so it looks for the firmware under the usual paths.

This directory is a **recipe only** — the firmware blobs are **not** re-hosted here. They are freely
redistributable and come from upstream; fetch them from either:

- `linux-firmware` → `ath9k_htc/htc_9271-1.4.0.fw` — https://gitlab.com/kernel-firmware/linux-firmware
- `open-ath9k-htc-firmware` (build from source) — https://github.com/qca/open-ath9k-htc-firmware

## Install

Place the firmware at **both** of these locations (some Android builds look in `vendor`, some in
`system/etc`), for both the versioned and unversioned names:

```
system/etc/firmware/ath9k_htc/htc_9271-1.4.0.fw
system/etc/firmware/htc_9271.fw
system/vendor/firmware/ath9k_htc/htc_9271-1.4.0.fw
system/vendor/firmware/htc_9271.fw
```

with SELinux context `u:object_r:vendor_file:s0` on the vendor paths. Package them with
[`magisk-module/module.prop`](magisk-module/module.prop) as a Magisk module.

Verified result on-device: `FW Version: 1.4`, `AR9271 Rev:1`, `HTC initialized with 33 credits`.

Monitor-mode helper for this adapter: [`../../scripts/mon2`](../../scripts/mon2) (interface is `wlan2`
on this device — see `docs/PROGRESS.md` §3).
