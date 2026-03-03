//
//  WindowInfo.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import Foundation
import AppKit

// MARK: - Window Info
/// 表示一个窗口的完整信息（运行时）
struct WindowInfo: Identifiable, Hashable {
    /// 窗口 ID (CGWindowID)
    let id: CGWindowID
    
    /// 窗口标题
    let title: String
    
    /// 应用名称
    let appName: String
    
    /// 应用 Bundle ID
    let appBundleId: String
    
    /// 应用进程 ID
    let appPID: pid_t
    
    /// 是否最小化
    var isMinimized: Bool
    
    /// 窗口边界
    var bounds: CGRect
    
    /// 所在屏幕
    var screenIndex: Int
    
    // MARK: - Hashable
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: WindowInfo, rhs: WindowInfo) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Window Ref
/// 窗口引用（运行时匹配）
struct WindowRef: Codable, Hashable, Identifiable {
    var id: CGWindowID { windowId }

    /// 窗口 ID
    let windowId: CGWindowID

    /// 应用 Bundle ID（用于显示）
    let appBundleId: String

    /// 窗口标题（用于显示）
    let windowTitle: String

    /// 显示名称（用于 UI）
    var displayName: String {
        windowTitle.isEmpty ? appBundleId.components(separatedBy: ".").last ?? appBundleId : windowTitle
    }

    // MARK: - Matching

    /// 检查窗口是否匹配此引用
    func matches(_ window: WindowInfo) -> Bool {
        window.id == windowId
    }

    // MARK: - Factory Methods

    /// 从窗口信息创建引用
    static func from(_ window: WindowInfo) -> WindowRef {
        WindowRef(
            windowId: window.id,
            appBundleId: window.appBundleId,
            windowTitle: window.title
        )
    }
}

