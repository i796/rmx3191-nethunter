#!/system/bin/sh
# Late-start service: load the RTL8822BU driver with lab DFS params.
# Harmless if the adapter is absent (driver just waits for USB 0bda:b812).
MODDIR=${0%/*}
# wait for boot to complete
c=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $c -lt 60 ]; do
  sleep 2; c=$((c+1))
done
sleep 5
if ! lsmod | grep -q '^88x2bu'; then
  insmod "$MODDIR/88x2bu.ko" rtw_country_code=TR rtw_dfs_region_domain=3
fi
