#!/bin/bash
# The menu bar item opens this in Terminal: it installs the latest release over the current one.
set -euo pipefail
REPO=https://github.com/LuminiteTime/no-vpn-no-claude

PAGE=$(curl -fsSIL -o /dev/null -w '%{url_effective}' "$REPO/releases/latest")
TAG=${PAGE##*/}
[[ "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "No release found at $PAGE" >&2; exit 1; }

SOURCE=$(mktemp -d -t novpn-update)
trap 'rm -rf "$SOURCE"' EXIT
curl -fsSL "$REPO/archive/refs/tags/$TAG.tar.gz" | tar -xz --strip-components 1 -C "$SOURCE"

echo "Updating no-vpn-no-claude to $TAG, notes at $PAGE"
echo "Countries and the Claude Code launch check stay as they are."
echo "Claude is blocked for a few seconds during the install, so let running sessions finish first."
echo "Enter your Mac password to install, or press Ctrl+C to cancel."
sudo "$SOURCE/install.sh" --update
