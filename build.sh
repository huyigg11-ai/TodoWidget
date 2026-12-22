#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

APP="build/TodoWidget.app"
APPEX="$APP/Contents/PlugIns/TodoWidgetExtension.appex"
ARCH="$(uname -m)"

rm -rf "$APP"
mkdir -p \
  "$APP/Contents/MacOS" \
  "$APP/Contents/Resources" \
  "$APPEX/Contents/MacOS" \
  "$APPEX/Contents/Resources"

# 把编译缓存和临时文件都放在工程目录内，避免受限环境下写系统缓存失败
mkdir -p .build/module-cache .build/swift-module-cache .build/tmp
export CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache"
export SWIFT_MODULECACHE_PATH="$PWD/.build/swift-module-cache"
export TMPDIR="$PWD/.build/tmp"

COMMON_FLAGS=(
  -swift-version 5
  -O
  -module-cache-path "$PWD/.build/module-cache"
  -target "${ARCH}-apple-macos14.0"
)

echo "==> 编译主 App ($ARCH, 最低 macOS 14)"
rm -f .build/TodoWidget.swiftconstvalues
swiftc \
  "${COMMON_FLAGS[@]}" \
  -whole-module-optimization \
  -module-name TodoWidget \
  -emit-const-values \
  -emit-const-values-path "$PWD/.build/TodoWidget.swiftconstvalues" \
  -Xfrontend -const-gather-protocols-file \
  -Xfrontend "$PWD/tools/appintents-protocols.json" \
  Sources/Host/*.swift \
  Sources/Shared/*.swift \
  -o "$APP/Contents/MacOS/TodoWidget" \
  -framework AppKit \
  -framework SwiftUI \
  -framework Combine \
  -framework WidgetKit \
  -framework AppIntents

echo "==> 编译桌面小组件扩展"
rm -f .build/TodoWidgetExtension.swiftconstvalues
swiftc \
  "${COMMON_FLAGS[@]}" \
  -application-extension \
  -Xlinker -e -Xlinker _NSExtensionMain \
  -whole-module-optimization \
  -module-name TodoWidgetExtension \
  -emit-const-values \
  -emit-const-values-path "$PWD/.build/TodoWidgetExtension.swiftconstvalues" \
  -Xfrontend -const-gather-protocols-file \
  -Xfrontend "$PWD/tools/appintents-protocols.json" \
  Sources/Widget/*.swift \
  Sources/Shared/*.swift \
  -o "$APPEX/Contents/MacOS/TodoWidgetExtension" \
  -framework SwiftUI \
  -framework WidgetKit \
  -framework AppIntents \
  -framework Combine

cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/WidgetInfo.plist "$APPEX/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"
printf 'XPC!????' > "$APPEX/Contents/PkgInfo"

if [ -f Resources/AppIcon.icns ]; then
  cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
fi

echo "==> 生成 App Intents 元数据（小组件按钮交互需要）"
python3 tools/appintents-gen.py \
  --module TodoWidget \
  --bundle-id local.todowidget \
  --out "$APP/Contents/Resources/Metadata.appintents" \
  .build/TodoWidget.swiftconstvalues
python3 tools/appintents-gen.py \
  --module TodoWidgetExtension \
  --bundle-id local.todowidget.widget \
  --out "$APPEX/Contents/Resources/Metadata.appintents" \
  .build/TodoWidgetExtension.swiftconstvalues

echo "==> 签名（ad-hoc）"
codesign --force --sign - --entitlements Resources/widget.entitlements "$APPEX"
codesign --force --sign - "$APP"

echo "==> 构建完成: $PWD/$APP"
echo "==> 安装: ./install.sh"
