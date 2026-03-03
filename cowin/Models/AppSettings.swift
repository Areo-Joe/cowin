//
//  AppSettings.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import Foundation

// MARK: - App Settings
/// 应用设置
struct AppSettings: Codable {
    /// 上次激活的窗口组 ID
    var lastActiveGroupId: UUID?

    /// 是否在登录时启动
    var launchAtLogin: Bool = false
}

