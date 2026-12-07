# Прогресс проекта: Realme C25 (`RMX3191`) → Kali NetHunter CyberDeck

**Дата обновления:** 2026-12-06  
**Базовый план:** `cyberdeck-plan (3).md` (лежит в этой же папке, не изменялся)  
**Текущая точка:** **Вся программная часть (Фазы 0–7) ПОЛНОСТЬЮ ЗАВЕРШЕНА И ПРОВЕРЕНА!**  
Кастомное ядро `4.19.191+` (`CONFIG_ATH9K_HTC=y` + патч инъекции, **988/988** CRC вендорных `.ko`), прошивка AR9271 (`htc_9271-1.4.0.fw`), **Kali NetHunter 2026.3 Generic ARM64 Full**, `monitor mode`, channel hopping и `packet injection` на `TL-WN722N v1` (`0cf3:9271`, интерфейс **`wlan2`**) работают при включённом встроенном Wi-Fi (`wlan0`).  
Осталась только **Фаза 8** (железо/эргономика кибердека: активный OTG-хаб с защитой от обратного тока, антенна 2.4 ГГц RP-SMA, BT-клавиатура, корпус).

---

## 1. Статус по фазам

| Фаза | Содержание | Статус |
|---|---|---|
| **Фаза 0** | Проверка среды, тест BROM, полный бэкап стоковых разделов (2 копии), проверка USB ID адаптера (`0cf3:9271`) | ✅ **ГОТОВО** (`23/23 SHA-256 OK`, `0cf3:9271` подтверждён) |
| **Фаза 1** | Разблокировка загрузчика (`mtkclient` `da seccfg unlock` + `e metadata,userdata,md_udc`) | ✅ **ГОТОВО** (`ro.boot.flash.locked=0`, `orange`) |
| **Фаза 2** | Root Magisk 31.1 + корректное отключение AVB + Global Namespace + BusyBox | ✅ **ГОТОВО** (`uid=0(root)`, `mnt_ns=0`) |
| **Фаза 3** | Снятие `/proc/config.gz`, разбор заголовка `boot.img`, снятие `vermagic`/ABI вендорных `.ko` | ✅ **ГОТОВО** |
| **Фаза 4** | Сборка кастомного ядра `4.19.191+` (`CONFIG_ATH9K_HTC=y` + инъекция), **988/988** CRC OK, перепаковка `boot.img`, патч в Magisk, прошивка + readback OK | ✅ **ГОТОВО** (тачскрин, Wi-Fi, BT, камера, звук, root, все 9 `.ko` работают) |
| **Фаза 5** | Magisk-модуль `ath9k-htc-fw` (`htc_9271-1.4.0.fw` + `htc_9271.fw`) + физический тест OTG (`0cf3:9271`) | ✅ **ГОТОВО** (`FW Version: 1.4`, `33 credits`, `AR9271 Rev:1`) |
| **Фаза 6** | Установка `Kali NetHunter 2026.3 Generic ARM64 Full`, фикс Phantom Process Killer, `NetHunter Terminal`, `apt-get update` | ✅ **ГОТОВО** (`Kali 2026.3`, 29 ГБ свободно, `apt-get update` OK, без ошибки `127`) |
| **Фаза 7** | Полевой тест `monitor mode` + channel hopping + `packet injection` на **`wlan2`** | ✅ **ГОТОВО** (`airodump-ng wlan2` OK, `aireplay-ng --test wlan2` OK, `wlan0` не отвалился) |
| **Фаза 8** | Подбор и покупка активного OTG-хаба с защитой от обратного тока, антенны 2.4 ГГц RP-SMA, BT-клавиатуры, корпуса | ⏳ **ОПЦИОНАЛЬНО / ДАЛЬШЕ** |

---

## 2. Профиль устройства (текущее проверенное состояние)

