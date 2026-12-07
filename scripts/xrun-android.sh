#!/system/bin/sh
# One-tap GUI / Web-UI launcher for Kali NetHunter chroot using Termux:X11 (no KeX/VNC needed).
# Installed at: /data/local/nhsystem/xrun-android.sh (runs as root on Android host)
set -u

CHROOT="/data/local/nhsystem/kali-arm64"
X11_SOCK="$CHROOT/tmp/.X11-unix/X0"
X11_LOG="/data/local/tmp/termux-x11.log"
APP="${1:-}"
[ -n "$APP" ] && shift || true

log() { echo "[xrun] $*"; }

ensure_chroot() {
    if [ ! -e "$CHROOT/proc/1" ] || [ ! -d "$CHROOT/sys/class" ]; then
        local was_enf=0
        [ "$(getenforce 2>/dev/null)" = "Enforcing" ] && was_enf=1
        log "Mounting Kali chroot..."
        /system/bin/bootkali_init >/dev/null 2>&1 || true
        [ "$was_enf" -eq 1 ] && setenforce 1 2>/dev/null || true
    fi
    mkdir -p "$CHROOT/tmp/.X11-unix" "$CHROOT/tmp/runtime-root"
    chmod 1777 "$CHROOT/tmp" "$CHROOT/tmp/.X11-unix"
    chmod 700 "$CHROOT/tmp/runtime-root"
}

x11_running() {
    pgrep -f 'com\.termux\.x11\.CmdEntryPoint' >/dev/null 2>&1 && [ -S "$X11_SOCK" ]
}

start_x11() {
    if ! x11_running; then
        APK="$(pm path com.termux.x11 2>/dev/null | head -n 1 | cut -d: -f2)"
        if [ -z "$APK" ] || [ ! -f "$APK" ]; then
            log "ERROR: com.termux.x11 APK not installed!"
            exit 1
        fi
        pkill -f 'app_process.*CmdEntryPoint' >/dev/null 2>&1 || true
        am force-stop com.termux.x11 >/dev/null 2>&1 || true
        sleep 0.3
        rm -f "$CHROOT/tmp/.X0-lock" "$X11_SOCK"
        log "Starting Termux:X11 server (:0)..."
        TMPDIR="$CHROOT/tmp" \
        XDG_RUNTIME_DIR="$CHROOT/tmp" \
        XKB_CONFIG_ROOT="$CHROOT/usr/share/X11/xkb" \
        CLASSPATH="$APK" \
        setsid /system/bin/app_process / com.termux.x11.CmdEntryPoint :0 -ac -nolisten tcp \
            </dev/null >"$X11_LOG" 2>&1 &
        i=0
        while [ "$i" -lt 25 ]; do
            [ -S "$X11_SOCK" ] && break
            sleep 0.2
            i=$((i + 1))
        done
        if [ ! -S "$X11_SOCK" ]; then
            log "ERROR: Termux:X11 socket did not appear. Log:"
            cat "$X11_LOG"
            exit 1
        fi
        chmod 777 "$X11_SOCK" 2>/dev/null || true
    fi
    am start --user 0 -n com.termux.x11/.MainActivity >/dev/null 2>&1 || true
}

chroot_run_bg() {
    local logfile="$1"
    shift
    local cmd="$*"
    setsid chroot "$CHROOT" /usr/bin/env -i \
        HOME=/root USER=root LOGNAME=root \
        LANG=C.UTF-8 LC_ALL=C.UTF-8 \
        TERM=xterm-256color \
        DISPLAY=:0 \
        QT_X11_NO_MITSHM=1 \
        _X11_NO_MITSHM=1 \
        GDK_BACKEND=x11 \
        XDG_RUNTIME_DIR=/tmp/runtime-root \
        PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
        /bin/sh -c "$cmd" </dev/null >"$CHROOT/tmp/$logfile" 2>&1 &
}

ensure_wm() {
    if ! pgrep -x xfwm4 >/dev/null 2>&1 && ! pgrep -x xfce4-session >/dev/null 2>&1; then
        chroot_run_bg "xrun-wm.log" "exec dbus-run-session -- xfwm4 --compositor=off"
        sleep 0.8
    fi
}

stop_x11() {
    log "Stopping GUI apps and Termux:X11..."
    for p in xfce4-session xfwm4 xfdesktop xfce4-panel qterminal wireshark etherape; do
        pkill -x "$p" >/dev/null 2>&1 || true
    done
    for p in '[z]enmap' '[s]parrow-wifi' '[f]ern-wifi-cracker' 'app_process.*CmdEntryPoint'; do
        pkill -f "$p" >/dev/null 2>&1 || true
    done
    am force-stop com.termux.x11 >/dev/null 2>&1 || true
    rm -f "$CHROOT/tmp/.X0-lock" "$X11_SOCK" "$CHROOT/tmp/xrun-dbus.env"
    log "Stopped."
}

