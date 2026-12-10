#!/bin/sh
# /sbin/init for the persistent Void rootfs on the phone.
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
hostname void 2>/dev/null
mount -t proc proc /proc 2>/dev/null
mount -t sysfs sys /sys 2>/dev/null
mount -t devtmpfs dev /dev 2>/dev/null
mkdir -p /dev/pts /sys/kernel/config /run
mount -t devpts devpts /dev/pts 2>/dev/null
mount -t configfs configfs /sys/kernel/config 2>/dev/null

[ -e /ko/panel.ko ] && insmod /ko/panel.ko 2>/dev/null
[ -e /ko/touch.ko ] && insmod /ko/touch.ko 2>/dev/null
sleep 1

G=/sys/kernel/config/usb_gadget/g1
UDC=$(ls /sys/class/udc 2>/dev/null | head -1)
mkdir -p $G
echo 0x1d6b > $G/idVendor
echo 0x1d4b > $G/idProduct
mkdir -p $G/strings/0x409
echo s666ln > $G/strings/0x409/serialnumber
echo itel > $G/strings/0x409/manufacturer
echo void-console > $G/strings/0x409/product
mkdir -p $G/configs/c.1/strings/0x409
echo acm > $G/configs/c.1/strings/0x409/configuration
mkdir -p $G/functions/acm.gs0
ln -sf $G/functions/acm.gs0 $G/configs/c.1/acm.gs0 2>/dev/null
mkdir -p $G/functions/ncm.usb0
echo 02:00:00:00:00:82 > $G/functions/ncm.usb0/dev_addr
echo 02:00:00:00:00:01 > $G/functions/ncm.usb0/host_addr
ln -sf $G/functions/ncm.usb0 $G/configs/c.1/ncm.usb0 2>/dev/null
[ -n "$UDC" ] && echo "$UDC" > $G/UDC 2>/dev/null

ip link set usb0 up 2>/dev/null
ip addr add 10.15.19.82/24 dev usb0 2>/dev/null
ip route add default via 10.15.19.1 dev usb0 2>/dev/null

banner() {
	echo
	echo "=================================================="
	echo " Void Linux - itel RS4 (S666LN) - $(uname -r)"
	echo " $(tr -d '\0' < /proc/device-tree/model 2>/dev/null)"
	echo " cpus=$(nproc) $(sed -n 's/^MemTotal: */mem=/p' /proc/meminfo)"
	echo " root: persistent, $(df -h / | awk 'NR==2{print $2" on "$1}')"
	echo "=================================================="
	echo
}

banner > /dev/tty1 2>/dev/null

(
	while :; do
		if [ -e /dev/ttyGS0 ]; then
			{ banner; exec /bin/sh -i; } <>/dev/ttyGS0 >/dev/ttyGS0 2>&1
		fi
		sleep 1
	done
) &

while :; do
	[ -e /dev/tty1 ] && setsid sh -c 'exec sh -i </dev/tty1 >/dev/tty1 2>&1'
	sleep 5
done
