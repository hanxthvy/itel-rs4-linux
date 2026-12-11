#!/usr/bin/env python3
"""Push a file to the phone over the ACM shell, gzip+base64, blind chunks.

Per-chunk acks were the bottleneck: the round trip cost more than the data.
This writes chunks with a small pause and verifies once at the end.
"""
import base64
import fcntl
import gzip
import hashlib
import os
import select
import struct
import subprocess
import sys
import termios
import time

DEV = os.environ.get("ACM_DEV") or sorted(__import__("glob").glob("/dev/ttyACM*"))[-1]
SRC, DST = sys.argv[1], sys.argv[2]
CHUNK = 1800

fd = os.open(DEV, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
a = termios.tcgetattr(fd)
a[0] = a[1] = a[3] = 0
a[2] = (a[2] & ~termios.CSIZE) | termios.CS8 | termios.CREAD | termios.CLOCAL
a[4] = a[5] = termios.B115200
termios.tcsetattr(fd, termios.TCSANOW, a)
fcntl.ioctl(fd, 0x5416, struct.pack("I", 0x002 | 0x004))


def send(text):
    os.write(fd, text.encode())


def drain(t=0.4):
    end = time.time() + t
    out = b""
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.05)
        if r:
            try:
                out += os.read(fd, 65536)
            except OSError:
                break
    return out


def read_until(marker, timeout=40):
    end = time.time() + timeout
    out = b""
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.1)
        if r:
            try:
                out += os.read(fd, 65536)
            except OSError:
                break
            if marker in out:
                break
    return out


raw = open(SRC, "rb").read()
digest = hashlib.sha256(raw).hexdigest()
gz = gzip.compress(raw, 9)
b64 = base64.b64encode(gz).decode()
chunks = [b64[i:i + CHUNK] for i in range(0, len(b64), CHUNK)]
print("asli %d B, gzip %d B, %d chunk" % (len(raw), len(gz), len(chunks)), flush=True)

drain(1)
send("\n")
drain(1)
send("stty -icanon -echo min 1 time 0\n")
drain(1)
send("rm -f /tmp/p.b64\n")
drain(0.5)

for n, c in enumerate(chunks):
    send("printf '%%s' '%s' >> /tmp/p.b64\n" % c)
    drain(0.12)
    if n % 5 == 0:
        print("  %d/%d" % (n + 1, len(chunks)), flush=True)

send("base64 -d /tmp/p.b64 | gunzip > %s; sha256sum %s; echo PUSH-END\n" % (DST, DST))
out = read_until(b"PUSH-END", 60).decode("utf-8", "replace")
send("stty sane\n")
print("hasil:", "OK" if digest in out else "MISMATCH")
print(out[-300:])
sys.exit(0 if digest in out else 1)