- **Модель:** Realme C25 (`RMX3191`, `product:RMX3191TR`, регион `EUEX` / `TR_all`, кодовое имя `even`, PCB `20762`)
- **SoC:** MediaTek Helio G70 (`MT6768`/`MT6769`, HW code `0x707`)
- **Прошивка:** `RMX3191_11_F.19` (`RMX3191_11.F.19_3190_202406242021`), **Android 13**, Realme UI V4.0, патч безопасности `2024-06-05`
- **Разметка:** **A-only** (без слотов `_a`/`_b`, динамический `super`, нет `vendor_boot`/`init_boot`, `boot` = `/dev/block/mmcblk0p38`, ровно `33,554,432` Б)
- **BROM:** **ОТКРЫТ** (`SBC=True`, `SLA=False`, `DAA=True`, `Cmd 0xC8 blocked=False`; `mtkclient` v2.1.4 через `Kamakiri` + `MTK_DA_V5.bin` под нативным Linux)
- **Официальный Deep Testing:** отклонён сервером Realme, загрузчик разблокирован через `mtkclient` (`SecCfgV4`).
- **Активное ядро:**
  ```text
  Linux version 4.19.191+ (cyberdeck@kalin) (Android (6443078 based on r383902) clang version 11.0.1 (https://android.googlesource.com/toolchain/llvm-project b397f81060ce6d701042b782172ed13bee898b79), LLD 11.0.1 (/buildbot/tmp/tmp6_m7QH b397f81060ce6d701042b782172ed13bee898b79)) #1 SMP PREEMPT Sat Dec 5 20:21:40 UTC 2026
  ```
- **Root / модули Magisk (`31.1:MAGISK:R`, `mnt_ns=0` Global Namespace):**
  - `ath9k-htc-fw` — `ath9k_htc/htc_9271-1.4.0.fw` (51 008 Б) + `htc_9271.fw` (50 980 Б) в `/vendor/firmware/` (`u:object_r:vendor_file:s0`) и `/system/etc/firmware/`
  - `nethunter` — **Kali NetHunter 2026.3 Generic ARM64 Full** (`v1.4.0`), включает `busybox_nh-1.38.0` (`/system/bin/busybox -> busybox_nh`), `bootkali*`, chroot `/data/local/nhsystem/kali-arm64` (`kalifs -> /data/local/nhsystem/kali-arm64`) и 5 APK (`NetHunter`, `NetHunterTerminal`, `NetHunterKeX`, `NetHunterStore`, `NetHunterStorePrivilegedExtension`).
- **Phantom Process Killer (Android 13):** отключён и сохраняется после перезагрузки:
  - `settings_enable_monitor_phantom_procs=false`
  - `max_phantom_processes=2147483647`
  - `sync_disabled_for_tests=persistent`
- **Свободно на `/data`:** **31 ГБ** из 47 ГБ (35% занято; 7 проверенных дубликатов установщиков удалены из `/sdcard/Download/`, все оригиналы и SHA-256 сохранены на ПК).
- **Установленные open-source Android-приложения для сетевой диагностики (`phase6/apps/`, удалены устаревшие/несовместимые `Intercepter-NG`, `Nexmon`, `Hijacker`; `Root Checker` оставлен):**
  - `PCAPdroid` `2.0.5` (`com.emanuelef.remote_capture`)
  - `WiFiAnalyzer` `3.3.1` (`com.vrem.wifianalyzer`)
  - `Network Survey` `2.1` (`com.craxiom.networksurvey`)
  - `Port Authority` `2.4.5-free` (`com.aaronjwood.portauthority.free`)
  - `AVNC` `3.3.1` (`com.gaurav.avnc`)
  - `Termux:Widget` `0.15.0` (`com.termux.widget`, подпись совпала с F-Droid `com.termux`, 10 скриптов в `~/.shortcuts` готовы)
