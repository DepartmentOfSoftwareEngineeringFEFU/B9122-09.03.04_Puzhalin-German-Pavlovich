#!/bin/sh
# install.sh --- install myvcs on your system

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MYVCS_SRC="$SCRIPT_DIR/myvcs"
PREFIX="${PREFIX:-/usr/local}"

echo "Installing myvcs to $PREFIX/bin..."

sudo cp "$MYVCS_SRC/myvcs" "$PREFIX/bin/"
sudo chmod 755 "$PREFIX/bin/myvcs"

for cmd in init add fix restore status rewind log branch merge diff; do
    if test -f "$MYVCS_SRC/$cmd.sh"; then
        sudo ln -sf "$PREFIX/bin/myvcs" "$PREFIX/bin/myvcs-$cmd"
    fi
done

echo "Installation complete!"
echo ""
echo "Now you can run 'myvcs' from anywhere"