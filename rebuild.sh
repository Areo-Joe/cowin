#!/bin/bash
# Cowin 开发脚本：编译、安装、重置权限

set -e

echo "🔨 编译中..."
xcodebuild -scheme cowin -configuration Debug build -derivedDataPath ./build -quiet

echo "📦 安装到 /Applications..."
rm -rf /Applications/cowin.app
cp -R ./build/Build/Products/Debug/cowin.app /Applications/cowin.app

echo "🔑 重置辅助功能权限..."
tccutil reset Accessibility areo-joe.cowin

echo "🚀 启动应用..."
open /Applications/cowin.app

echo ""
echo "✅ 完成！请在系统设置中授权辅助功能权限。"
echo "   快捷键: ⌃⌥C (Control+Option+C) 打开 Cowin"

