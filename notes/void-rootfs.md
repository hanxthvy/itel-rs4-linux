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

WiFi power-on is flaky, and **the earlier claim that this rootfs was to blame was
wrong**. The same Void rootfs brought `wlan0` up on 192.168.1.18, joined SSID
`kasir` and pinged 1.1.1.1 at 12 ms on one boot, and failed on the next boot with
nothing changed. The failure is inside CONNSYS (MCU stops answering STP right
after the ROM patch), not in the userland.

Full state, evidence and remaining hypotheses: `notes/wifi-open-issue.md`.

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

## How boot selects a rootfs

Void is the default: the initramfs picks `/voidroot` whenever it exists.
`touch /voidroot/.boot-alpine` and reboot to fall back to the Alpine root at
`/`; remove the file to return to Void. Alpine is only kept alive until Native
Void + WiFi both hold, then it gets deleted.
