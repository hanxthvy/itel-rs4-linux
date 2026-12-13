# Kernel source: where it lives and how to undo anything

The driver work used to sit in an extracted tarball with no git, so a bad
experiment could not be reverted - `git status` there answered "not a git
repository". That is fixed.

## Layout on the build machine

    /root/s666ln-work/src/linux-7.3.3.tar.xz   upstream tarball (never modified)
    /root/s666ln-work/src/linux-7.3/           work tree, now a git repo
    /root/s666ln-work/ref-pristine/linux-7.3.3 pristine extract, also a git repo

## History in the work tree

    0489ea275  s666ln: board support on top of vanilla 7.3.3 (squashed)
    4126d9e7a  vendor: linux 7.3.3 pristine (vanilla tarball, no board changes)

`4126d9e7a` is the real vanilla tree, fetched in as a branch named `pristine`
from the clean extract. So every board change is a normal diff and every
experiment is undoable:

    git diff --stat pristine..HEAD            # everything this board adds
    git checkout -- <path>                    # throw away a local edit
    git diff pristine..HEAD -- <path>         # what changed in one driver

Restoring a single file to upstream state:

    git checkout pristine -- drivers/mediatek/connectivity/.../wmt_ic_soc.c

## What the board actually adds

Board-owned deltas against vanilla are small and readable, except for the
connectivity stack which is vendored wholesale:

    arch/arm64/boot/dts/mediatek            5 files   5789 +
    drivers/gpu/drm/panel                   5 files   1148 +
    drivers/input/touchscreen               3 files    238 +
    drivers/interconnect/mediatek           3 files    337 +
    drivers/mediatek/connectivity        2616 files  2.5M +

The connectivity tree comes from `mnnoee/mt6789-connectivity` and
`xiaomi-mt6789-devs/.../gen4m`; it is imported, not written here. Local edits
inside it are the CONNSYS bring-up fixes listed in `wifi-open-issue.md`.

## Reading history from GitHub instead

The same information is in the project repo if the build machine is gone:
this file, `drivers/connsys-mt6789-fixes.c`, `drivers/connectivity-mt6789-emi.patch`,
and `notes/wifi-open-issue.md`. The tarball plus those notes reproduce the tree.
