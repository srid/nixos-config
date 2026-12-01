# Guition/JCZN ESP32-S3-4848S040 — 4" 480×480 86-box panel

Wall panel: ESP32-S3-N16R8 driving a 4-inch 480×480 RGB LCD with capacitive touch,
exposed to the host through a CH340 UART bridge.

- Purchase: <https://www.aliexpress.com/item/1005012719209746.html> (item `1005012719209746`)
- Listing title: *4 Inch Display ESP32-S3 Development Board 86 Box Control WiFi Bluetooth for
  Arduino LVGL ESP-IDF 480*480 Touch Screen*
- Plugged in: 2026-11-30

## Hardware

| Item | Value |
|---|---|
| Module | ESP32-S3-WROOM-1 **N16R8** — 16 MB QIO flash, 8 MB **OPI** PSRAM |
| SoC | ESP32-S3 (QFN56), rev v0.2, dual LX7 @ 240 MHz |
| Display | 4.0" IPS, 480×480, RGB565 over a 16-bit parallel RGB bus |
| Panel driver | ST7701 (config over 3-wire SPI, no GRAM — S3 streams every frame) |
| Touch | GT911 @ I²C 0x5D (INT/RST not wired; polled, software reset) |
| USB | CH340 bridge (`1a86:7523`) → UART0, not native USB |
| Power | 5 V via USB-C |

Board identified as the **Guition/JCZN ESP32-4848S040**. Evidence:

