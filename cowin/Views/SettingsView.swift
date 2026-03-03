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
        }
        .formStyle(.grouped)
        .padding()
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