- **Удобные утилиты в chroot:**
  - `/usr/local/bin/mon2` (`up [ch]`, `down`, `ch <1-14>`, `status`, `help`) — автопоиск интерфейса `ath9k_htc` (`wlan2`), защита от перехвата `wlan0`, без `airmon-ng check kill` (копия: `cyberdeck/phase6/mon2`).
  - **NetHunter KeX (`TigerVNC + XFCE`):** исправлена миграция TigerVNC в Kali 2026.3 (`~/.vnc` → `~/.config/tigervnc` для `root` и `kali`), задан пароль (`vncpasswd`), локальный запуск `vncserver :1 -localhost yes -geometry 1280x720 -depth 24` (`127.0.0.1:5901`) проверен под `SELinux = Enforcing` и без `CONFIG_SYSVIPC` (`xfce4-session` + `xfwm4` + `dbus` стартуют чисто).
  - **Доустановленные GUI / Web-UI / TUI:** `bettercap-ui` (`/usr/share/bettercap/ui`), `zenmap`, `sparrow-wifi`, `fern-wifi-cracker`, `etherape`, `termshark`, `wavemon`, `horst`, `btop`, `htop`, `mc`, `iftop`, `mtr-tiny`, `wireless-tools` (помимо предустановленных `kismet`, `bettercap`, `wireshark`, `tshark`, `wifite`, `tmux`, `nmap`, `metasploit-framework`).
  - **Ярлыки запуска GUI без KeX (`Termux:X11`, аппаратный EGL 1.4, `-nolisten tcp`):**
    - `/data/local/nhsystem/xrun-android.sh` (копия: `cyberdeck/phase6/xrun-android.sh`) — поднимает `com.termux.x11.CmdEntryPoint :0` напрямую из APK `com.termux.x11` (сокет сразу в `/tmp/.X11-unix/X0` внутри chroot, с `am force-stop com.termux.x11` при перезапуске/остановке, `QT_X11_NO_MITSHM=1`, `LANG=C.UTF-8`, работает под `SELinux = Enforcing`), проверен живым запуском `Wireshark 4.6.10`.
    - `/usr/local/bin/xrun` (симлинк `/usr/bin/xrun`, копия: `cyberdeck/phase6/xrun`) — запуск любого GUI из Kali Terminal в уже запущенный `Termux:X11`.
    - Кнопки добавлены в **NetHunter → Custom Commands** (id `1` исправлена `android → kali`, добавлены id `7..24`, бэкап исходной БД: `cyberdeck/phase6/CustomCommandsFragment.bak`), ярлыки `.desktop` на `/root/Desktop` и `/home/kali/Desktop`, скрипты `~/.shortcuts/` в Termux (для виджета `Termux:Widget`).
  - **Kismet + GPS → KML:** настроен `/etc/kismet/kismet_site.conf` (`gps=gpsd:host=localhost,port=2947,reconnect=true`, `log_prefix=/root/kismet_logs/`, `httpd_bind_address=127.0.0.1:2501`), установлен скрипт `/usr/local/bin/kismet-kml` (копия: `cyberdeck/phase6/kismet-kml`) и кнопка `#24 Web: Export Kismet KML` для экспорта последнего `.kismet`-лога в `/sdcard/Download/wifi_map_*.kml`.
- **Все 9/9 стоковых модулей загружены:** `wlan_drv_gen4m`, `wmt_drv`, `wmt_chrdev_wifi`, `bt_drv_connac1x`, `gps_drv`, `fmradio_drv_mt6631`, `connfem`, `fpsgo`, `udc_lib`.
- **Адаптер Wi-Fi (физически подтверждён):** **TP-Link TL-WN722N v1**, `ID 0cf3:9271 Qualcomm Atheros Communications AR9271 802.11n` (`Atheros AR9271 Rev:1`, `FW Version: 1.4`, `HTC initialized with 33 credits`).

---

## 3. Памятка по работе с адаптером (важно!)

1. **Имя интерфейса на Realme C25 (Android 13) — `wlan2` (НЕ `wlan1`!):**
   - `/sys/class/net/wlan0` → встроенный MediaTek (`/sys/bus/platform/drivers/wlan`)
   - `/sys/class/net/wlan1` → второй встроенный MediaTek (`/sys/bus/platform/drivers/wlan`)
   - **`/sys/class/net/wlan2`** (`phy2`) → внешний `TL-WN722N v1` (`ath9k_htc`)
   - Проверить наверняка: `grep -l ath9k_htc /sys/class/net/wlan*/device/uevent`
2. **Встроенный Wi-Fi держать ВКЛЮЧЁННЫМ** до подключения адаптера.
3. **НИКОГДА не запускать `airmon-ng check kill`** — сломает системный Wi-Fi Android до перезагрузки.
4. **Включать «OTG-подключение»** в «Дополнительных настройках» Realme (автоотключение через ~10 мин простоя).
5. **Перевод в режим монитора и тест (строго на своей тестовой 2.4 ГГц сети):**
   ```bash
   ip link set wlan2 down
   iw dev wlan2 set type monitor
   ip link set wlan2 up
   iw dev
   aireplay-ng --test wlan2
   airodump-ng wlan2
   ```
   *(Зелёный LED адаптера начинает мигать только после `ip link set wlan2 up` и активности, не при простом втыкании.)*
