#!/bin/sh
# Installs from a local folder, then checks that a changed download is refused.
set -eu
binary=$1
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
case "$(uname -s) $(uname -m)" in
  "Linux x86_64") t=linux-x86_64 ;; "Darwin arm64") t=macos-arm64 ;; *) t=linux-arm64 ;;
esac
mkdir "$work/rel" && cp "$binary" "$work/rel/marrow"
(cd "$work/rel" && tar -czf "marrow-$t.tar.gz" marrow && { sha256sum "marrow-$t.tar.gz" 2>/dev/null || shasum -a 256 "marrow-$t.tar.gz"; } > SHA256SUMS.txt)
export MARROW_BASE_URL="file://$work/rel" MARROW_BIN="$work/bin"
sh install.sh > /dev/null && "$work/bin/marrow" --version
rm "$work/bin/marrow"; echo tampered >> "$work/rel/marrow-$t.tar.gz"
if sh install.sh 2> "$work/err"; then echo "FAIL: installed a changed download"; exit 1; fi
grep -q "checksum mismatch" "$work/err" && [ ! -e "$work/bin/marrow" ] && echo "install test ok"
