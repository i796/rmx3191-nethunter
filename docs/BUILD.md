# Rebuild recipe — custom `4.19.191+` NetHunter kernel for RMX3191

This is the English distillation of [`PROGRESS.md`](PROGRESS.md) §4 (the Russian journal is the
authoritative, more detailed record). Everything is built **from Realme's own published GPL sources
on your own device** — no blobs are redistributed here.

> Read the **legal & safety** section of the top-level [`README.md`](../README.md) before you flash
> anything. Keep a verified stock backup of `boot` and all `vbmeta*` partitions first.

## 1. Sources (BOTH Realme repos are mandatory)

The vendor repo provides the ~53 `vendor/oplus/...` symlink targets (touchscreen, charger, sensors,
`sched_assist`, audio) that the kernel repo references; without it the build fails.

- kernel: `realme-kernel-opensource/realme_C25_C25s_narzo-50A-AndroidT-kernel-source` (tag `RMX3430_11_F.16`)
- vendor: `realme-kernel-opensource/realme_C25_C25s_narzo-50A-AndroidT-vendor-source` (tag `RMX3430_11_F.16`)

Fix-ups needed after checkout:
- symlink `drivers/base/kernelFwUpdate -> ../../../vendor/oplus/kernel/touchpanel/kernelFwUpdate`
- symlinks `kernel-4.19 -> kernel_src` so the relative `#include "../../../../kernel-4.19/..."` in
  `oplus_battery_mtk6769R.h` resolves.

## 2. Toolchain

Exact stock toolchain: **AOSP Clang 11.0.1 (`r383902`, build `6443078`) + LLD 11.0.1**.

```
https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/android-11.0.0_r27/clang-r383902.tar.gz
```

Build flags: `LLVM=1 LLVM_IAS=1 ARCH=arm64` — **no** `CROSS_COMPILE_ARM32` (`CONFIG_COMPAT_VDSO` is off).
On OpenSSL 3/4 hosts, `scripts/sign-file` and `scripts/extract-cert` need
`PKG_CONFIG_PATH=/usr/lib/openssl-1.1/pkgconfig`. `bc` is required.

## 3. Patches

Apply from `kali-nethunter-kernel/patches/4.19/`:
- `add-wifi-injection-4.19.patch`
- `fix-ath9k-naming-conflict.patch`

`fix-yylloc` is **not** needed — already fixed in `4.19.191`. See [`../kernel/patches/README.md`](../kernel/patches/README.md).

## 4. Config

Use [`../kernel/realme_c25_nethunter.config`](../kernel/realme_c25_nethunter.config) as your `out/.config`.
Key choices (and why):

- `CONFIG_ATH9K_HTC=y`, `CONFIG_MAC80211=y`, `CONFIG_CFG80211=y`, `CONFIG_ATH9K_HW/COMMON=y`;
  `CONFIG_ATH9K=n`, `CONFIG_MAC80211_MESH=n`.
- `CONFIG_MODULE_SIG=y` **kept**, `CONFIG_MODULE_SIG_FORCE=n` **cleared** — so unsigned out-of-tree
  modules load while the stock signed vendor modules still verify. `CONFIG_MODVERSIONS=y`.
- `CONFIG_CFG80211_WEXT=n` and `CONFIG_SYSVIPC=n` are **deliberately off**: turning either on changes
  the layout of `struct wiphy`/`struct wireless_dev` and `struct task_struct`, which breaks the CRC
  (symbol versions) of the stock closed `wlan_drv_gen4m.ko` / `wmt_drv.ko` / `fmradio_drv_mt6631.ko`.
  Modern `iw`/aircrack-ng use nl80211, so WEXT is unneeded. The only known cost of `SYSVIPC=n` is that
  PostgreSQL's `shmget` fails → run Metasploit without `msfdb`.

Diff `stock_config.txt` against the shipped config to see exactly what changed.

## 5. Build + verify ABI (do this BEFORE repacking boot.img)

```bash
PATH=/path/to/clang-r383902/bin:$PATH \
make O=out ARCH=arm64 LLVM=1 LLVM_IAS=1 -j"$(nproc)"
# then verify every stock vendor .ko still matches the kernel's symbol CRCs:
python3 kernel/check_ko_crc.py   # expect: 10/10 modules, 988/988 symbols, 0 mismatches
```

If any CRC mismatches, **do not flash** — a config change moved a struct layout. Fix the config and
rebuild (ccache makes this ~1 min).

## 6. Repack boot.img (A-only, header v2)

`boot.img` is header_version 2, page_size 2048, a clean gzip `Image.gz` (no appended DTB), separate
`kernel_dtb`, with an `AVBf` footer. Use `magiskboot unpack -n -h` / `repack -n` to avoid a double-gzip.
Patch the repacked image with Magisk, flash, and read it back to confirm.

**AVB safety:** `AvbVBMetaImageHeader.flags` (bytes `0x78..0x7B`, big-endian u32) `flags=3` is allowed
**only on the top `vbmeta`**; `vbmeta_system` and `vbmeta_vendor` must stay 100% stock (`flags=0`).
**Never** relock the bootloader without a full stock restore, and **never** downgrade below `F.19`.

## 7. External adapters

- **RTL8822BU** out-of-tree driver + lab DFS override: see [`../drivers/rtl8822bu/README.md`](../drivers/rtl8822bu/README.md).
- **AR9271** firmware Magisk recipe: see [`../drivers/ath9k-htc-fw/README.md`](../drivers/ath9k-htc-fw/README.md).
- Monitor-mode helpers: [`../scripts/`](../scripts) (`mon2` for AR9271, `mon5` for RTL8822BU).
