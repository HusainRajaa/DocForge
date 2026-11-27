#!/bin/bash
set -e

echo "=========================================="
echo "    Packaging DocForge for macOS"
echo "=========================================="

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

APP_NAME="DocForge"
APP_BUNDLE="${PROJECT_DIR}/build/${APP_NAME}.app"
DMG_NAME="DocForge-1.0.0.dmg"

echo "1. Building Release Binary..."
swift build -c release --product DocForge

echo "2. Assembling .app Bundle..."
rm -rf "$APP_BUNDLE" "${PROJECT_DIR}/${APP_NAME}.app"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

cp ".build/arm64-apple-macosx/release/DocForge" "${APP_BUNDLE}/Contents/MacOS/DocForge"
chmod +x "${APP_BUNDLE}/Contents/MacOS/DocForge"

if [ -f "/tmp/AppIcon.icns" ]; then
    cp "/tmp/AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
fi

# PkgInfo
echo -n "APPL????" > "${APP_BUNDLE}/Contents/PkgInfo"

# Info.plist
cat << 'EOF' > "${APP_BUNDLE}/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>DocForge</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.docforge.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>DocForge</string>
    <key>CFBundleDisplayName</key>
    <string>DocForge</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 DocForge. All rights reserved.</string>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeName</key>
            <string>PDF Document</string>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>LSHandlerRank</key>
            <string>Alternate</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>com.adobe.pdf</string>
            </array>
        </dict>
        <dict>
            <key>CFBundleTypeName</key>
            <string>Images</string>
            <key>CFBundleTypeRole</key>
            <string>Viewer</string>
            <key>LSHandlerRank</key>
            <string>Alternate</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>public.image</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
EOF

echo "3. Signing Application Bundle (Ad-Hoc)..."
codesign --force --deep --sign - "${APP_BUNDLE}"

# Copy to root directory as well for easy access
cp -R "${APP_BUNDLE}" "${PROJECT_DIR}/${APP_NAME}.app"

echo "4. Generating DMG Installer..."
STAGING_DIR="/tmp/docforge_dmg_staging"
rm -rf "$STAGING_DIR" "${PROJECT_DIR}/${DMG_NAME}"
mkdir -p "$STAGING_DIR"

cp -R "${APP_BUNDLE}" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"

hdiutil create -volname "DocForge" \
               -srcfolder "$STAGING_DIR" \
               -ov \
               -format UDZO \
               "${PROJECT_DIR}/${DMG_NAME}"

rm -rf "$STAGING_DIR"

echo "=========================================="
echo "  SUCCESSFULLY CREATED:"
echo "  • Application: ${PROJECT_DIR}/${APP_NAME}.app"
echo "  • DMG Installer: ${PROJECT_DIR}/${DMG_NAME}"
echo "=========================================="

