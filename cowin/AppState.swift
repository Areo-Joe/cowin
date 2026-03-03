//
//  AppState.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import SwiftUI

// MARK: - App State
/// 全局应用状态，管理窗口组和设置
@MainActor
final class AppState: ObservableObject {
    // MARK: - Published Properties

    /// 所有窗口组
    @Published var windowGroups: [WindowGroup] = []

    /// 当前激活的窗口组 ID
    @Published var activeGroupId: UUID?

    /// 是否有辅助功能权限
    @Published var hasAccessibilityPermission: Bool = false

    /// 应用设置
    @Published var settings: AppSettings = AppSettings()

    // MARK: - Services

    private let groupManager: GroupManager
    private let windowService: WindowService

    /// 权限检查定时器
    private var permissionCheckTimer: Timer?

    // MARK: - Computed Properties

    /// 当前激活的窗口组
    var activeGroup: WindowGroup? {
        guard let id = activeGroupId else { return nil }
        return windowGroups.first { $0.id == id }
    }

    // MARK: - Initialization

    init() {
        self.groupManager = GroupManager()
        self.windowService = WindowService()

        // 加载持久化数据
        loadData()

        // 检查权限
        updatePermissionStatus()

        // 启动权限定时检查（每 3 秒检查一次，直到获得权限）
        startPermissionCheck()
    }

    deinit {
        permissionCheckTimer?.invalidate()
    }

    // MARK: - Public Methods

    /// 切换到指定窗口组
    func switchToGroup(_ group: WindowGroup) {
        guard hasAccessibilityPermission else {
            AccessibilityService.shared.checkAndRequestPermission()
            return
        }

        groupManager.switchToGroup(
            group,
            from: activeGroup,
            using: windowService,
            settings: settings
        )
        activeGroupId = group.id
        saveData()
    }

    /// 创建新窗口组
    func createGroup(name: String, icon: String = "folder") -> WindowGroup {
        let group = WindowGroup(id: UUID(), name: name, icon: icon)
        windowGroups.append(group)
        saveData()
        return group
    }

    /// 删除窗口组
    func deleteGroup(_ group: WindowGroup) {
        windowGroups.removeAll { $0.id == group.id }
        if activeGroupId == group.id {
            activeGroupId = nil
        }
        saveData()
    }

    /// 更新窗口组
    func updateGroup(_ group: WindowGroup) {
        if let index = windowGroups.firstIndex(where: { $0.id == group.id }) {
            windowGroups[index] = group
            saveData()
        }
    }

    /// 添加窗口到组
    func addWindow(_ windowRef: WindowRef, to group: WindowGroup) {
        guard var updatedGroup = windowGroups.first(where: { $0.id == group.id }) else { return }
        if !updatedGroup.windowRefs.contains(windowRef) {
            updatedGroup.windowRefs.append(windowRef)
            updateGroup(updatedGroup)
        }
    }

    /// 从组中移除窗口
    func removeWindow(_ windowRef: WindowRef, from group: WindowGroup) {
        guard var updatedGroup = windowGroups.first(where: { $0.id == group.id }) else { return }
        updatedGroup.windowRefs.removeAll { $0 == windowRef }
        updateGroup(updatedGroup)
    }

    /// 刷新权限状态
    func updatePermissionStatus() {
        hasAccessibilityPermission = AccessibilityService.shared.hasPermission()
    }

    /// 获取当前所有可见窗口
    func getAllWindows() -> [WindowInfo] {
        return windowService.getAllWindows()
    }

    // MARK: - Private Methods

    private func loadData() {
        windowGroups = groupManager.loadGroups()
        settings = groupManager.loadSettings()
        activeGroupId = settings.lastActiveGroupId
    }

    private func saveData() {
        groupManager.saveGroups(windowGroups)
        settings.lastActiveGroupId = activeGroupId
        groupManager.saveSettings(settings)
    }

    /// 启动权限定时检查
    private func startPermissionCheck() {
        // 如果已有权限，不需要定时检查
        guard !hasAccessibilityPermission else { return }

        permissionCheckTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] timer in
            Task { @MainActor in
                guard let self = self else {
                    timer.invalidate()
                    return
                }

                self.updatePermissionStatus()

                // 获得权限后停止检查
                if self.hasAccessibilityPermission {
                    timer.invalidate()
                    self.permissionCheckTimer = nil
                }
            }
        }
    }
}