6. **SELinux:** ядро стартует в `Enforcing`; приложение NetHunter при запуске chroot (`bootkali_init`) может переводить SELinux в `Permissive` — при необходимости вернуть `su -c setenforce 1` (chroot `iw dev` проверен в `Enforcing`).

---

## 4. Критические технические находки (для воспроизведения / пересборки)

### 4.1. Исходники ядра (ОБЯЗАТЕЛЬНЫ ОБА репозитория Realme!)
- `https://github.com/realme-kernel-opensource/realme_C25_C25s_narzo-50A-AndroidT-kernel-source.git` (`RMX3430_11_F.16`)
- `https://github.com/realme-kernel-opensource/realme_C25_C25s_narzo-50A-AndroidT-vendor-source.git` (`RMX3430_11_F.16`) — содержит все 53 цели симлинков `vendor/oplus/...` (тачскрин `oplus_touchscreen` / `ILITEK9882N`, зарядка `oplus_charger` / `MTK6769R`, сканеры отпечатков, сенсоры, `sched_assist`, аудио).
- Исправленный симлинк: `drivers/base/kernelFwUpdate -> ../../../vendor/oplus/kernel/touchpanel/kernelFwUpdate`, плюс симлинки `kernel-4.19 -> kernel_src` (нужны относительным `#include "../../../../kernel-4.19/..."` в `oplus_battery_mtk6769R.h`).

### 4.2. Компилятор и сборка (Arch Linux / CachyOS, `ext4`)
- **Точный стоковый тулчейн:** **AOSP Clang 11.0.1 (`r383902`, build `6443078`) + LLD 11.0.1** (`LLVM=1 LLVM_IAS=1`, без `CROSS_COMPILE_ARM32`, т.к. `CONFIG_COMPAT_VDSO` выключен).
- URL: `https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/android-11.0.0_r27/clang-r383902.tar.gz`
- Для `scripts/sign-file` и `scripts/extract-cert` на OpenSSL 4.x использован `PKG_CONFIG_PATH=/usr/lib/openssl-1.1/pkgconfig`.
- В `cyberdeck/phase4/.ccache` сохранён кэш сборки (`ccache clang`), повторные пересборки займут ~1 минуту.
- Патчи NetHunter (`kali-nethunter-kernel-builder/patches/4.19/`): `add-wifi-injection-4.19.patch`, `fix-ath9k-naming-conflict.patch` (`fix-yylloc` не нужен — уже исправлено в `4.19.191`).

### 4.3. ABI вендорных `.ko` (988/988 CRC OK!)
- `UTS_RELEASE="4.19.191+"`
- `CONFIG_MODULE_SIG=y` (оставить!), `CONFIG_MODULE_SIG_FORCE=n` (отключить только `_FORCE`).
- Включены: `CONFIG_MAC80211=y`, `CONFIG_MAC80211_LEDS=y`, `CONFIG_ATH_COMMON=y`, `CONFIG_ATH9K_HW=y`, `CONFIG_ATH9K_COMMON=y`, `CONFIG_ATH9K_HTC=y`; выключены: `CONFIG_MAC80211_MESH=n`, `CONFIG_ATH9K=n`.
- **`CONFIG_CFG80211_WEXT` и `CONFIG_SYSVIPC` намеренно оставлены выключенными:**
  - `CONFIG_CFG80211_WEXT=y` меняет layout `struct wiphy` и `struct wireless_dev` (39 ссылок в `wlan_drv_gen4m.ko`); современные `iw`/`aircrack-ng`/`airodump-ng`/`aireplay-ng` работают по `nl80211`.
  - `CONFIG_SYSVIPC=y` меняет layout `struct task_struct` (`wake_up_process`/`kthread_create_on_node`/`kthread_stop` в `wlan_drv_gen4m.ko`, `wmt_drv.ko`, `fmradio_drv_mt6631.ko`). Все Wi-Fi/сетевые утилиты, GUI и KeX/XFCE работают без `SYSVIPC`; **единственное ограничение (проверено на PostgreSQL 18):** даже с `shared_memory_type = mmap` PostgreSQL делает 56-байтный lock-вызов `shmget(size=56)` (`ENOSYS`), поэтому `msfconsole` работает без БД `msfdb` (если позже понадобится PostgreSQL — можно пересобрать ядро за ~1 мин с `ccache`, вынеся `sysvsem`/`sysvshm` в конец `struct task_struct` с сохранением CRC).
