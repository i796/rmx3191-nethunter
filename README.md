# Kali NetHunter reference port — Realme C25 (`RMX3191`)

> **RU:** Открытый reference-порт **Kali NetHunter** на Realme C25 (`RMX3191`, MediaTek Helio G70,
> Android 13 / Realme UI 4.0). Здесь **только исходники, патчи, конфиги и рецепт сборки** — без
> проприетарных блобов, без стоковой прошивки и без тулчейнов. Подробный журнал сборки (на русском):
> [`docs/PROGRESS.md`](docs/PROGRESS.md). Пошаговый рецепт пересборки: [`docs/BUILD.md`](docs/BUILD.md).
>
> **EN:** Open reference port of **Kali NetHunter** to the Realme C25 (`RMX3191`). This repo ships
> **source, patches, defconfig and a build recipe only** — no proprietary blobs, no stock firmware,
> no toolchains and no prebuilt boot images. It documents a reproducible build; you rebuild from your
> own device's published GPL sources.

---

## ⚠️ Read this first — legal & safety

This project describes modifications to a device **you own**, for **authorized security research
and education**. By using anything here you accept full responsibility.

- **Radio regulations.** The RTL8822BU recipe here can enable TX/injection on **5 GHz DFS channels
  (52–140)** by overriding the driver's radar (DFS) handling (`rtw_dfs_region_domain=3`). Transmitting
  on DFS channels without radar detection is **illegal in most jurisdictions** and can interfere with
  weather/aviation radar. Enable it **only** inside an RF-shielded or verified radar-free lab that you
  control, and only where your local law allows. **This is a lab-only override; it is not a default and
  you should not enable it on open air.** You are solely responsible for RF compliance in your country.
- **Pentesting scope.** Monitor mode and packet injection are for networks you **own** or have **explicit
  written authorization** to test. Unauthorized interception or attacks are illegal.
- **Bricking / warranty.** Unlocking the bootloader and flashing `boot.img` can brick the device, trips
  Android Verified Boot, and voids the warranty. Keep verified stock backups. Proceed at your own risk.
- **No proprietary redistribution.** This repo intentionally contains **no** Realme/MediaTek firmware,
  no stock partitions, no vendor `.ko` modules and no prebuilt boot images. Obtain the GPL kernel sources
  from Realme and build on your own device.

---

## What works (verified)

Software phases 0–7 complete and verified on hardware:

- Custom kernel **`4.19.191+`** built from Realme's published GPL sources, with the NetHunter Wi-Fi
  injection patches and `CONFIG_ATH9K_HTC=y`.
- **Vendor ABI preserved: 988/988 CRC** of the stock closed-source `.ko` modules match — the custom
  kernel boots with touchscreen, Wi-Fi, BT, camera, sound and root all working (see
  [`kernel/check_ko_crc.py`](kernel/check_ko_crc.py)).
- **Kali NetHunter 2026.3** Generic ARM64 Full on top of Magisk, Phantom-Process-Killer disabled.
- **Atheros AR9271** (TP-Link TL-WN722N v1, `0cf3:9271`) — 2.4 GHz monitor + injection, in-tree `ath9k_htc`.
- **Realtek RTL8822BU** (`0bda:b812`) — 2.4 + 5 GHz monitor + injection, via out-of-tree `88x2bu`
  (morrownr) cross-built as a loadable module and shipped as a Magisk module (kernel **not** rebuilt).
- Helper tooling, KeX/XFCE, Termux:X11 GUI launch, Kismet→KML, etc. (see `docs/PROGRESS.md`).

Remaining: **Phase 8** is hardware/ergonomics only (powered OTG hub, antenna, BT keyboard, case).

## Device profile

| | |
|---|---|
| Model | Realme C25 `RMX3191` (codename `even`, region EUEX/TR), A-only, dynamic `super` |
| SoC | MediaTek Helio G70 (`MT6768`/`MT6769`) |
| Firmware baseline | `RMX3191_11_F.19`, Android 13, Realme UI 4.0 |
| Kernel | `4.19.191+`, clang (AOSP `r383902`, 11.0.1) + LLD, `LLVM=1 LLVM_IAS=1` |
| boot partition | `/dev/block/mmcblk0p38`, exactly 33,554,432 B, header v2, page 2048 |

## Repo layout

```
kernel/
  realme_c25_nethunter.config   # the exact .config used for 4.19.191+ (GPL)
  stock_config.txt              # stock /proc/config.gz, for diffing against the above
  check_ko_crc.py               # verifies vendor .ko __versions CRCs vs Module.symvers
  patches/README.md             # which NetHunter patches are applied (upstream refs)
drivers/
  rtl8822bu/                    # out-of-tree 88x2bu port: our patch + Magisk recipe (NO .ko)
  ath9k-htc-fw/                 # AR9271 firmware Magisk recipe (NO .fw; points at linux-firmware)
scripts/                        # mon2 / mon5 (monitor-mode helpers), xrun, kismet-kml
docs/
  PROGRESS.md                   # full build journal (RU) — the authoritative record
  BUILD.md                      # English step-by-step rebuild recipe
```

## Build in one paragraph

Clone Realme's **kernel** and **vendor** GPL sources (both are required — see `docs/BUILD.md`), apply the
NetHunter `4.19` injection patches, drop in [`kernel/realme_c25_nethunter.config`](kernel/realme_c25_nethunter.config)
as `.config`, build with AOSP clang `r383902` (`LLVM=1 LLVM_IAS=1`, `ARCH=arm64`), then verify the vendor
`.ko` ABI with `kernel/check_ko_crc.py` **before** repacking `boot.img`. Full details in
[`docs/BUILD.md`](docs/BUILD.md).

## Prebuilt images

Not in git by design (they embed the stock ramdisk / are large binaries). If you publish flashable
artifacts, attach an **AnyKernel3 zip containing only your GPL `Image.gz`** (not a full stock-derived
`boot.img`) to a GitHub Release.

## Credits & upstream

- Kali NetHunter — https://gitlab.com/kalilinux/nethunter
- `kali-nethunter-kernel` (injection patches, `patches/4.19/`)
- morrownr `88x2bu-20210702` (RTL8822BU driver) — https://github.com/morrownr/88x2bu-20210702
- Realme kernel open source — `realme_C25_C25s_narzo-50A-AndroidT-kernel-source` + `-vendor-source`
- `open-ath9k-htc-firmware` / `linux-firmware` (AR9271 firmware)

## License

GPL-2.0-only. See [`LICENSE`](LICENSE) for per-component provenance.
