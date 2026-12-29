#!/bin/sh
# Installs marrow into ~/.local/bin (or $MARROW_BIN). Checks SHA-256 first; never uses sudo and
# never edits your shell profile or your agents' settings.
set -eu
repo="Mohammad-Palla/marrow"
base="${MARROW_BASE_URL:-https://github.com/$repo/releases/latest/download}"
bin="${MARROW_BIN:-$HOME/.local/bin}"
die() { printf 'marrow install: %s\n' "$*" >&2; exit 1; }

case "$(uname -s) $(uname -m)" in
  "Linux x86_64") target=linux-x86_64 ;;
  "Linux aarch64" | "Linux arm64") target=linux-arm64 ;;
  "Darwin arm64") target=macos-arm64 ;;
  *) die "no build for $(uname -s) $(uname -m) yet; see the README to build from source" ;;
esac

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
file="marrow-$target.tar.gz"
curl -fsSL "$base/$file" -o "$tmp/$file" || die "could not download $file"
curl -fsSL "$base/SHA256SUMS.txt" -o "$tmp/SHA256SUMS.txt" || die "could not download checksums"
want=$(awk -v f="$file" '$2 == f || $2 == "*" f { print $1 }' "$tmp/SHA256SUMS.txt")
[ -n "$want" ] || die "no checksum listed for $file"
if command -v sha256sum >/dev/null 2>&1; then got=$(sha256sum "$tmp/$file" | cut -d' ' -f1)
else got=$(shasum -a 256 "$tmp/$file" | cut -d' ' -f1); fi
[ "$want" = "$got" ] || die "checksum mismatch for $file; nothing was installed"

tar -xzf "$tmp/$file" -C "$tmp" marrow
"$tmp/marrow" --version >/dev/null || die "the download does not run on this computer"
mkdir -p "$bin"
# Write beside the target, then rename, so a running marrow is never half-replaced.
cp "$tmp/marrow" "$bin/.marrow.new" && chmod 755 "$bin/.marrow.new" && mv -f "$bin/.marrow.new" "$bin/marrow"
echo "Installed $("$bin/marrow" --version) to $bin/marrow"
case ":$PATH:" in *":$bin:"*) ;; *) echo "Add it to your PATH: export PATH=\"$bin:\$PATH\"" ;; esac
echo "Next: marrow audit   (read-only)"
