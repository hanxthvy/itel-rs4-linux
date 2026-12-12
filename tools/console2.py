#!/usr/bin/env python3
"""Console supervisor: keep one handle on the phone's ACM tty, re-attach on churn.

Opening and closing the tty per command wedges the MUSB gadget; leaving it open
breaks when the phone re-enumerates (ttyACM0 -> ttyACM1). Keep one handle and
fall over to the newest ttyACM* when it dies.
"""
import fcntl
import glob
import os
import select
import struct
import termios
import time

LOG = "/root/s666ln-work/console.log"
IN = "/root/s666ln-work/console.in"


def newest():
    devs = sorted(glob.glob("/dev/ttyACM*"))
    return devs[-1] if devs else None


def attach(dev):
    fd = os.open(dev, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
    a = termios.tcgetattr(fd)
    a[0] = a[1] = a[3] = 0
    a[2] = (a[2] & ~termios.CSIZE) | termios.CS8 | termios.CREAD | termios.CLOCAL
    a[4] = a[5] = termios.B115200
    termios.tcsetattr(fd, termios.TCSANOW, a)
    fcntl.ioctl(fd, 0x5416, struct.pack("I", 0x002 | 0x004))
    return fd


open(IN, "a").close()
in_off = os.path.getsize(IN)
log = open(LOG, "ab", buffering=0)
log.write(b"\n--- console supervisor start ---\n")

fd = None
while True:
    if fd is None:
        dev = newest()
        if not dev:
            time.sleep(1)
            continue
        try:
            fd = attach(dev)
            log.write(("\n--- attached %s ---\n" % dev).encode())
        except OSError:
            fd = None
            time.sleep(1)
            continue

    try:
        r, _, _ = select.select([fd], [], [], 0.4)
    except OSError:
        r = []

    if r:
        try:
            data = os.read(fd, 65536)
        except OSError:
            data = b""
        if not data:
            os.close(fd)
            fd = None
            log.write(b"\n--- link lost, waiting ---\n")
            time.sleep(1)
            continue
        log.write(data)

    try:
        size = os.path.getsize(IN)
    except OSError:
        size = 0
    if size > in_off:
        with open(IN, "rb") as f:
            f.seek(in_off)
            line = f.read(size - in_off)
        in_off = size
        if line and fd is not None:
            try:
                for i in range(0, len(line), 64):
                    os.write(fd, line[i:i + 64])
                    time.sleep(0.01)
            except OSError:
                os.close(fd)
                fd = None