start_kismet() {
    ensure_chroot
    mkdir -p "$CHROOT/root/kismet_logs"
    [ -L "$CHROOT/root/captures" ] || [ -e "$CHROOT/root/captures" ] || ln -s kismet_logs "$CHROOT/root/captures"
    if ! pgrep -x kismet >/dev/null 2>&1; then
        IFACE=""
        for d in /sys/class/net/*; do
            [ -r "$d/device/uevent" ] || continue
            if grep -qx 'DRIVER=ath9k_htc' "$d/device/uevent" 2>/dev/null; then
                IFACE="${d##*/}"
                break
            fi
        done
        if [ -n "$IFACE" ] && [ "$IFACE" != "wlan0" ]; then
            log "Starting Kismet on $IFACE (http://127.0.0.1:2501)..."
            KCMD="exec kismet --no-ncurses -c $IFACE"
        else
            log "Starting Kismet (no external ath9k_htc found yet; add source in web UI)..."
            KCMD="exec kismet --no-ncurses"
        fi
        setsid chroot "$CHROOT" /usr/bin/env -i \
            HOME=/root USER=root \
            LANG=C.UTF-8 LC_ALL=C.UTF-8 \
            PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
            /bin/sh -c "$KCMD" </dev/null >"$CHROOT/tmp/xrun-kismet.log" 2>&1 &
        # Wait up to 15s for port 2501 (0x09C5) to listen
        i=0
        while [ "$i" -lt 50 ]; do
            grep -qi ':09C5 .* 0A ' /proc/net/tcp /proc/net/tcp6 2>/dev/null && break
            pgrep -x kismet >/dev/null 2>&1 || break
            sleep 0.3
            i=$((i + 1))
        done
        if ! grep -qi ':09C5 .* 0A ' /proc/net/tcp /proc/net/tcp6 2>/dev/null; then
            log "ERROR: Kismet failed to listen on 2501 (see /tmp/xrun-kismet.log)"
            tail -n 10 "$CHROOT/tmp/xrun-kismet.log" 2>/dev/null || true
            exit 1
        fi
    else
        log "Kismet already running."
    fi
    am start --user 0 -a android.intent.action.VIEW -d "http://127.0.0.1:2501" >/dev/null 2>&1 || true
}

case "$APP" in
    ""|-h|--help|help)
        echo "Usage: xrun-android.sh <wireshark|zenmap|sparrow-wifi|etherape|fern|terminal|xfce|kismet|stop-kismet|stop|status>"
        exit 0
        ;;
    status)
        x11_running && echo "Termux:X11 (:0): RUNNING" || echo "Termux:X11 (:0): STOPPED"
        pgrep -x kismet >/dev/null 2>&1 && echo "Kismet (2501): RUNNING" || echo "Kismet (2501): STOPPED"
        exit 0
        ;;
    stop)
        stop_x11
        exit 0
        ;;
    kismet)
        start_kismet
        exit 0
        ;;
    stop-kismet)
        pkill -x kismet >/dev/null 2>&1 || true
        log "Kismet stopped."
        exit 0
        ;;
    xfce|desktop)
        ensure_chroot
        start_x11
        if ! pgrep -f 'xfce4-session' >/dev/null 2>&1; then
            pkill -x xfwm4 >/dev/null 2>&1 || true
            log "Starting full XFCE on Termux:X11..."
            chroot_run_bg "xrun-xfce.log" "unset SESSION_MANAGER DBUS_SESSION_BUS_ADDRESS; exec dbus-launch --exit-with-session startxfce4"
        fi
        ;;
    wireshark)
        ensure_chroot; start_x11; ensure_wm
        log "Launching Wireshark..."
        chroot_run_bg "xrun-wireshark.log" "exec dbus-run-session -- wireshark"
        ;;
    zenmap)
        ensure_chroot; start_x11; ensure_wm
        log "Launching Zenmap..."
        chroot_run_bg "xrun-zenmap.log" "exec dbus-run-session -- zenmap"
        ;;
    sparrow|sparrow-wifi)
        ensure_chroot; start_x11; ensure_wm
        log "Launching Sparrow-WiFi..."
        chroot_run_bg "xrun-sparrow.log" "exec dbus-run-session -- sparrow-wifi"
        ;;
    etherape)
        ensure_chroot; start_x11; ensure_wm
        log "Launching EtherApe..."
        chroot_run_bg "xrun-etherape.log" "exec dbus-run-session -- etherape"
        ;;
    fern|fern-wifi-cracker)
        ensure_chroot; start_x11; ensure_wm
        log "Launching Fern WiFi..."
        chroot_run_bg "xrun-fern.log" "exec dbus-run-session -- fern-wifi-cracker"
        ;;
    terminal|qterminal|xfce4-terminal)
        ensure_chroot; start_x11; ensure_wm
        log "Launching QTerminal..."
        chroot_run_bg "xrun-term.log" "exec dbus-run-session -- qterminal"
        ;;
    *)
        ensure_chroot; start_x11; ensure_wm
        log "Launching $APP $*..."
        chroot_run_bg "xrun-custom.log" "exec dbus-run-session -- $APP $*"
        ;;
esac
