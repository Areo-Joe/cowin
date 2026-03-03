# Cowin - macOS 窗口组管理工具

Cowin 是一个 macOS 菜单栏应用，用于管理和快速切换窗口组。适合需要在多个工作上下文之间切换的用户。

## 功能特性

- 📦 **窗口组管理** - 将多个窗口保存为一个组，一键切换
- 🖥️ **菜单栏应用** - 不占用 Dock 空间，随时可用
- ⌨️ **命令行工具** - 完整的 CLI 支持，方便脚本集成
- 🔄 **稳定的窗口识别** - 使用系统级窗口 ID，不受窗口标题变化影响

## 安装

### 前置要求

- macOS 14.0 (Sonoma) 或更高版本
- Xcode 15.0 或更高版本（用于编译）

### 编译安装

```bash
# 1. 克隆仓库
git clone https://github.com/anthropics/cowin.git
cd cowin

# 2. 编译
xcodebuild -scheme cowin -configuration Release build -derivedDataPath ./build

# 3. 安装到 Applications
cp -r ./build/Build/Products/Release/cowin.app /Applications/

# 4. 启动
open /Applications/cowin.app
```

首次启动时，macOS 会提示授权「辅助功能」权限，请前往系统设置允许。

### 更新到新版本

```bash
# 1. 退出正在运行的 Cowin
pkill -x cowin

# 2. 拉取最新代码
cd cowin
git pull

# 3. 重新编译
xcodebuild -scheme cowin -configuration Release build -derivedDataPath ./build

# 4. 删除旧版本（重要！）
rm -rf /Applications/cowin.app

# 5. 安装新版本
cp -r ./build/Build/Products/Release/cowin.app /Applications/

# 6. 重新授权辅助功能权限
# 打开系统设置 → 隐私与安全性 → 辅助功能
# 找到 Cowin，先关闭开关，再重新打开
# （如果列表中有多个 Cowin，全部删除后重新添加）

# 7. 启动新版本
open /Applications/cowin.app
```

> ⚠️ **注意**：每次重新编译安装后，都需要在系统设置中重新授权辅助功能权限。
> 建议先关闭再打开开关，或删除后重新添加，否则可能无法正常获取窗口列表。

## 使用方法

### GUI 使用

1. 启动 Cowin 后，菜单栏会出现图标
2. 点击图标打开主面板
3. 点击「新建窗口组」创建组
4. 在组中添加需要的窗口
5. 之后点击组名即可切换到该组的所有窗口

### CLI 使用

首先安装命令行工具：
- 打开 Cowin → 设置 → CLI → 点击「安装」

或者手动安装：
```bash
sudo ln -sf "/Applications/cowin.app/Contents/Resources/cowin-cli" /usr/local/bin/cowin
```

#### 命令列表

```bash
# 窗口组操作
cowin list                      # 列出所有窗口组
cowin create <组名>             # 创建空窗口组
cowin delete <组名>             # 删除窗口组
cowin rename <旧名> <新名>      # 重命名窗口组
cowin switch <组名>             # 切换到指定窗口组

# 窗口操作
cowin windows                   # 列出当前所有活动窗口（带 ID）
cowin show <组名>               # 显示组内窗口列表
cowin add <组名> <窗口ID...>    # 添加窗口到组
cowin add-all <组名>            # 添加所有当前窗口到组
cowin remove <组名> <窗口ID...> # 从组中移除窗口

# 其他
cowin reset                     # 删除所有窗口组
cowin help                      # 显示帮助信息
cowin version                   # 显示版本
```

#### 使用示例

```bash
# 查看当前窗口
cowin windows
# 输出:
# 23222  [Google Chrome] GitHub - Google Chrome
# 22915  [Xcode] MyProject — main.swift
# 23475  [Zed] my-project — index.ts

# 创建工作组
cowin create 开发

# 添加窗口到组
cowin add 开发 22915 23475

# 查看组内窗口
cowin show 开发

# 切换到该组（将组内窗口推到最前）
cowin switch 开发
```

## 权限说明

Cowin 需要「辅助功能」权限来：
- 获取和控制窗口
- 将窗口推到前台

授权路径：系统设置 → 隐私与安全性 → 辅助功能 → 允许 Cowin

## 许可证

MIT License

