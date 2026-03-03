//
//  WindowGroup.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import Foundation

// MARK: - Window Group
/// 窗口组，代表一个项目或工作上下文
struct WindowGroup: Identifiable, Codable, Hashable {
    /// 唯一标识符
    let id: UUID

    /// 组名称
    var name: String

    /// 图标（SF Symbol 名称）
    var icon: String

    /// 组内的窗口引用列表
    var windowRefs: [WindowRef]

    /// 创建时间
    let createdAt: Date

    /// 最后使用时间
    var lastUsedAt: Date

    // MARK: - Initialization

    init(
        id: UUID = UUID(),
        name: String,
        icon: String = "folder",
        windowRefs: [WindowRef] = []
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.windowRefs = windowRefs
        self.createdAt = Date()
        self.lastUsedAt = Date()
    }

    // MARK: - Hashable

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: WindowGroup, rhs: WindowGroup) -> Bool {
        lhs.id == rhs.id
    }
}

