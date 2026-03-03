//
//  LaunchAtLoginManager.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import Foundation
import ServiceManagement

// MARK: - Launch At Login Manager
/// 管理应用的登录启动功能
final class LaunchAtLoginManager {
    // MARK: - Singleton
    
    static let shared = LaunchAtLoginManager()
    
    private init() {}
    
    // MARK: - Properties
    
    /// 检查是否已设置为登录启动
    var isEnabled: Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        } else {
            // macOS 12 及更早版本使用旧 API
            return SMLoginItemGetRequiresAuthorization()
        }
    }
    
    // MARK: - Public Methods
    
    /// 设置登录启动状态
    /// - Parameter enabled: 是否启用
    /// - Returns: 是否设置成功
    @discardableResult
    func setEnabled(_ enabled: Bool) -> Bool {
        if #available(macOS 13.0, *) {
            return setEnabledModern(enabled)
        } else {
            return setEnabledLegacy(enabled)
        }
    }
    
    // MARK: - Private Methods
    
    @available(macOS 13.0, *)
    private func setEnabledModern(_ enabled: Bool) -> Bool {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return true
        } catch {
            print("Failed to \(enabled ? "enable" : "disable") launch at login: \(error)")
            return false
        }
    }
    
    private func setEnabledLegacy(_ enabled: Bool) -> Bool {
        // 对于旧版本 macOS，使用 SMLoginItemSetEnabled
        // 注意：这需要一个 helper app 的方式，这里简化处理
        guard let bundleId = Bundle.main.bundleIdentifier else {
            return false
        }
        
        return SMLoginItemSetEnabled(bundleId as CFString, enabled)
    }
}

// MARK: - SMLoginItemGetRequiresAuthorization for older macOS
/// 检查登录项状态（旧版 API 兼容）
private func SMLoginItemGetRequiresAuthorization() -> Bool {
    // 简化实现：检查 LaunchAgents 目录
    guard let bundleId = Bundle.main.bundleIdentifier else {
        return false
    }
    
    let launchAgentPath = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/LaunchAgents/\(bundleId).plist")
    
    return FileManager.default.fileExists(atPath: launchAgentPath.path)
}

