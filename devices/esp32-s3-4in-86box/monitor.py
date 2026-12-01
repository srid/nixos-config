#!/usr/bin/env python3
"""Reset the ESP32-S3 into flash-boot mode and stream its UART console.

Usage: monitor.py [port] [baud]

DTR is left deasserted (GPIO0 high) and RTS is pulsed (EN), so the chip boots
from flash instead of entering the ROM downloader -- a plain `cat` on the tty
holds it in reset on this board.
"""
import sys
import time

import serial

port = sys.argv[1] if len(sys.argv) > 1 else "/dev/ttyUSB0"
baud = int(sys.argv[2]) if len(sys.argv) > 2 else 115200

s = serial.Serial(port, baud, timeout=0.1)
s.dtr = False
s.rts = True
time.sleep(0.1)
s.rts = False
time.sleep(0.05)

print(f"# connected {port} @ {baud}", file=sys.stderr, flush=True)
try:
    while True:
        data = s.read(4096)
        if data:
            sys.stdout.write(data.decode("utf-8", "replace"))
            sys.stdout.flush()
except KeyboardInterrupt:
    pass
finally:
    s.close()
