#!/bin/sh
# Host side of the phone's USB network (NCM gadget on the phone, 10.15.19.82).
# Gives Hydra Linux real internet over the cable, no radio driver involved.
set -e

IF=$(grep -l "DRIVER=cdc_ncm" /sys/class/net/*/device/uevent 2>/dev/null \
     | head -1 | cut -d/ -f5)
[ -n "$IF" ] || { echo "no cdc_ncm interface found (phone plugged in and booted?)" >&2; exit 1; }

UPSTREAM=$(ip route show default | awk '{print $5; exit}')
[ -n "$UPSTREAM" ] || { echo "no default route on the host" >&2; exit 1; }

ip addr replace 10.15.19.1/24 dev "$IF"
ip link set "$IF" up
sysctl -qw net.ipv4.ip_forward=1

iptables -t nat -C POSTROUTING -s 10.15.19.0/24 -o "$UPSTREAM" -j MASQUERADE 2>/dev/null \
  || iptables -t nat -A POSTROUTING -s 10.15.19.0/24 -o "$UPSTREAM" -j MASQUERADE
iptables -C FORWARD -i "$IF" -o "$UPSTREAM" -j ACCEPT 2>/dev/null \
  || iptables -A FORWARD -i "$IF" -o "$UPSTREAM" -j ACCEPT
iptables -C FORWARD -i "$UPSTREAM" -o "$IF" -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT 2>/dev/null \
  || iptables -A FORWARD -i "$UPSTREAM" -o "$IF" -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT

echo "$IF -> $UPSTREAM, phone at 10.15.19.82"