- Результат `cyberdeck/phase4/check_ko_crc.py`: **10/10 модулей, 988/988 ссылок, `0` расхождений, `0` пропавших**.

### 4.4. Формат `boot.img`, `vbmeta` и правила безопасности
- `boot.img`: `header_version=2`, `page_size=2048`, `header_size=1660`, `os_version=0x18000186`, размер `33,554,432` Б, чистый gzip `Image.gz` (без приклеенного DTB), отдельный `kernel_dtb` (`138,615` Б @ `0x4bc80000`, `d7b7ab1e`), `AVBf` footer. Перепаковка через `magiskboot unpack -n -h` / `repack -n` (чтобы не получить двойной gzip!).
- `AvbVBMetaImageHeader.flags` (байты `0x78..0x7B`) — big-endian `uint32_t`; `flags=3` допустим **ТОЛЬКО на верхнем `vbmeta`**, а `vbmeta_system` и `vbmeta_vendor` обязаны оставаться **100% стоком (`flags=0`)**. Не запускать старые `phase2_mtk.sh` / `phase2_root.sh`.
- **НИКОГДА не блокировать загрузчик (`seccfg lock`)** без полного отката на сток и **НИКОГДА не делать даунгрейд** ниже `F.19`.

---

## 5. Карта ключевых файлов и SHA-256 (каталог `cyberdeck/` в корне проекта)

- **Стоковый бэкап `F.19` (23/23 SHA-256 OK, не тронут):** `backup_stock_F19_20261205_145911/` *(2-я копия на флешке Ubuntu Live USB)*
  - `boot.img` — `19832d0497dbc1657c0e1fa0d4bf5ff1be9db40d1a135f471870b26733795ed9` (SHA-1 `456781229da43b6dbd12578f9b94aea64de34ccc`)
- **Откат Фазы 2 (стоковое ядро + рабочий root Magisk 31.1, 4/4 SHA-256 OK):** `phase2_fixed/`
  - `vbmeta_top_flags3_be.img` — `f3f0cb068714710992a347bf1d1e925ea9572b60ab44654ea298545242eb53a1`
  - `vbmeta_system.img` — `5119305cd3925da15e3e339bd88baace22b4304f268af085e175b3769e5c4667`
  - `vbmeta_vendor.img` — `03f87e7494cd6565203c3a29df12d42a5a4d31b3001588929aefa4ccaa85c20a`
  - `magisk_patched.img` — `f7473aa1f0d497e96a72476c5ccb7b0355dd7f1be6ec8cd55fe09f4fc3560c59`
  - `fix_root_now.sh` — `91ad0534ca28c6ceb47e7a5d86bc1a9795181fc0fc79789054fe208b1f09c91a`
- **Фаза 4 (кастомное ядро `4.19.191+` + Magisk 31.1 — ПРОШИТО):** `phase4/`
  - `out/arch/arm64/boot/Image.gz` (`17,182,919` Б) — `a95e88a1950f0c0fc4625944e81b377fc366d82195efbfc13699b32507d96c5b`
  - `custom_boot_unpatched.img` (`33,554,432` Б) — `b471ab8a8b623fcc4554999068f60b5527d86a969467dfb0bc026a4b2425aee2` (SHA-1 `27d96c91c59963212f00fa3a45979c1c250ae45e`)
  - `custom_boot_magisk.img` (`33,554,432` Б, на телефоне `magisk_patched-31100_qr2x3.img`) — `a604023a29a09f0a8f3aca903f3e9677759eaedd6954afacf78316d6a3d18590`
  - `check_ko_crc.py`, `vendor_ko/` (10 `.ko`), `tools/magiskboot`, `tools/platform-tools/`
