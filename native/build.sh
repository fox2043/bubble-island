#!/bin/bash
# Run from the repository root on macOS with Xcode installed.
set -euo pipefail
export COPYFILE_DISABLE=1
src="$(cd "$(dirname "$0")" && pwd)"
root="$PWD"
test -s index.html
test -s icon-1024.png
sdk="$(xcrun --sdk iphoneos --show-sdk-path)"
work="$(mktemp -d "${TMPDIR:-/tmp}/bubble-island.XXXXXXXX")"
app="$work/Payload/BubbleIsland.app"
mkdir -p "$app/Game" "$root/dist"

plutil -lint "$src/Info.plist"
plutil -convert binary1 -o "$app/Info.plist" "$src/Info.plist"
xcrun --sdk iphoneos swiftc -swift-version 5 -parse-as-library -emit-executable \
    -target arm64-apple-ios16.4 -sdk "$sdk" -module-name BubbleIsland \
    -framework UIKit -framework WebKit -O "$src/Game.swift" -o "$app/BubbleIsland"
chmod 755 "$app/BubbleIsland"
test "$(xcrun lipo -archs "$app/BubbleIsland")" = arm64
xcrun vtool -show-build "$app/BubbleIsland"

for points in 20 29 40 76; do
    sips -z "$points" "$points" icon-1024.png --out "$app/Icon-$points.png" >/dev/null
    sips -z "$((points*2))" "$((points*2))" icon-1024.png --out "$app/Icon-$points@2x.png" >/dev/null
done
sips -z 167 167 icon-1024.png --out "$app/Icon-83.5@2x.png" >/dev/null

# The game is self-contained. Remove web distribution metadata in this bundle.
python3 - "$app/Game/index.html" <<'PY'
import pathlib, re, sys
html = pathlib.Path("index.html").read_text(encoding="utf-8-sig")
html = re.sub(r"""<link\s+[^>]*rel=["'](?:manifest|apple-touch-icon|icon)["'][^>]*>""", "", html, flags=re.I)
csp = ("default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; "
       "img-src data: blob:; media-src data: blob:; base-uri 'none'; form-action 'none'")
assert "<head>" in html
meta = '<meta http-equiv="Content-Security-Policy" content="' + csp + '">'
pathlib.Path(sys.argv[1]).write_text(html.replace("<head>", "<head>" + meta, 1), encoding="utf-8")
PY

if codesign -d "$app/BubbleIsland" 2>/dev/null; then
    codesign --remove-signature "$app/BubbleIsland"
fi
(
    cd "$work"
    zip -Xqr BubbleIsland-iPad.ipa Payload
    unzip -tq BubbleIsland-iPad.ipa
)
cp "$work/BubbleIsland-iPad.ipa" "$root/dist/BubbleIsland-iPad.ipa"
echo "Unsigned iPadOS app ready for Apple developer signing:"
shasum -a 256 "$root/dist/BubbleIsland-iPad.ipa"
