#!/bin/sh
# wifi-reload.sh - load the CONNSYS stack in dependency order and power the chip
# on. wmt_drv needs the smem symbol from wmt_ccci_stub, so that one goes first.
D=/ko/connsys

echo "-- unload (reverse order)"
for m in wlan_drv_gen4m_6789 bt_drv_connac1x wmt_chrdev_wifi wmt_drv connfem connadp btif_drv wmt_ccci_stub; do
	rmmod "$m" 2>/dev/null
done
sleep 1

echo "-- load"
# gen4m stays out of the core list: it probes CONNSYS on insmod, so it has to
# come after power-on and before the WiFi enable (see boot/wifi-up).
for m in wmt_ccci_stub btif_drv connadp connfem wmt_drv wmt_chrdev_wifi bt_drv_connac1x; do
	printf '  %-20s ' "$m"
	insmod "$D/$m.ko" 2>/dev/null && echo ok || echo "GAGAL"
done

echo "-- wmt init errors"
dmesg | grep -iE "wmt|connsys" | tail -8

echo "-- power on, then gen4m, then enable"
/bin/wmt-init --no-wifi 2>&1 | tail -4
printf '  %-20s ' wlan_drv_gen4m_6789
insmod "$D/wlan_drv_gen4m_6789.ko" 2>/dev/null && echo ok || echo "GAGAL"
/bin/wmt-init --wifi-only 2>&1 | tail -4
sleep 5
ip link show wlan0 2>/dev/null | head -2 || echo "  wlan0 belum ada"
