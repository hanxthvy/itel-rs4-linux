#!/bin/sh
# deploy-wifi.sh - fetch the CONNSYS modules and firmware from the host over the
# USB network, then load the stack. Run on the phone:
#   wget -T 10 -q http://10.15.19.1:8000/deploy-wifi.sh -O /tmp/dw.sh && sh /tmp/dw.sh
H=http://10.15.19.1:8000
K=$H/linux-7.3/drivers/mediatek
mkdir -p /ko/connsys /lib/firmware

echo "-- modules"
for m in \
	connectivity/wmt_ccci_stub.ko \
	connectivity/common/wmt_drv.ko \
	connectivity/wlan/adaptor/wmt_chrdev_wifi.ko \
	connectivity/connfem/connfem.ko \
	connectivity/connadp.ko \
	btif/common/btif_drv.ko \
	connectivity/bt/mt66xx/wmt/bt_drv_connac1x.ko \
	connectivity/wlan/core/gen4m/wlan_drv_gen4m_6789.ko ; do
	n=$(basename $m)
	wget -T 15 -q "$K/$m" -O "/ko/connsys/$n" && echo "  $n" || echo "  $n GAGAL"
done

echo "-- firmware"
for f in WIFI_RAM_CODE_soc2_2_1d_1.bin WIFI_RAM_CODE_soc2_2_1e_1.bin \
	 soc2_2_ram_bt_1d_1_hdr.bin soc2_2_ram_bt_1e_1_hdr.bin \
	 soc2_2_ram_mcu_1d_1_hdr.bin soc2_2_ram_mcu_1e_1_hdr.bin \
	 soc2_2_ram_wifi_1d_1_hdr.bin soc2_2_ram_wifi_1e_1_hdr.bin \
	 WMT_SOC.cfg BT_FW.cfg; do
	wget -T 15 -q "$H/kernel/firmware/$f" -O "/lib/firmware/$f" && echo "  $f" || echo "  $f GAGAL"
done
wget -T 15 -q "$H/kernel/firmware/WIFI" -O /lib/firmware/WIFI 2>/dev/null

# some paths in the CONNSYS driver open /vendor/firmware
mkdir -p /vendor && ln -sfn /lib/firmware /vendor/firmware

echo "-- insmod"
# wmt_drv imports symbols from btif_drv and connadp, so it goes last of the
# core; gen4m stays out until CONNSYS is powered on (see boot/wifi-up).
for m in wmt_ccci_stub btif_drv connadp connfem wmt_drv wmt_chrdev_wifi bt_drv_connac1x; do
	lsmod | grep -q "^$m " && { echo "  $m sudah"; continue; }
	printf '  %-20s ' "$m"
	insmod "/ko/connsys/$m.ko" 2>/dev/null && echo ok || echo "gagal"
done

sleep 2
echo "-- connsys init"
if [ -x /bin/wmt-init ]; then
	/bin/wmt-init --no-wifi 2>&1 | tail -4
	printf '  %-20s ' wlan_drv_gen4m_6789
	insmod /ko/connsys/wlan_drv_gen4m_6789.ko 2>/dev/null && echo ok || echo "gagal"
	/bin/wmt-init --wifi-only 2>&1 | tail -4
fi

echo "-- hasil"
ip link show wlan0 2>/dev/null | head -2 || echo "  wlan0 belum ada"