- **Фаза 5 (Magisk-модуль прошивки AR9271 — УСТАНОВЛЕН):** `phase5/`
  - `ath9k-htc-fw-magisk.zip` (`116,951` Б) — `9bfb3bc3adde4739f99b5cb71e2028dc39b3fec379fad3744fb10056712ae017`
  - `htc_9271-1.4.0.fw` (`51,008` Б) — `78f7d592a95b419a02fde7440f30c606fc31a871cf0ce150ced40d4857173eb0`
  - `htc_9271.fw` (`50,980` Б) — `b5c123f9a8f2b0388eddd630860c100b4fe889ccdb4fcf24bc88b0fe2df3e59e`
- **Фаза 6 (Kali NetHunter 2026.3 Generic ARM64 Full — УСТАНОВЛЕН):** `phase6/`
  - `kali-nethunter-2026.3-generic-arm64-full.zip` (`2,035,365,099` Б) — `838642d47250fbc70520fea6ad7937af2ab074db86708193c50a5679b7743814`
  - `apps/` — 6 официальных FOSS APK (`PCAPdroid 2.0.5`, `WiFiAnalyzer 3.3.1`, `Network Survey 2.1`, `Port Authority 2.4.5`, `AVNC 3.3.1`, `Termux:Widget 0.15.0`) и `apps/SHA256SUMS.txt`
- **Прочее:**
  - `stock_config.txt` — `655d7be6c76917f9ac277ecd17931e1ba3de967dcc57e0679e6b63a3ffde3e9b`
  - `stock_config.gz` — `e45dd32f0c8b9e47d17191091f895408da6f9f40a83d910dedac52f0b0bc2128`
  - `apk/Magisk-v31.1.apk` — `89cefac0a318afa39fb3880c45c87b036c05bc1ebf02a7a715b7f8d7c26ac6e7`
  - `modules/BusyBox-NDK.zip` — `f770e1cb005b5a99e792d75e742e9c1d4dabf6632de5d2eeac7d6aba4930b4f1`

---

## 6. Оставшийся шаг — Фаза 8 (железо кибердека)

- [ ] Активный USB-OTG-хаб с внешним питанием (5 В от пауэрбанка) и защитой от обратного тока (backfeed) — Realme C25 не заряжается одновременно с OTG-хостом; телефон питается от своей батареи 6000 мА·ч.
- [ ] Сменная антенна **RP-SMA строго на 2.4 ГГц** (5–9 dBi) для `TL-WN722N v1`.
- [ ] Компактная **Bluetooth-клавиатура** с тачпадом (экономит USB-порты и питание OTG).
- [ ] Короткие угловые USB-кабели и продуваемый корпус / 3D-печатное шасси.
- [x] Удалить дубликаты установщиков из `/sdcard/Download/` на телефоне (освобождено ~2.0 ГБ → 31 ГБ свободно).
- [ ] *(Опционально)* Сделать резервную копию `custom_boot_magisk.img` и `ath9k-htc-fw-magisk.zip` на флешку Ubuntu Live USB.

---

## 7. Второй адаптер — Realtek RTL8822BU (5 ГГц + DFS) на телефоне (2026-12-06)

**Задача:** добавить к AR9271 (2.4 ГГц) внешний **RTL8822BU** (`0bda:b812`, "AC1200 Techkey"), 2.4+5 ГГц, с инъекцией на 5 ГГц включая DFS-каналы 52–140. Драйвера `88x2bu` в кастомном ядре `4.19.191+` нет → собран как **out-of-tree `.ko`** и доставлен Magisk-модулем (ядро НЕ пересобиралось).

### 7.1. Сборка `88x2bu.ko` (arm64) против `phase4/out`
- Исходники: morrownr `88x2bu-20210702` (копия на ПК `~/.local/src/88x2bu-20210702`), чистая копия для arm64-сборки в `phase7_rtl8822bu/88x2bu-src/`.
- Тулчейн — тот же, что Фаза 4: `phase4/clang-r383902` (AOSP Clang 11.0.1). `bc` требовался для подготовки ядра (был удалён после Фазы 4 — переустановлен: `pacman -S bc`).
- Команда (верхний Makefile morrownr, НЕ `-C out M=…` напрямую — иначе `obj-m` пуст, т.к. `CONFIG_RTL8822BU=m` экспортится только в его рекурсии):
  ```bash
  cd phase7_rtl8822bu/88x2bu-src
  PATH=phase4/clang-r383902/bin:$PATH \
  make KSRC=phase4/out ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- \
       LLVM=1 LLVM_IAS=1 -j$(nproc) modules
  ```
  `CROSS_COMPILE=aarch64-linux-gnu-` обязателен: ядро 4.19 берёт `--target` clang из него (Makefile:528). Сами GNU-бинутилы не нужны (`LLVM_IAS=1` = встроенный ассемблер, `LLVM=1` = llvm-линкер).
