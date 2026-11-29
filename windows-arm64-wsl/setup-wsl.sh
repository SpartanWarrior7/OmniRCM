#!/bin/bash
#
#  setup-wsl.sh - installs the OmniRCM Linux ARM64 build inside WSL
#
#  Run inside your WSL distro (Start-OmniRCM.ps1 runs it for you the first time):
#    bash setup-wsl.sh
#
#  What it does:
#    1. downloads the latest OmniRCM-linux-arm64 release to ~/OmniRCM
#       and checks it against the SHA-256 digest GitHub publishes,
#    2. installs libusb and the X11 libraries OmniRCM needs (if missing),
#    3. adds a udev rule so your user can open the Switch's RCM device
#       (NVIDIA APX, 0955:7321) without root.

set -euo pipefail

REPO="DefenderOfHyrule/OmniRCM"
ASSET="OmniRCM-linux-arm64"
DEST_DIR="$HOME/OmniRCM"
DEST="$DEST_DIR/$ASSET"
RULE_FILE="/etc/udev/rules.d/70-switch.rules"

if [ "$(uname -m)" != "aarch64" ]; then
    echo "[ERROR] This WSL distro is $(uname -m), not aarch64 (ARM64)."
    echo "        Use a native ARM64 WSL distro, e.g. Ubuntu from the Microsoft Store."
    exit 1
fi

echo "[1/3] Installing required packages (may ask for your WSL sudo password)..."
PKGS="curl ca-certificates python3 libusb-1.0-0 libx11-6 libx11-xcb1 libice6 libsm6 libfontconfig1"
MISSING=""
for p in $PKGS; do
    dpkg -s "$p" >/dev/null 2>&1 || MISSING="$MISSING $p"
done
if [ -n "$MISSING" ]; then
    sudo apt-get update
    # shellcheck disable=SC2086
    sudo apt-get install -y $MISSING
else
    echo "    all present."
fi

echo "[2/3] Downloading the latest $ASSET release..."
read -r TAG URL DIGEST < <(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" \
    | python3 -c '
import json, sys
rel = json.load(sys.stdin)
asset = next(a for a in rel["assets"] if a["name"] == sys.argv[1])
digest = (asset.get("digest") or "").removeprefix("sha256:") or "-"
print(rel["tag_name"], asset["browser_download_url"], digest)
' "$ASSET")
[ "$DIGEST" = "-" ] && DIGEST=""

mkdir -p "$DEST_DIR"
curl -fL --progress-bar -o "$DEST.tmp" "$URL"

if [ -n "$DIGEST" ]; then
    ACTUAL="$(sha256sum "$DEST.tmp" | cut -d' ' -f1)"
    if [ "$ACTUAL" != "$DIGEST" ]; then
        rm -f "$DEST.tmp"
        echo "[ERROR] SHA-256 mismatch for $ASSET ($TAG)."
        echo "        expected $DIGEST"
        echo "        got      $ACTUAL"
        exit 1
    fi
    echo "    $TAG, SHA-256 verified."
else
    echo "    $TAG (GitHub published no digest for this asset; not verified)."
fi
mv "$DEST.tmp" "$DEST"
chmod +x "$DEST"

echo "[3/3] Setting up USB access for the Switch RCM device..."
# OmniRCM's in-app check looks for this exact file mentioning nintendo_switch.
if grep -qs 'nintendo_switch' "$RULE_FILE"; then
    echo "    $RULE_FILE already set up."
else
    # Same rule OmniRCM's own "set up udev" button writes (group nintendo_switch),
    # plus a VID:PID MODE 0666 line so access works without re-logging in.
    sudo groupadd -f nintendo_switch
    sudo usermod -a -G nintendo_switch "$(id -un)"
    sudo mkdir -p /etc/udev/rules.d
    sudo tee "$RULE_FILE" >/dev/null <<'EOF'
SUBSYSTEMS=="usb", ATTRS{manufacturer}=="NVIDIA Corp.", ATTRS{product}=="APX", GROUP="nintendo_switch"
SUBSYSTEM=="usb", ATTR{idVendor}=="0955", ATTR{idProduct}=="7321", GROUP="nintendo_switch", MODE="0666"
EOF
    sudo chmod 644 "$RULE_FILE"
    sudo udevadm control --reload-rules 2>/dev/null || true
    sudo udevadm trigger 2>/dev/null || true
    echo "    wrote $RULE_FILE"
fi

echo ""
echo "Done. OmniRCM is installed at $DEST"
