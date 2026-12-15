# Desktop: sway on the S666LN

Proven on the device: sway 1.12 renders on the panel through Panfrost, and an
alacritty 0.17 window opens inside it. Nothing exotic was needed - the hard
part was packaging, not the GPU.

## Packages

    xbps-install -Sy sway swaybg alacritty seatd mesa-dri
    xbps-install -Suy libstdc++        # see the libz3 trap below
    ln -sf /etc/sv/seatd /var/service/ # gives sway a seat via libseat

DejaVu Sans Mono ships with the base system and is enough for alacritty; the
default sway config's `$term foot` has to become `$term alacritty` unless foot
is installed too (`sed -i 's|^set $term .*|set $term alacritty|'`).

## Verify the GPU before blaming the compositor

    glmark2-es2-drm -b :duration=1

    GL_VENDOR:   Mesa
    GL_RENDERER: Mali-G57 MC2 (Panfrost)
    GL_VERSION:  OpenGL ES 3.1 Mesa 26.2.8

No Mali firmware blob is needed: Panfrost in this kernel drives the Valhall
G57 as-is. glmark2 needs a `/dev/dri/card0` to open, and this board names its
KMS device card2, so `mknod /dev/dri/card0 c 226 2` was required for the test.
Sway itself finds DSI-1 without that.

## Running it

    export XDG_RUNTIME_DIR=/run/user/0     # sway aborts without it
    WLR_RENDERER=gles2 sway

Started from a shell there is no session, so mkdir /run/user/0 with mode 700
first. Sway comes up at 360x806 on a 720x1612 panel (scale 2 is the default)
and reports the DSI-1 output over its IPC socket:

    SWAYSOCK=$(ls /run/user/0/sway-ipc.*) swaymsg -t get_outputs
    SWAYSOCK=$(...) swaymsg exec alacritty
    SWAYSOCK=$(...) swaymsg -t get_tree      # app_id "Alacritty"

The only startup error left is swaybar's tray ("Failed to connect to user
bus"), which needs a dbus user session - harmless without one.

## Traps

- **mesa-dri is not pulled in by libgbm.** Without it every EGL path fails
  with `MESA-LOADER: failed to open dri: .../dri_gbm.so: cannot open shared
  object file`, which reads like a missing GPU driver but is just packaging.
- **libstdc++ too old breaks GBM through libz3.** The loader error names
  `CXXABI_1.3.15 not found (required by .../libz3.so)`; upgrading libstdc++
  to 14.2.1 fixes it. A 13.2.0 rootfs is not enough.
- The local aarch64 mirror occasionally serves a package whose RSA signature
  fails. Retrying the same `xbps-install` fixed it both times; the archive is
  deleted after the failure, so nothing half-installed is left behind.
- `sv status seatd` prints "unable to open supervise/ok" for a few seconds
  after the symlink is created; runsvdir picks it up on its own, no `sv up`
  needed.

## Still missing for a daily driver

Hardware video decode, audio, rotation and sensors are all separate drivers.
Touch, display, GPU and keyboard-free input work.

## Autostart (runit)

`boot/sv-sway-run` is installed as /etc/sv/sway/run and symlinked into
/var/service. Two environment facts make it work, and both are silent
failures without them:

- `XDG_RUNTIME_DIR` must exist and be 0700, or sway aborts on startup.
- `HOME` is not set in the runit environment. Without it sway ignores
  `~/.config/sway/config` and reads `/etc/sway/config`, whose `$term` is
  `foot`, so `exec alacritty` in the user config never runs and no terminal
  appears. Setting HOME=/root is the fix; an absolute path to the binary is
  not enough.

Verified after a cold boot: sway supervised from pid start, DSI-1 at 360x806,
alacritty window present without anyone logging in.
