#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_DIR="$PROJECT_DIR/SuperMarioMac.app"
MACOS_DIR="$APP_DIR/Contents/MacOS"
RESOURCES_DIR="$APP_DIR/Contents/Resources"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

echo "Compilando SuperMarioMac..."
swiftc -O \
    -framework Cocoa \
    -framework SpriteKit \
    -framework AVFoundation \
    "$PROJECT_DIR/Sources/Localization.swift" \
    "$PROJECT_DIR/Sources/SoundEngine.swift" \
    "$PROJECT_DIR/Sources/Sprites.swift" \
    "$PROJECT_DIR/Sources/Levels.swift" \
    "$PROJECT_DIR/Sources/GameScene.swift" \
    "$PROJECT_DIR/Sources/main.swift" \
    -o "$MACOS_DIR/SuperMarioMac"

cat > "$APP_DIR/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>SuperMarioMac</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.antigravity.SuperMarioMac</string>
    <key>CFBundleName</key>
    <string>Super Mario Mac</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>12.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

if [ -f "$PROJECT_DIR/AppIcon.icns" ]; then
    cp "$PROJECT_DIR/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi

chmod +x "$MACOS_DIR/SuperMarioMac"
echo "¡Listo! App compilada en: $APP_DIR"
