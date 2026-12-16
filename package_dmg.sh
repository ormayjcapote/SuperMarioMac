#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_DIR="$PROJECT_DIR/SuperMarioMac.app"
DMG_STAGING="$PROJECT_DIR/dmg_staging"
DMG_OUT="$PROJECT_DIR/SuperMarioMac-1.0.dmg"

if [ ! -d "$APP_DIR" ]; then
    echo "No se encontró $APP_DIR. Ejecutando build.sh..."
    "$PROJECT_DIR/build.sh"
fi

rm -rf "$DMG_STAGING" "$DMG_OUT"
mkdir -p "$DMG_STAGING"

cp -R "$APP_DIR" "$DMG_STAGING/SuperMarioMac.app"
ln -s /Applications "$DMG_STAGING/Applications"

echo "Creando instalador DMG..."
hdiutil create \
    -volname "Super Mario Mac" \
    -srcfolder "$DMG_STAGING" \
    -ov \
    -format UDZO \
    "$DMG_OUT"

rm -rf "$DMG_STAGING"
echo "¡Instalador listo en: $DMG_OUT"
