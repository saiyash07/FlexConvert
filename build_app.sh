#!/bin/bash

# FlexConvert macOS Bundle Compiler Script with Icon Generator

APP_NAME="FlexConvert"
BUILD_DIR="./build"
APP_DIR="${BUILD_DIR}/${APP_NAME}.app"
CONTENTS_DIR="${APP_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"

echo "🧹 Cleaning previous build..."
rm -rf "$BUILD_DIR"

echo "📂 Creating bundle structure..."
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

echo "🔨 Compiling Swift sources..."
swiftc -O \
    main.swift \
    Converter.swift \
    Downloader.swift \
    -o "${MACOS_DIR}/${APP_NAME}"

if [ $? -ne 0 ]; then
    echo "❌ Compilation failed!"
    exit 1
fi
echo "✅ Compilation successful."

# Generate macOS Icon (.icns) if the source PNG is present
SOURCE_PNG="/Users/saiyashpoojari/.gemini/antigravity-ide/brain/acb5e2e7-9761-49aa-9d0a-de91dfcbec5d/flexconvert_app_icon_1782829152301.png"

if [ -f "$SOURCE_PNG" ]; then
    echo "🎨 Source PNG found. Generating macOS Retina .icns..."
    ICONSET_DIR="./AppIcon.iconset"
    mkdir -p "$ICONSET_DIR"
    
    sips -s format png -z 16 16     "$SOURCE_PNG" --out "${ICONSET_DIR}/icon_16x16.png" &>/dev/null
    sips -s format png -z 32 32     "$SOURCE_PNG" --out "${ICONSET_DIR}/icon_16x16@2x.png" &>/dev/null
    sips -s format png -z 32 32     "$SOURCE_PNG" --out "${ICONSET_DIR}/icon_32x32.png" &>/dev/null
    sips -s format png -z 64 64     "$SOURCE_PNG" --out "${ICONSET_DIR}/icon_32x32@2x.png" &>/dev/null
    sips -s format png -z 128 128   "$SOURCE_PNG" --out "${ICONSET_DIR}/icon_128x128.png" &>/dev/null
    sips -s format png -z 256 256   "$SOURCE_PNG" --out "${ICONSET_DIR}/icon_128x128@2x.png" &>/dev/null
    sips -s format png -z 256 256   "$SOURCE_PNG" --out "${ICONSET_DIR}/icon_256x256.png" &>/dev/null
    sips -s format png -z 512 512   "$SOURCE_PNG" --out "${ICONSET_DIR}/icon_256x256@2x.png" &>/dev/null
    sips -s format png -z 512 512   "$SOURCE_PNG" --out "${ICONSET_DIR}/icon_512x512.png" &>/dev/null
    sips -s format png -z 1024 1024 "$SOURCE_PNG" --out "${ICONSET_DIR}/icon_512x512@2x.png" &>/dev/null
    
    iconutil -c icns "$ICONSET_DIR"
    
    if [ -f "AppIcon.icns" ]; then
        mv AppIcon.icns "${RESOURCES_DIR}/"
        echo "✅ Generated and moved AppIcon.icns to Resources."
    else
        echo "⚠️ Failed to compile iconset to .icns."
    fi
    
    rm -rf "$ICONSET_DIR"
else
    echo "⚠️ Source PNG not found at $SOURCE_PNG. Building without custom app icon."
fi

echo "📄 Generating Info.plist..."
cat <<EOF > "${CONTENTS_DIR}/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>com.flexconvert.app</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>10.15</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
</dict>
</plist>
EOF

echo "📦 Packaging web assets..."
cp -R assets "$RESOURCES_DIR/"

echo "🚀 Application built successfully at: ${APP_DIR}"
echo "Run the application using: open ${APP_DIR}"

# Executable permissions verification
