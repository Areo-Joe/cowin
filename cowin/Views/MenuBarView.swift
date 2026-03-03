//
//  MenuBarView.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import SwiftUI

// MARK: - Menu Bar View
/// Menu Bar 弹出窗口的主视图
struct MenuBarView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openSettings) private var openSettings
    @State private var isShowingNewGroupSheet = false
    @State private var isShowingWindowPicker = false
    @State private var selectedGroupForEdit: WindowGroup?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 权限警告
            if !appState.hasAccessibilityPermission {
                PermissionWarningView()
                Divider()
            }

            // 窗口组列表
            if appState.windowGroups.isEmpty {
                emptyStateView
            } else {
                groupListView
            }

            Divider()

            // 操作按钮
            actionButtonsView
        }
        .frame(width: 280)
        .sheet(isPresented: $isShowingNewGroupSheet) {
            GroupEditorView(mode: .create)
                .environmentObject(appState)
        }
        .sheet(item: $selectedGroupForEdit) { group in
            GroupEditorView(mode: .edit(group))
                .environmentObject(appState)
        }
    }

    /// 关闭 popover
    private func closePopover() {
        // 通过查找最近的 NSPopover 并关闭
        NSApp.keyWindow?.close()
    }
    
    // MARK: - Subviews
    
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "square.on.square.dashed")
                .font(.system(size: 32))
                .foregroundColor(.secondary)
            
            Text("还没有窗口组")
                .font(.headline)
            
            Text("创建窗口组来组织你的工作空间")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("创建第一个窗口组") {
                isShowingNewGroupSheet = true
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity)
    }
    
    private var groupListView: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(appState.windowGroups) { group in
                GroupRowView(
                    group: group,
                    isActive: appState.activeGroupId == group.id,
                    onSelect: {
                        appState.switchToGroup(group)
                        closePopover()  // 切换后关闭
                    },
                    onEdit: {
                        selectedGroupForEdit = group
                    }
                )
            }
        }
        .padding(.vertical, 4)
    }
    
    private var actionButtonsView: some View {
        VStack(alignment: .leading, spacing: 2) {
            // 新建组
            MenuBarButton(
                title: "新建窗口组...",
                icon: "plus.circle",
                shortcut: nil
            ) {
                isShowingNewGroupSheet = true
            }
            
            // 设置
            MenuBarButton(
                title: "设置...",
                icon: "gear"
            ) {
                Task { @MainActor in
                    // 临时显示 Dock 图标以便窗口能获得焦点
                    NSApp.setActivationPolicy(.regular)
                    try? await Task.sleep(for: .milliseconds(50))

                    // 激活应用
                    NSApp.activate(ignoringOtherApps: true)

                    // 打开设置
                    openSettings()

                    // 确保设置窗口在最前
                    try? await Task.sleep(for: .milliseconds(100))
                    if let settingsWindow = NSApp.windows.first(where: {
                        $0.identifier?.rawValue == "com.apple.SwiftUI.Settings" ||
                        $0.title.contains("设置") || $0.title.contains("Settings")
                    }) {
                        settingsWindow.makeKeyAndOrderFront(nil)
                        settingsWindow.orderFrontRegardless()
                    }
                }
            }

            Divider()
            
            // 退出
            MenuBarButton(
                title: "退出 Cowin",
                icon: "power"
            ) {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Group Row View
struct GroupRowView: View {
    let group: WindowGroup
    let isActive: Bool
    let onSelect: () -> Void
    let onEdit: () -> Void
    
    @State private var isHovering = false
    
    var body: some View {
        HStack {
            Image(systemName: group.icon)
                .frame(width: 20)
                .foregroundColor(isActive ? .accentColor : .primary)
            
            Text(group.name)
                .fontWeight(isActive ? .semibold : .regular)

            Spacer()

            if isHovering {
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.caption)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(backgroundColor)
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .onHover { isHovering = $0 }
    }
    
    private var backgroundColor: Color {
        if isActive {
            return Color.accentColor.opacity(0.15)
        } else if isHovering {
            return Color.primary.opacity(0.05)
        }
        return Color.clear
    }
}

