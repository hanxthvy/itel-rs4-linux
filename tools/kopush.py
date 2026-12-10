#!/usr/bin/env python3
"""Push a small file to the phone over the USB ACM shell (no flash).

Non-canonical tty on the device, base64 chunks, cumulative size checked after
every chunk so a dropped byte restarts the transfer instead of corrupting it.
"""
import base64
import fcntl
import hashlib
import os
import re
import select
import struct
import sys
import termios
import time

DEV = "/dev/ttyACM0"
TIOCMBIS = 0x5416
TIOCM_DTR = 0x002
TIOCM_RTS = 0x004
SRC, DST = sys.argv[1], sys.argv[2]
CHUNK = 1536

fd = os.open(DEV, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
a = termios.tcgetattr(fd)
a[0] = a[1] = a[3] = 0
a[2] = (a[2] & ~termios.CSIZE) | termios.CS8 | termios.CREAD | termios.CLOCAL
a[4] = a[5] = termios.B115200
termios.tcsetattr(fd, termios.TCSANOW, a)
fcntl.ioctl(fd, TIOCMBIS, struct.pack("I", TIOCM_DTR | TIOCM_RTS))


def read_until(marker=b"# ", timeout=20):
    end = time.time() + timeout
    out = b""
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.05)
        if r:
            try:
                out += os.read(fd, 65536)
            except OSError:
                continue
            if marker in out:
                break
    return out


def cmd(text, timeout=20):
    os.write(fd, (text + "\n").encode())
    return read_until(timeout)


read_until(timeout=3)
cmd("stty -icanon -echo min 1 time 0")
cmd("rm -f %s" % DST)

data = open(SRC, "rb").read()
digest = hashlib.sha256(data).hexdigest()
total = len(data)
chunks = (total + CHUNK - 1) // CHUNK
print("%s: %d bytes, %d chunks" % (SRC, total, chunks), flush=True)

i = 0
while i < chunks:
    piece = data[i * CHUNK:(i + 1) * CHUNK]
    b64 = base64.b64encode(piece).decode()
    want = min(total, (i + 1) * CHUNK)
    out = cmd("printf '%%s' '%s' | base64 -d >> %s; wc -c < %s" % (b64, DST, DST), 30)
    m = re.findall(rb"(\d+)", out)
    got = int(m[-1]) if m else -1
    if got != want:
        print("  chunk %d got %s want %s -> restart" % (i, got, want), flush=True)
        cmd("rm -f %s" % DST)
        i = 0
        continue
    i += 1
    if i % 10 == 0 or i == chunks:
        print("  %d/%d" % (i, chunks), flush=True)

out = cmd("sha256sum %s" % DST, 30).decode("utf-8", "replace")
print("verify:", "OK" if digest in out else "MISMATCH")
cmd("stty sane")
