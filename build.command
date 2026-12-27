#!/bin/bash
# Klik ganda untuk membangun dan menjalankan Jam Senja
cd "$(dirname "$0")" || exit 1
if ! xcrun --find swiftc >/dev/null 2>&1; then
  echo "Command Line Tools belum terpasang. Jalankan: xcode-select --install, lalu ulangi."
  exit 1
fi
APP="JamSenja.app"
mkdir -p "$APP/Contents/MacOS"
VERSI=$(sw_vers -productVersion)
echo "macOS $VERSI, $(uname -m)"
xcrun swiftc -O -target "$(uname -m)-apple-macos13.0" *.swift -o "$APP/Contents/MacOS/JamSenja" || { echo "Gagal membangun. Kirim pesan error di atas ke Claude."; exit 1; }
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>JamSenja</string>
<key>CFBundleIdentifier</key><string>local.jamsenja</string>
<key>CFBundleName</key><string>Jam Senja</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
<key>NSLocationUsageDescription</key><string>Untuk menghitung jadwal sholat sesuai lokasi Anda.</string>
<key>NSLocationWhenInUseUsageDescription</key><string>Untuk menghitung jadwal sholat sesuai lokasi Anda.</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
</dict></plist>
PLIST
codesign --force --sign - "$APP" || echo "Peringatan: penandatanganan gagal, izin lokasi mungkin tidak muncul."
pkill -x JamSenja 2>/dev/null
open "$APP" && echo "Jam Senja berjalan."
