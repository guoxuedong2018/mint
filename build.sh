#!/bin/bash
set -e

APP_NAME="MenuBarAssistant"
BUILD_DIR=".build/release"
APP_BUNDLE="${APP_NAME}.app"

echo "▶ Release 编译..."
swift build -c release

echo "▶ 创建 .app 包结构..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

# 可执行文件
cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

# Info.plist
cp "$APP_NAME/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

# 资源包（Assets 编译后的 bundle）
BUNDLE_NAME="${APP_NAME}_${APP_NAME}.bundle"
if [ -d "$BUILD_DIR/$BUNDLE_NAME" ]; then
    cp -r "$BUILD_DIR/$BUNDLE_NAME" "$APP_BUNDLE/Contents/Resources/"
fi

# 图标：将 xcassets PNG 转换为 .icns 并放入 Resources
ICONSET_TMP="$(mktemp -d)/AppIcon.iconset"
ICON_SRC="${APP_NAME}/Resources/Assets.xcassets/AppIcon.appiconset"
mkdir -p "$ICONSET_TMP"
cp "${ICON_SRC}/AppIcon_16.png"   "$ICONSET_TMP/icon_16x16.png"
cp "${ICON_SRC}/AppIcon_32.png"   "$ICONSET_TMP/icon_16x16@2x.png"
cp "${ICON_SRC}/AppIcon_32.png"   "$ICONSET_TMP/icon_32x32.png"
cp "${ICON_SRC}/AppIcon_64.png"   "$ICONSET_TMP/icon_32x32@2x.png"
cp "${ICON_SRC}/AppIcon_128.png"  "$ICONSET_TMP/icon_128x128.png"
cp "${ICON_SRC}/AppIcon_256.png"  "$ICONSET_TMP/icon_128x128@2x.png"
cp "${ICON_SRC}/AppIcon_256.png"  "$ICONSET_TMP/icon_256x256.png"
cp "${ICON_SRC}/AppIcon_512.png"  "$ICONSET_TMP/icon_256x256@2x.png"
cp "${ICON_SRC}/AppIcon_512.png"  "$ICONSET_TMP/icon_512x512.png"
cp "${ICON_SRC}/AppIcon_1024.png" "$ICONSET_TMP/icon_512x512@2x.png"
iconutil -c icns "$ICONSET_TMP" -o "$APP_BUNDLE/Contents/Resources/AppIcon.icns"

echo "▶ 设置可执行权限..."
chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

echo ""
echo "✓ 完成：$APP_BUNDLE"
echo "  双击即可运行，或拖入 /Applications 全局安装"
echo ""
echo "  如需自签名（去除安全提示）："
echo "  codesign --force --deep --sign - $APP_BUNDLE"
