#!/bin/bash
# 编译 CLI 工具并复制到 app bundle

set -e

CLI_SOURCE="${SRCROOT}/cowin-cli/main.swift"
CLI_OUTPUT="${BUILT_PRODUCTS_DIR}/${CONTENTS_FOLDER_PATH}/Resources/cowin-cli"

echo "Building CLI from: ${CLI_SOURCE}"
echo "Output to: ${CLI_OUTPUT}"

# 编译 CLI
swiftc -O -o "${CLI_OUTPUT}" "${CLI_SOURCE}"

# 设置可执行权限
chmod +x "${CLI_OUTPUT}"

echo "CLI build complete"

