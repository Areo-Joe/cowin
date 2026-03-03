//
//  SettingsView.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import SwiftUI

// MARK: - Settings View
struct SettingsView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        TabView {
            GeneralSettingsView()
                .environmentObject(appState)
                .tabItem {
                    Label("通用", systemImage: "gear")
                }

            AboutView()
                .tabItem {
                    Label("关于", systemImage: "info.circle")
                }
        }
        .frame(width: 450, height: 300)
        .onDisappear {
            // 设置窗口关闭时，恢复为菜单栏应用模式（隐藏 Dock 图标）
            NSApp.setActivationPolicy(.accessory)
        }
    }
}

// MARK: - General Settings
struct GeneralSettingsView: View {
    @EnvironmentObject private var appState: AppState
    @State private var cliInstallStatus: CLIInstallStatus = .checking

    var body: some View {
        Form {
            // 权限状态
            Section {
                HStack {
                    Label(
                        appState.hasAccessibilityPermission ? "已授权" : "未授权",
                        systemImage: appState.hasAccessibilityPermission ? "checkmark.circle.fill" : "xmark.circle.fill"
                    )
                    .foregroundColor(appState.hasAccessibilityPermission ? .green : .red)

                    Spacer()

                    if !appState.hasAccessibilityPermission {
                        Button("授权") {
                            AccessibilityService.shared.openAccessibilitySettings()
                        }
                    }

                    Button("刷新") {
                        appState.updatePermissionStatus()
                    }
                }
            } header: {
                Text("辅助功能权限")
            }

            // 启动设置
            Section {
                Toggle("登录时启动", isOn: Binding(
                    get: { appState.settings.launchAtLogin },
                    set: { newValue in
                        if LaunchAtLoginManager.shared.setEnabled(newValue) {
                            appState.settings.launchAtLogin = newValue
                        }
                    }
                ))
            } header: {
                Text("启动")
            }

            // 命令行工具
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("命令行工具")
                        Text(cliStatusText)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button(cliButtonText) {
                        installCLI()
                    }
                    .disabled(cliInstallStatus == .installing)
                }
            } header: {
                Text("CLI")
            } footer: {
                Text("安装后可在终端使用 `cowin` 命令")
            }
        }
        .formStyle(.grouped)
        .padding()
        .onAppear {
            checkCLIStatus()
        }
    }

    private var cliStatusText: String {
        switch cliInstallStatus {
        case .checking:
            return "检查中..."
        case .notInstalled:
            return "未安装"
        case .installed:
            return "已安装到 /usr/local/bin/cowin"
        case .installing:
            return "安装中..."
        case .error(let msg):
            return "错误: \(msg)"
        }
    }

    private var cliButtonText: String {
        switch cliInstallStatus {
        case .installed:
            return "重新安装"
        case .installing:
            return "安装中..."
        default:
            return "安装"
        }
    }

    private func checkCLIStatus() {
        let targetPath = "/usr/local/bin/cowin"
        cliInstallStatus = FileManager.default.fileExists(atPath: targetPath) ? .installed : .notInstalled
    }

    private func installCLI() {
        cliInstallStatus = .installing

        Task {
            do {
                try await CLIInstaller.install()
                await MainActor.run {
                    cliInstallStatus = .installed
                }
            } catch {
                await MainActor.run {
                    cliInstallStatus = .error(error.localizedDescription)
                }
            }
        }
    }
}

// MARK: - CLI Install Status
enum CLIInstallStatus: Equatable {
    case checking
    case notInstalled
    case installed
    case installing
    case error(String)
}

// MARK: - CLI Installer
enum CLIInstaller {
    static let targetPath = "/usr/local/bin/cowin"

    static func install() async throws {
        // CLI 源文件路径（在 app bundle 中）
        guard let cliSourcePath = Bundle.main.path(forResource: "cowin-cli", ofType: nil) else {
            throw CLIError.sourceNotFound
        }

        // 确保 /usr/local/bin 存在
        let binDir = "/usr/local/bin"
        if !FileManager.default.fileExists(atPath: binDir) {
            throw CLIError.binDirNotFound
        }

        // 使用 AppleScript 请求管理员权限来创建符号链接
        let script = """
        do shell script "ln -sf '\(cliSourcePath)' '\(targetPath)'" with administrator privileges
        """

        var error: NSDictionary?
        if let appleScript = NSAppleScript(source: script) {
            appleScript.executeAndReturnError(&error)
            if let error = error {
                throw CLIError.installFailed(error[NSAppleScript.errorMessage] as? String ?? "Unknown error")
            }
        } else {
            throw CLIError.scriptFailed
        }
    }

    enum CLIError: LocalizedError {
        case sourceNotFound
        case binDirNotFound
        case installFailed(String)
        case scriptFailed

        var errorDescription: String? {
            switch self {
            case .sourceNotFound:
                return "CLI 工具未找到"
            case .binDirNotFound:
                return "/usr/local/bin 目录不存在"
            case .installFailed(let msg):
                return msg
            case .scriptFailed:
                return "脚本执行失败"
            }
        }
    }
}

// MARK: - About View
struct AboutView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "square.on.square")
                .font(.system(size: 64))
                .foregroundColor(.accentColor)

            Text("Cowin")
                .font(.title)
                .fontWeight(.bold)

            Text("窗口组管理工具")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Text("版本 1.0.0")
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()

            Text("© 2026 Joe")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Preview
#Preview {
    SettingsView()
        .environmentObject(AppState())
}

