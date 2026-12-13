# Void rootfs on /dev/sdc65:/voidroot

Goal was a real Void userland (glibc, runit, xbps) instead of the Alpine one.

## What works

- `void-aarch64-ROOTFS-20250202.tar.xz` extracted to `/voidroot`, then
  `xbps-install` brought it to 120 packages: `base-system openssh
  wpa_supplicant iw dhcpcd ca-certificates iproute2 kmod`.
- xbps has no CA bundle before `ca-certificates` is installed and the repo is
  HTTPS, so bootstrap needs either a plain-http mirror or the packages carried
  in. Both used here: a 20-line forwarder (`voidproxy.py`, http on
  10.15.19.1:8010) for the repodata, and the `*.aarch64.xbps` files downloaded
  on the laptop and dropped into `/voidroot/var/cache/xbps` (0 downloaded on the
  phone, everything verified from cache).
- runit comes up, `udevd` runs, `sshd` listens, root logs in over SSH. Login
  works because the initramfs copies `/mnt/root/.ssh/authorized_keys` into the
  target; without it a fresh rootfs is unreachable.
- `gadget-shell` service (written by the initramfs on every boot) puts a shell
  on `/dev/ttyGS0`, so a bad sshd config can never leave the board dark again.

## What does not work yet

CONNSYS power-on fails on this rootfs while succeeding on the Alpine one:

    [wmt-init] WMT_IOCTL_LPBK_POWER_CTRL(2): -1
    [MTK-WIFI] WIFI_write[E]: WMT turn on WIFI fail!

What is already ruled out there:

- modules and firmware are present (`/ko/connsys`, `/lib/firmware`,
  `/vendor/firmware` symlink recreated by hand and still there), ROM patches
  land (`EMI verify ... wrote == read`), chip id reads `0x6789`, HW reset
  reports `-->[HW RST] ok`, MCU reaches `go into idle loop pass, count=[14]`.
- the load order is the same as on the working rootfs: core modules, then
  `wmt-init --no-wifi`, then `gen4m`, then `wmt-init --wifi-only`.
- udev does not autoload `gen4m` (blacklist written by the initramfs), so the
  early-failed-probe trap is not the cause here.
- the failure is `OPID(3) type(3) fail` on the WiFi enable, i.e. the WMT callback
  into the wlan driver, and `echo 1 > /dev/wmtWifi` then returns EIO.

Next thing to try is diffing the two boots line by line around power-on, since
the same kernel, same modules and same firmware behave differently across the
two rootfs trees. Timing is the obvious candidate: on the Alpine root the stack
is brought up ~5 s after boot by the shell init, on Void it is ~40 s from
`/etc/rc.local`.

## How to switch

Void is opt-in. `touch /voidroot/.boot-me` and reboot; remove it to go back.
The default stays on the Alpine root because that is the one with a working
radio.