- `1a86:7523` CH340 on UART0 — this board's documented USB path; the Waveshare
  ESP32-S3-Touch-LCD-4B (the other 4" 480×480 86-box board) exposes the S3's native USB and carries
  AXP2101/ES8311/QMI8658/PCF85063/TCA9554, none of which appear anywhere in the running firmware.
- The running firmware is an Arduino build using Waveshare's `ESP32_Display_Panel`
  (`ESP_PanelHost`, `bsp_lvgl_port.cpp`) against an ST7701 RGB panel, matching the 4848S040 pinout
  documented by community bring-up (pin map below).
- Pin map and ST7701 init cross-checked against
  <https://github.com/dicksondickson/system-d-monitor/blob/main/docs/board-guide.md> and
  <https://github.com/aquaElectronics/esp32-4848s040-st7701>.

## Observed on this unit

`esptool` (5.6.0, over `/dev/ttyUSB0`):

```
Chip type:          ESP32-S3 (QFN56) (revision v0.2)
Features:           Wi-Fi, BT 5 (LE), Dual Core + LP Core, 240MHz, Embedded PSRAM 8MB (AP_3v3)
Crystal frequency:  40MHz
MAC:                dc:0a:69:xx:xx:xx (redacted)
Flash:              manufacturer 0x68 device 0x4018, 16MB, quad, 3.3V
```

Partition table (0x8000): `nvs` 0x9000/0x5000, `otadata` 0xe000/0x2000, `app0` 0x10000/0x7e0000,
`coredump` 0x7f0000/0x10000 — single OTA-less app slot.

Serial console at 115200. Boot log of the pre-existing firmware:

```
D (6) ESP_PanelHost: Add host I2C[0]
D (218) ESP_PanelBus_I2C: Create panel io
ok_user_init
[WiFi] using saved credentials, ssid=<saved>
[WiFi] CONNECTED! IP=<lan-address>
```

That firmware (Arduino core 2.x / ESP-IDF `v5.1.1`, LVGL via `bsp_lvgl_port`, MQTT with
`ha_device/...` Home Assistant topics, Open-Meteo weather, an HTTP `/setup` page) answered ICMP on
its LAN address but had no TCP port open; its source is not on this machine.

Original flash (first 8 MB, including that firmware) backed up before overwriting:
`/tmp/esp-orig-8mb.bin`. Note the CH340 drops packets at 921600 — reads and uploads must use
≤460800.

## GPIO map (verified for 4848S040)

| Function | GPIOs |
|---|---|
| RGB R0–R4 | 11, 12, 13, 14, 0 |
| RGB G0–G5 | 8, 20, 3, 46, 9, 10 |
| RGB B0–B4 | 4, 5, 6, 7, 15 |
| DE / VSYNC / HSYNC / PCLK | 18 / 17 / 16 / 21 |
| LCD init SPI: CS / SCK / MOSI | 39 / 48 / 47 |
| Touch I²C: SDA / SCL | 19 / 45 |
| Backlight (PWM) | 38 |
| SD (SPI): CS / MISO | 42 / 41 (shares SCK 48, MOSI 47) |
| UART0 TX / RX | 43 / 44 → CH340 |

## Firmware project

PlatformIO + Arduino core 3.x (pioarduino platform) — C++ by necessity: Arduino's `setup()`/`loop()`
and the `Arduino_GFX`/LVGL APIs are C++ classes. ESP-IDF would allow plain C, but that is a different
framework, not a language choice within this one.

Current `src/main.cpp`: ST7701 RGB panel through Arduino_GFX, GT911 polled on I²C, and LVGL 8.4
rendering a generated test-card image, a tap counter, and an animated dot. LVGL flushes ~60
partial-band updates/s here (16 ms refresh period, two 480×40 draw buffers in PSRAM).

**Open issue (2026-11-30):** the panel shakes periodically. PCLK 14 MHz made it worse and was
reverted to 12 MHz, but the shaking persists. Not yet root-caused; suspects are power (it is on a
display-hub port), partial-band flushes racing the RGB scanout, and timing/porch tuning.
The chosen shape is a **standalone LVGL UI**; Home Assistant integration stays out of scope until the
UI itself is worth wiring up.

Drive it through `justfile` (from anywhere):

```sh
just -f devices/esp32-s3-4in-86box/justfile build    # compile
just -f devices/esp32-s3-4in-86box/justfile flash    # build + upload at 460800
just -f devices/esp32-s3-4in-86box/justfile monitor  # reset into flash-boot, stream UART
just -f devices/esp32-s3-4in-86box/justfile clean
```

`ESPPORT` overrides the port (default `/dev/ttyUSB0`). `platformio.ini` encodes the non-defaults this
board needs: `qio_opi` PSRAM, 16 MB flash, `huge_app.csv`, `ARDUINO_USB_CDC_ON_BOOT=0`, upload at
460800.

## Assets

Images are stored as raw little-endian RGB565 and linked into the firmware:

- `assets/testcard.png` — generated test pattern (322×322, gradient + grid + circle; no photo).
- `assets/testcard.rgb565` — generated, 207,368 bytes; embedded via `board_build.embed_files`,
  symbol `_binary_assets_testcard_rgb565_start`.
- `tools/png_to_rgb565.py` — converter; `just -f devices/esp32-s3-4in-86box/justfile asset`
  regenerates the blob byte-for-byte.

`src/main.cpp` copies the blob into PSRAM once and wraps it in an `lv_img_dsc_t` for LVGL.

## Touch

GT911 on I²C SDA 19 / SCL 45 at `0x5D` (it also ACKs `0x14`; product ID register
`0x8140` reads `911` on both). No library: `gtPoint()` reads status at `0x814E`
(bit 7 = buffer ready, low nibble = point count), decodes point 1 from `0x8150`
as little-endian `x(2) y(2) size(2) track(1) reserved(1)` — verified from raw
dumps, the datasheet-ish nibble packing does not match this panel — then writes
0 back to `0x814E`. Coordinates are raw and in the same orientation as the
panel. The result drives an LVGL pointer indev; the demo screen counts taps in a
label.

## Access on this host

`/dev/ttyUSB0` is `root:dialout 0660`; `srid` is not yet in `dialout`, so `esptool`/`pio upload`
fail with `EACCES` until either:

- `dialout` is added to `extraGroups` in `modules/nixos/shared/primary-as-admin.nix` (done in this
  repo, needs `just activate`; then `newgrp dialout` for the current shell), or
- the node is handed over for the session: `sudo chown srid /dev/ttyUSB0` (resets on replug).

## Serial console

Opening the port naively (plain `cat`) leaves the chip in reset/download on this board. Reset for a
normal boot by keeping DTR deasserted (IO0 high) and pulsing RTS (EN):

`nix shell nixpkgs#python3Packages.pyserial -c python3` does not expose the module to the
profile's Python, so point `PYTHONPATH` at the built package:

```sh
P=$(nix build --no-link --print-out-paths nixpkgs#python3Packages.pyserial)
PYTHONPATH=$(ls -d $P/lib/python3*/site-packages) python3 - <<'PY'
import serial, time
s = serial.Serial('/dev/ttyUSB0', 115200, timeout=0.1)
s.dtr = False                    # IO0 high: boot from flash, not download mode
s.rts = True; time.sleep(0.1)    # EN low
s.rts = False; time.sleep(0.05)  # release
t0 = time.time()
while time.time() - t0 < 6:
    print(s.read(4096).decode('utf-8', 'replace'), end='')
PY
```

Expected output of the bring-up sketch:

```
4848S040 bring-up: flash=16777216 PSRAM=8388608
panel 480x480
setup done
alive tick=100 heap=346600
```

(The `esp_core_dump_flash: Incorrect size of core dump image` line at boot is the leftover coredump
partition from the previous firmware; harmless.)

## Gotchas

- OPI PSRAM must be enabled or the 450 KB framebuffer allocation fails (garbage/black screen).
- Upload/read at 921600 corrupts over the CH340; use 460800.
- ST7701 needs its exact init sequence; wrong init = black screen. Some init sequences render
  inverted colors — send `0x20` (INVOFF) afterwards.
- Backlight PWM at 20 kHz does not start on this board; use 1 kHz or plain HIGH.
- PCLK 14 MHz makes the panel shimmer/jitter; 12 MHz is better but the panel still shakes
  periodically. Open investigation.
- GPIO0 and GPIO3 are RGB data lines and strapping pins; do not repurpose.
- LVGL 8.4 is the least troublesome version here; LVGL 9 needs `SPIRAM_MALLOC_ALWAYSINTERNAL=0`.

## Next steps

- [x] Identify board, flash size, PSRAM, MAC, partition layout.
- [x] Back up original 8 MB flash.
- [x] Build and flash the bring-up sketch; confirm serial banner + panel output.
- [x] Plasma demo on-device (16 fps, blit-bound at PCLK 12 MHz).
- [x] Display an embedded RGB565 image.
- [x] GT911 touch: raw I²C polling, calibrated against the panel.
- [x] LVGL 8.4 page with a pointer indev on the GT911 (tap counter + animated dot).
- [x] Frame rate: LVGL refresh period 30 → 16 ms (~33 → ~60 band flushes/s); PCLK stays 12 MHz
      because 14 MHz shimmers.
- [ ] Root-cause the periodic panel shake: powered USB port vs hub, partial-band flush during
      scanout (try full-screen draw buffer / `full_refresh`), LCD porch timing, lower PCLK.
- [x] Final shape: standalone LVGL UI (no Home Assistant integration for now).

Open follow-ups if the UI grows: full-screen draw buffer instead of 480×40 bands, and touch
gesture/scroll handling (the indev already supports it; no widgets need it yet).
