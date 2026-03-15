# fruitjam-appleII

A bowling score calculator written in Applesoft BASIC in high school, recovered from old dot matrix printouts, running on a [Fruit Jam](https://www.adafruit.com/product/5969) — Adafruit's RP2350-based Apple IIe emulator board.

## What's Here

### The Game

`bowling_complete.bas` is a bowling score calculator and graphical scorecard display written for the Apple II. The program draws a full 10-frame scorecard using the Apple II's high-resolution graphics mode (`HGR`), rendering each digit pixel-by-pixel with `HPLOT` commands. It handles all standard scoring rules including strikes, spares, and the 10th frame bonus balls.

The original program was written in the mid-1980s and survived as a 4-page dot matrix printout. The first and last pages were partially missing; the reconstructed version fills in those gaps. A faithful OCR transcription of exactly what survived on the printout is preserved in `bowling_ocr.bas`.

### The Hardware

The [Adafruit Fruit Jam](https://www.adafruit.com/product/5969) is a compact board built around the RP2350 microcontroller that runs a full Apple IIe emulator with DVI/HDMI output and USB keyboard support. This repo contains the emulator source (forked from [adafruit/reload-emulator](https://github.com/adafruit/reload-emulator)) with two modifications:

- **Monochrome phosphor green display** — all 16 Apple II HGR colors are mapped to a single green phosphor color (`hstx_lut` in `platforms/rp2040/systems/apple2e/src/apple2e.c`), matching the look of the green-screen monitors the original program was written on.
- **Bowling disk image baked in** — `mkdisk.py` embeds `bowling.dsk` directly into the UF2 firmware so the game loads automatically on boot.

### Pre-built Firmware

A pre-built UF2 is in `dist/apple2e.uf2`. To flash it:

1. Hold **Button 1** on the Fruit Jam, then press **Reset**
2. A USB drive named `RP2350` will appear
3. Drag `apple2e.uf2` onto it
4. The board reboots and the bowling program starts automatically

---

## Building from Source

### Prerequisites

- **ARM toolchain**: [Arm GNU Toolchain](https://developer.arm.com/downloads/-/arm-gnu-toolchain-downloads) installed at `/Applications/ArmGNUToolchain/15.2.rel1/arm-none-eabi/`
- **Java**: required for `bt.jar` (Applesoft BASIC tokenizer) and `ac.jar` (AppleCommander disk tool)
- **Python + uv**: `mkdisk.py` uses [uv](https://github.com/astral-sh/uv) to run with the `requests` package
- **CMake + Ninja**: standard build tools

On macOS:
```sh
brew install cmake ninja uv
```

### Clone

```sh
git clone --recursive https://github.com/ghampton/fruitjam-appleII.git
cd fruitjam-appleII
```

The `--recursive` flag fetches the four submodules (`pico-sdk`, `tinyusb`, `pico-extras`, `Pico-PIO-USB`).

### First-Time CMake Setup

The CMake build directory is not included in the repo. Set it up once:

```sh
cd reload-emulator
mkdir build && cd build
cmake .. -DPICO_BOARD=adafruit_feather_rp2350 -DCMAKE_BUILD_TYPE=Release -G Ninja
cd ../..
```

### Build

```sh
./rebuild.sh
```

This will:
1. Download the DOS 3.3 System Master disk image (SHA1-verified, cached after first run)
2. Tokenize `bowling_complete.bas` into an Applesoft binary
3. Build a bootable `bowling.dsk` disk image
4. Embed the disk image as a C header and compile the UF2
5. Copy the UF2 to `dist/apple2e.uf2`

### Docker Build Environment

`Dockerfile.build` provides a reproducible Ubuntu 22.04 environment with the ARM toolchain pre-installed, useful for building on Linux or in CI:

```sh
docker build -t fruitjam-build .
docker run --rm -v "$PWD:/work" fruitjam-build bash -c "cd /work && ./rebuild.sh"
```

---

## Repo Structure

```
fruitjam-appleII/
├── rebuild.sh                    # Main build script
├── Dockerfile.build              # Docker build environment
├── dist/
│   └── apple2e.uf2               # Pre-built firmware
├── BowlingFromHighSchool/
│   ├── bowling_complete.bas      # Applesoft BASIC source (authoritative)
│   ├── bowling_ocr.bas           # Raw OCR transcription from printout
│   ├── bowling_2026.bas          # Earlier reconstruction draft
│   ├── ac.jar                    # AppleCommander disk tool
│   ├── bt.jar                    # Applesoft BASIC tokenizer
│   └── make_disk.py              # Disk image assembly script
└── reload-emulator/              # Apple IIe emulator (modified)
    ├── mkdisk.py                 # Disk image embedder (modified)
    ├── src/systems/apple2e.h     # Emulator core (modified: artifact color LUT)
    └── platforms/rp2040/
        ├── systems/apple2e/src/apple2e.c  # HW color table (modified: phosphor green)
        └── lib/
            ├── pico-sdk/         # submodule
            ├── tinyusb/          # submodule
            ├── pico-extras/      # submodule
            └── Pico-PIO-USB/     # submodule
```
