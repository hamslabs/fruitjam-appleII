#!/bin/bash
# Rebuild the Fruit Jam Apple IIe UF2 with the latest bowling_complete.bas
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BOWLING_DIR="$SCRIPT_DIR/BowlingFromHighSchool"
RELOAD_DIR="$SCRIPT_DIR/reload-emulator"
BT_JAR="$BOWLING_DIR/bt.jar"
AC_JAR="$BOWLING_DIR/ac.jar"
ARM_PATH="/Applications/ArmGNUToolchain/15.2.rel1/arm-none-eabi/bin"
UF2="$RELOAD_DIR/build/systems/apple2e/apple2e.uf2"

export PATH="$ARM_PATH:$PATH"
export CFLAGS="-include $RELOAD_DIR/fruitjam_cflags.h -g3 -ggdb"
export CXXFLAGS="-include $RELOAD_DIR/fruitjam_cflags.h -g3 -ggdb"

DOS33_MASTER="$BOWLING_DIR/dos33_master.dsk"
DOS33_SHA="3fa11335d2cd63d7694a9ece304b2f11f444be0e"
DOS33_URL="https://archive.org/download/011a_DOS_3.3_System_Master/011a_DOS_3.3_System_Master.dsk"

echo "==> Checking DOS 3.3 System Master"
if [ ! -f "$DOS33_MASTER" ] || [ "$(shasum "$DOS33_MASTER" | awk '{print $1}')" != "$DOS33_SHA" ]; then
  echo "    Downloading DOS 3.3 System Master..."
  curl -L -o "$DOS33_MASTER" "$DOS33_URL" --silent --show-error
  GOT_SHA=$(shasum "$DOS33_MASTER" | awk '{print $1}')
  if [ "$GOT_SHA" != "$DOS33_SHA" ]; then
    echo "ERROR: DOS 3.3 master SHA1 mismatch: got $GOT_SHA" >&2
    exit 1
  fi
fi
echo "    OK ($DOS33_SHA)"

echo "==> Tokenizing bowling_complete.bas"
java -jar "$BT_JAR" -a 0x0801 -o "$BOWLING_DIR/BOWLING.bin" "$BOWLING_DIR/bowling_complete.bas"

echo "==> Tokenizing HELLO (auto-run stub)"
# HELLO is the DOS 3.3 auto-boot program; it just chains to BOWLING
cat > /tmp/_hello.bas << 'BASEOF'
10 PRINT CHR$(4);"RUN BOWLING"
BASEOF
java -jar "$BT_JAR" -a 0x0801 -o /tmp/HELLO.bin /tmp/_hello.bas

echo "==> Rebuilding bowling.dsk (from DOS 3.3 System Master)"
# Start with a complete copy of the real DOS 3.3 System Master so ALL tracks
# (boot tracks 0-2 AND catalog/VTOC) come from an authentic, compatible source.
cp "$DOS33_MASTER" "$BOWLING_DIR/bowling.dsk"
# Remove/replace the System Master's locked HELLO with our auto-run stub
java -jar "$AC_JAR" -u "$BOWLING_DIR/bowling.dsk" HELLO
java -jar "$AC_JAR" -d "$BOWLING_DIR/bowling.dsk" HELLO
java -jar "$AC_JAR" -p "$BOWLING_DIR/bowling.dsk" HELLO A 0x0801 < /tmp/HELLO.bin
# Add the BOWLING program
java -jar "$AC_JAR" -p "$BOWLING_DIR/bowling.dsk" BOWLING A 0x0801 < "$BOWLING_DIR/BOWLING.bin"

echo "==> Recomputing SHA1"
NEW_SHA=$(shasum "$BOWLING_DIR/bowling.dsk" | awk '{print $1}')
echo "    $NEW_SHA"

echo "==> Updating mkdisk.py with new SHA1"
sed -i '' \
  "s|do_dsk(\"bowling\", \"../BowlingFromHighSchool/bowling.dsk\", \"sha1\", \"[^\"]*\"|do_dsk(\"bowling\", \"../BowlingFromHighSchool/bowling.dsk\", \"sha1\", \"$NEW_SHA\"|" \
  "$RELOAD_DIR/mkdisk.py"

echo "==> Regenerating disk image headers"
cd "$RELOAD_DIR"
# Remove cached bowling header so mkdisk.py reconverts it
rm -f src/images/bowling.h
uv run --with requests python mkdisk.py

echo "==> Building UF2"
make -C build -j$(sysctl -n hw.ncpu) apple2e

echo "==> Copying bowling.dsk to microM8 MyDisks"
MICROM8_DISKS="$HOME/Documents/microM8/MyDisks"
if [ -d "$MICROM8_DISKS" ]; then
  cp "$BOWLING_DIR/bowling.dsk" "$MICROM8_DISKS/bowling.dsk"
  echo "    Copied to $MICROM8_DISKS/bowling.dsk"
else
  echo "    (microM8 MyDisks not found, skipping)"
fi

echo ""
echo "Done! UF2 is at:"
echo "  $UF2"
echo ""
echo "To flash: hold Button 1, press Reset, then drag apple2e.uf2 to the RP2350 drive."
echo ""
echo "To test in microM8: quit and reopen microM8, load bowling.dsk, then type:  RUN BOWLING"
