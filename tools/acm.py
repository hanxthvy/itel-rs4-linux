#!/usr/bin/env python3
"""Talk to the S666LN bring-up shell over USB ACM (asserts DTR first)."""
import fcntl
import os
import select
import struct
import sys
import termios
import time

DEV = os.environ.get("ACM", "/dev/ttyACM0")
TIOCMBIS = getattr(termios, "TIOCMBIS", 0x5416)
TIOCM_DTR = 0x002
TIOCM_RTS = 0x004


def open_port():
    fd = os.open(DEV, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
    attrs = termios.tcgetattr(fd)
    iflag, oflag, cflag, lflag, ispd, ospd, cc = attrs
    iflag = 0
    oflag = 0
    lflag = 0
    cflag = (cflag & ~termios.CSIZE) | termios.CS8 | termios.CREAD | termios.CLOCAL
    cflag &= ~(termios.PARENB | termios.CSTOPB)
    cc = list(cc)
    cc[termios.VMIN] = 0
    cc[termios.VTIME] = 0
    termios.tcsetattr(fd, termios.TCSANOW,
                      [iflag, oflag, cflag, lflag, termios.B115200, termios.B115200, cc])
    fcntl.ioctl(fd, TIOCMBIS, struct.pack("I", TIOCM_DTR | TIOCM_RTS))
    return fd


def drain(fd, secs):
    end = time.time() + secs
    out = b""
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.2)
        if r:
            try:
                out += os.read(fd, 65536)
            except BlockingIOError:
                pass
    return out.decode("utf-8", "replace")


if __name__ == "__main__":
    fd = open_port()
    print("--- passive 2s:", repr(drain(fd, 2)[:400]))
    for c in (sys.argv[1:] or ["echo hello"]):
        os.write(fd, ("echo ###" + c + "\n").encode())
        os.write(fd, (c + "\n").encode())
        print("### " + c)
        print(drain(fd, 4).strip())
