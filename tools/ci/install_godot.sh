#!/usr/bin/env bash
# Download the Godot version in versions.env and verify its checksum. For GitHub Actions.
# Usage: bash tools/ci/install_godot.sh <folder>     (the binary is <folder>/godot)

source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

[[ $# -eq 1 && "$1" != -* ]] || usage
dest="$1"
if [[ -x "$dest/godot" ]]; then log "Godot is already in: $dest"; exit 0; fi

name="Godot_v${GODOT_VERSION}_linux.x86_64"
base="https://github.com/godotengine/godot/releases/download/$GODOT_VERSION"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT

curl -fsSL --retry 3 -o "$work/$name.zip" "$base/$name.zip"
curl -fsSL --retry 3 -o "$work/SHA512-SUMS.txt" "$base/SHA512-SUMS.txt"
(cd "$work" && grep -F "  $name.zip" SHA512-SUMS.txt | sha512sum -c --quiet -) \
  || die "The Godot download is damaged." 1

unzip -q "$work/$name.zip" -d "$work"
mkdir -p "$dest"
install -m 755 "$work/$name" "$dest/godot"
log "Godot $GODOT_VERSION is installed in: $dest"
