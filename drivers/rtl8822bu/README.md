# RTL8822BU (`0bda:b812`) — out-of-tree `88x2bu` for kernel `4.19.191+`

Adds a second external adapter (Realtek RTL8822BU, "AC1200" class, 2.4 + 5 GHz) alongside the AR9271.
The custom `4.19.191+` kernel has no in-tree driver for it, so morrownr's `88x2bu` is cross-compiled as
a **loadable module** and shipped via Magisk — **the kernel is not rebuilt**.

> **Lab-only DFS warning.** The Magisk service here loads the driver with
> `rtw_country_code=TR rtw_dfs_region_domain=3` to enable TX/injection on 5 GHz **DFS** channels
> (52–140). That bypasses radar protection and is **illegal on open air in most jurisdictions**. Use it
> only in an RF-shielded / verified radar-free lab you control. To disable, drop `rtw_dfs_region_domain=3`
> from [`magisk-module/service.sh`](magisk-module/service.sh) (2.4 GHz + non-DFS 5 GHz still work).

## Upstream

morrownr **`88x2bu-20210702`**, commit `418d71c` — https://github.com/morrownr/88x2bu-20210702
(GPL-2.0). Clone that, then apply our patch.

## Our patch

[`patches/0001-build-and-abi-fixes-kernel-4.19-aosp-clang.patch`](patches/0001-build-and-abi-fixes-kernel-4.19-aosp-clang.patch)
— three small changes needed to build against this tree with AOSP clang:

1. `Makefile`: `ccflags-y += -Wno-unknown-warning-option` — clang 11 rejects the GCC-only `-Wno-*`
   flags the Makefile adds in its gcc-12/13/14 sections, fatal under the kernel's `-Werror`.
   (Also flips `CONFIG_BR_EXT = n`.)
2. `os_dep/linux/usb_intf.c`: `extern int console_suspend_enabled;` → `extern bool …` — this kernel
   declares it as `bool` in `<linux/console.h>`.
3. `os_dep/linux/ioctl_cfg80211.c`: guard `WIPHY_FLAG_SUPPORTS_5_10_MHZ` (define to 0 if absent).

## Build

Same toolchain as the kernel (AOSP clang `r383902`). Build via the driver's **top-level Makefile**
(not `-C <kernelout> M=…` directly — `obj-m` is only populated inside its recursion):

```bash
cd 88x2bu-20210702           # upstream clone, with our patch applied
PATH=/path/to/clang-r383902/bin:$PATH \
make KSRC=/path/to/kernel/out ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- \
     LLVM=1 LLVM_IAS=1 -j"$(nproc)" modules
```

`CROSS_COMPILE=aarch64-linux-gnu-` is required (the 4.19 Makefile derives clang `--target` from it);
the GNU binutils themselves are not used (`LLVM_IAS=1` = integrated assembler, `LLVM=1` = LLVM linker).

## ABI / loadability

`vermagic` must match the vendor modules **byte for byte**:
`4.19.191+ SMP preempt mod_unload modversions aarch64`. With `MODVERSIONS=y` and
`MODULE_SIG=y`/`SIG_FORCE=n`, the unsigned `.ko` loads; `depends:` is empty (`CONFIG_CFG80211=y` is
built in). Verify params exist: `rtw_country_code`, `rtw_dfs_region_domain` (0:NONE 1:FCC 2:MKK 3:ETSI).

## Deploy (Magisk module)

Package your built `88x2bu.ko` with [`magisk-module/module.prop`](magisk-module/module.prop) and
[`magisk-module/service.sh`](magisk-module/service.sh) into
`/data/adb/modules/rtl8822bu_dfs/` (context `u:object_r:system_file:s0`). The late-start service waits
for `sys.boot_completed`, then `insmod`s the module if not already loaded. Harmless with no adapter
attached (the driver just waits for USB `0bda:b812`).

> The compiled `.ko` is **not** in this repo — build your own against your own kernel (the vermagic is
> specific to your build).

## Use

[`../../scripts/mon5`](../../scripts/mon5) auto-detects the `rtl88x2bu` interface (never touches
`wlan0`/`wlan1`, never runs `airmon-ng check kill`) and manages monitor mode:

```bash
mon5 status
mon5 up 100           # 5 GHz DFS ch 100 (lab only)
aireplay-ng -9 <iface>
airodump-ng --band a -c 100 <iface>
mon5 down
```

Injectable 5 GHz channels on this plan: `36 40 44 48 52 56 60 64 100 104 108 112 116 120 124 128 132
136 140` (144 and 149+ are disabled by the ETSI plan). 2.4 GHz: 1–13.
