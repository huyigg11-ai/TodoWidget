#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

./build.sh

SRC="$PWD/build/TodoWidget.app"
DEST="/Applications/TodoWidget.app"

echo "==> 关闭正在运行的旧版本"
pkill -x TodoWidget 2>/dev/null || true
sleep 1

echo "==> 安装到 /Applications"
rm -rf "$DEST"
if cp -R "$SRC" "$DEST" 2>/dev/null; then
  :
else
  echo "==> 需要管理员权限"
  sudo rm -rf "$DEST"
  sudo cp -R "$SRC" "$DEST"
fi

# 本机构建不会被隔离，清理一下以防万一
xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true

open "$DEST"
echo "==> 已安装并启动: $DEST"
