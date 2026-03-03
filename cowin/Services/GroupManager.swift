//
//  GroupManager.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import Foundation

// MARK: - Group Manager
/// 管理窗口组的持久化和切换逻辑
final class GroupManager {
    // MARK: - Storage Keys
    
    private enum StorageKey {
        static let windowGroups = "cowin.windowGroups"
        static let appSettings = "cowin.appSettings"
    }
    
    // MARK: - Properties
    
    private let defaults = UserDefaults.standard
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    
    // MARK: - Persistence
    
    /// 加载窗口组
    func loadGroups() -> [WindowGroup] {
        guard let data = defaults.data(forKey: StorageKey.windowGroups),
              let groups = try? decoder.decode([WindowGroup].self, from: data) else {
            return []
        }
        return groups
    }
    
    /// 保存窗口组
    func saveGroups(_ groups: [WindowGroup]) {
        guard let data = try? encoder.encode(groups) else { return }
        defaults.set(data, forKey: StorageKey.windowGroups)
    }
    
    /// 加载设置
    func loadSettings() -> AppSettings {
        guard let data = defaults.data(forKey: StorageKey.appSettings),
              let settings = try? decoder.decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        return settings
    }
    
    /// 保存设置
    func saveSettings(_ settings: AppSettings) {
        guard let data = try? encoder.encode(settings) else { return }
        defaults.set(data, forKey: StorageKey.appSettings)
    }
    
    // MARK: - Group Switching

    /// 切换窗口组 - 将组内窗口推到最前面
    /// - Parameters:
    ///   - targetGroup: 目标组
    ///   - currentGroup: 当前组（未使用，保留接口兼容）
    ///   - windowService: 窗口服务
    ///   - settings: 应用设置
    func switchToGroup(
        _ targetGroup: WindowGroup,
        from currentGroup: WindowGroup?,
        using windowService: WindowService,
        settings: AppSettings
    ) {
        // 获取当前所有窗口
        let allWindows = windowService.getAllWindows()

        // 将目标组的窗口推到最前面
        bringGroupWindowsToFront(
            targetGroup,
            allWindows: allWindows,
            using: windowService
        )
    }

    // MARK: - Private Methods

    /// 将组内窗口推到最前面（不隐藏其他窗口）
    private func bringGroupWindowsToFront(
        _ group: WindowGroup,
        allWindows: [WindowInfo],
        using windowService: WindowService
    ) {
        // 收集所有匹配的窗口
        var windowsToActivate: [WindowInfo] = []

        for windowRef in group.windowRefs {
            let matchingWindows = allWindows.filter { windowRef.matches($0) }
            windowsToActivate.append(contentsOf: matchingWindows)
        }

        // 如果窗口被最小化，先还原
        for window in windowsToActivate {
            if window.isMinimized {
                windowService.unminimizeWindow(window)
            }
        }

        // 激活所有窗口（按顺序，最后一个会在最前面）
        // 反向遍历，这样第一个窗口最后激活，显示在最前
        for window in windowsToActivate.reversed() {
            windowService.activateWindow(window)
        }

        // 确保第一个窗口在最前并获得焦点
        if let firstWindow = windowsToActivate.first {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                windowService.activateWindow(firstWindow)
            }
        }
    }

    // MARK: - Window Matching
    
    /// 查找匹配引用的窗口
    func findWindows(
        matching ref: WindowRef,
        in windows: [WindowInfo]
    ) -> [WindowInfo] {
        return windows.filter { ref.matches($0) }
    }
}

