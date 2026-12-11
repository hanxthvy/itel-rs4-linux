#!/bin/sh
# wifi-reload.sh - load the CONNSYS stack in dependency order and power the chip
# on. wmt_drv needs the smem symbol from wmt_ccci_stub, so that one goes first.
D=/ko/connsys

echo "-- unload (reverse order)"
for m in wlan_drv_gen4m_6789 bt_drv_connac1x wmt_chrdev_wifi connadp connfem btif_drv wmt_drv wmt_ccci_stub; do
	rmmod "$m" 2>/dev/null
done
sleep 1

echo "-- load"
for m in wmt_ccci_stub wmt_drv wmt_chrdev_wifi connadp connfem btif_drv bt_drv_connac1x wlan_drv_gen4m_6789; do
	printf '  %-20s ' "$m"
	insmod "$D/$m.ko" 2>/dev/null && echo ok || echo "GAGAL"
done

echo "-- wmt init errors"
dmesg | grep -iE "wmt|connsys" | tail -8

echo "-- power on"
echo 1 > /dev/wmtWifi 2>&1 || echo "  write gagal"
sleep 5
ip link show wlan0 2>/dev/null | head -2 || echo "  wlan0 belum ada"
