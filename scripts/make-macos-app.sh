#!/bin/sh
# Build PokeDaisy.app for macOS from a local build of the upstream Linux frontend.
# Put this in <repo>/scripts/ and run it. Output lands in <repo>/dist/PokeDaisy.app
set -eu

SRC="$(cd "$(dirname "$0")/.." && pwd)"
APP="$SRC/dist/PokeDaisy.app"
BIN="$SRC/linux/build/pokedaisy-linux"
GBC="$SRC/build/gbc/pokedaisy_gbc_libretro.dylib"

if [ ! -x "$BIN" ]; then
  echo "no binary at $BIN - build it first (see MACOS.md)" >&2
  exit 1
fi
if [ ! -f "$GBC" ]; then
  echo "no core at $GBC - build it first (see MACOS.md)" >&2
  exit 1
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS/cores" "$APP/Contents/Frameworks" "$APP/Contents/Resources"

cp "$BIN" "$APP/Contents/MacOS/pokedaisy-linux"
cp "$GBC" "$APP/Contents/MacOS/cores/pokedaisy_gbc_libretro.so"
cp "$GBC" "$APP/Contents/MacOS/cores/pokedaisy_gba_libretro.so"

# Copy every non-system library the binary needs into the bundle, and repoint it.
bundle_deps() {
  target="$1"
  otool -L "$target" | tail -n +2 | awk '{print $1}' | while read -r dep; do
    case "$dep" in
      /usr/lib/*|/System/*|@*) continue ;;
    esac
    base="$(basename "$dep")"
    if [ ! -f "$APP/Contents/Frameworks/$base" ]; then
      cp "$dep" "$APP/Contents/Frameworks/$base"
      chmod u+w "$APP/Contents/Frameworks/$base"
      install_name_tool -id "@executable_path/../Frameworks/$base" "$APP/Contents/Frameworks/$base"
      bundle_deps "$APP/Contents/Frameworks/$base"
    fi
    install_name_tool -change "$dep" "@executable_path/../Frameworks/$base" "$target" 2>/dev/null || true
  done
}

bundle_deps "$APP/Contents/MacOS/pokedaisy-linux"

cat > "$APP/Contents/MacOS/PokeDaisy" <<'LAUNCH'
#!/bin/sh
DIR="$(cd "$(dirname "$0")" && pwd)"
export POCKET_CORE_DIR="$DIR/cores"
exec "$DIR/pokedaisy-linux" --data "$HOME/Library/Application Support/PokeDaisy"
LAUNCH
chmod +x "$APP/Contents/MacOS/PokeDaisy"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleName</key><string>PokeDaisy</string>
	<key>CFBundleDisplayName</key><string>PokeDaisy</string>
	<key>CFBundleIdentifier</key><string>com.pokedaisy.macos</string>
	<key>CFBundleExecutable</key><string>PokeDaisy</string>
	<key>CFBundlePackageType</key><string>APPL</string>
	<key>CFBundleShortVersionString</key><string>1.7.1</string>
	<key>CFBundleVersion</key><string>1.7.1</string>
	<key>LSMinimumSystemVersion</key><string>11.0</string>
	<key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || codesign --force --sign - "$APP"
echo "built $APP"