- **Два правки в исходниках драйвера (в `88x2bu-src/`, НЕ в оригинале на ПК):**
  1. `Makefile`: добавлен `ccflags-y += -Wno-unknown-warning-option` — clang 11 не знает GCC-флаги (`-Wno-stringop-overread` и пр. из секций gcc-12/13/14), под `-Werror` это фатально.
  2. `os_dep/linux/usb_intf.c`: `extern int console_suspend_enabled;` → `extern bool …` (в этом ядре переменная `bool`, `<linux/console.h>`).

### 7.2. Проверка ABI (критично!)
- **vermagic совпадает байт-в-байт** с вендорными `.ko`: `4.19.191+ SMP preempt mod_unload modversions aarch64`.
- `MODVERSIONS=y` + `MODULE_SIG=y`/`SIG_FORCE=n` → неподписанный `.ko` грузится. `depends:` пусто (`CONFIG_CFG80211=y` вкомпилен, не модуль).
- Параметры на месте: `rtw_dfs_region_domain` (0:NONE 1:FCC 2:MKK **3:ETSI**), `rtw_country_code`.
- Живой тест на телефоне: `insmod 88x2bu.ko rtw_country_code=TR rtw_dfs_region_domain=3` → **rc=0**, `lsmod` показал `88x2bu`, `/sys/module/88x2bu/parameters/` = `3` и `TR`, dmesg: `usbcore: registered new interface driver rtl88x2bu`. (Адаптер при этом был в ПК — драйвер регистрируется и ждёт устройство; бинд произойдёт при OTG.)

### 7.3. Деплой (постоянный)
- **Magisk-модуль установлен прямо в** `/data/adb/modules/rtl8822bu_dfs/` (`module.prop` + `service.sh` + `88x2bu.ko`, контекст `u:object_r:system_file:s0`). `service.sh` (late_start) ждёт `sys.boot_completed`, затем `insmod … rtw_country_code=TR rtw_dfs_region_domain=3`, если ещё не загружен. Грузится при каждой загрузке, безвреден без адаптера.
- Хелпер **`mon5`** в chroot (`/usr/local/bin/mon5`, аналог `mon2`): автодетект интерфейса по драйверу `rtl88x2bu` (имя wlan2/wlan3 не важно), `up [ch]`/`down`/`ch`/`status`, валидация каналов, защита `wlan0/wlan1`, поддержка 5 ГГц + DFS.
- Инъекционные 5 ГГц каналы: **36 40 44 48 52 56 60 64 100 104 108 112 116 120 124 128 132 136 140** (144 и 149+ отключены планом ETSI, как и на ПК). 2.4 ГГц: 1–13.
- **Копии артефактов на ПК:** `phase7_rtl8822bu/88x2bu.ko` (5.8 МБ, strip), `phase7_rtl8822bu/magisk_module/`, `phase7_rtl8822bu/mon5`, `phase7_rtl8822bu/88x2bu-src/` (патченые исходники), логи сборки `build*.log`.

### 7.4. Как протестировать (OTG на телефоне)
1. Переткнуть RTL8822BU из ПК в телефон через OTG (включить «OTG-подключение» в настройках Realme), встроенный Wi-Fi держать ВКЛючённым.
2. В Kali Terminal: `mon5 status` → должен найти адаптер; `mon5 up 100` (5 ГГц DFS-канал).
3. Тест инъекции: `aireplay-ng -9 <iface>` или картой-в-карту. Атака: `airodump-ng --band a -c 100 <iface>` затем `aireplay-ng -0 …`.

### 7.5. Откат
- Отключить автозагрузку: `rm -rf /data/adb/modules/rtl8822bu_dfs` (или `touch …/remove`), reboot.
- Выгрузить сейчас: `rmmod 88x2bu`.
- Убрать DFS, оставив адаптер: в `service.sh` убрать `rtw_dfs_region_domain=3`.
