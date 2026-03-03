//
//  WindowService.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import Foundation
import AppKit
import CoreGraphics

// MARK: - Window Service
/// 窗口发现和控制服务
final class WindowService {
    // MARK: - Dependencies

    private let accessibility = AccessibilityService.shared

    // MARK: - Window Discovery

    /// 获取所有可见窗口（使用 CGWindowList 获取稳定的窗口 ID，Accessibility API 获取标题）
    func getAllWindows() -> [WindowInfo] {
        guard accessibility.hasPermission() else { return [] }

        var windows: [WindowInfo] = []

        // 1. 使用 CGWindowListCopyWindowInfo 获取所有窗口的真实 ID 和位置
        let options = CGWindowListOption([.optionOnScreenOnly, .excludeDesktopElements])
        guard let windowList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }

        // 构建 PID -> CGWindow 信息的映射
        var pidToCGWindows: [pid_t: [(id: CGWindowID, bounds: CGRect)]] = [:]

        for windowDict in windowList {
            guard let windowId = windowDict[kCGWindowNumber as String] as? CGWindowID,
                  let ownerPID = windowDict[kCGWindowOwnerPID as String] as? pid_t,
                  let layer = windowDict[kCGWindowLayer as String] as? Int,
                  layer == 0 else { // 只要普通窗口层 (layer 0)
                continue
            }

            let boundsDict = windowDict[kCGWindowBounds as String] as? [String: CGFloat] ?? [:]
            let bounds = CGRect(
                x: boundsDict["X"] ?? 0,
                y: boundsDict["Y"] ?? 0,
                width: boundsDict["Width"] ?? 0,
                height: boundsDict["Height"] ?? 0
            )

            // 跳过太小的窗口（可能是辅助窗口）
            guard bounds.width > 50 && bounds.height > 50 else { continue }

            pidToCGWindows[ownerPID, default: []].append((id: windowId, bounds: bounds))
        }

        // 2. 遍历所有 regular 应用
        let runningApps = NSWorkspace.shared.runningApplications

        for app in runningApps {
            guard app.activationPolicy == .regular,
                  let bundleId = app.bundleIdentifier,
                  bundleId != Bundle.main.bundleIdentifier else {
                continue
            }

            let pid = app.processIdentifier
            guard let cgWindows = pidToCGWindows[pid], !cgWindows.isEmpty else {
                continue
            }

            // 3. 使用 Accessibility API 获取窗口标题和状态
            let appElement = accessibility.getApplicationElement(pid: pid)
            let axWindows = accessibility.getWindows(for: appElement)

            // 构建 AXWindow 信息列表（位置、大小、标题）
            var axWindowInfos: [(element: AXUIElement, title: String, position: CGPoint, size: CGSize)] = []
            for axWindow in axWindows {
                let title = accessibility.getWindowTitle(axWindow) ?? ""
                guard !title.isEmpty else { continue }

                let position = accessibility.getWindowPosition(axWindow) ?? .zero
                let size = accessibility.getWindowSize(axWindow) ?? .zero
                axWindowInfos.append((element: axWindow, title: title, position: position, size: size))
            }

            // 4. 通过位置和大小匹配 CGWindow 和 AXWindow
            var usedAXIndices = Set<Int>()

            for cgWindow in cgWindows {
                // 查找位置和大小匹配的 AXWindow
                var bestMatchIndex: Int?
                var bestMatchScore: CGFloat = .infinity

                for (index, axInfo) in axWindowInfos.enumerated() {
                    guard !usedAXIndices.contains(index) else { continue }

                    // 计算位置差异（Y 坐标可能因为菜单栏高度有差异）
                    let positionDiff = abs(axInfo.position.x - cgWindow.bounds.origin.x) +
                                       abs(axInfo.position.y - cgWindow.bounds.origin.y)
                    let sizeDiff = abs(axInfo.size.width - cgWindow.bounds.width) +
                                   abs(axInfo.size.height - cgWindow.bounds.height)
                    let score = positionDiff + sizeDiff

                    // 允许一定误差（位置差 < 10，大小差 < 50）
                    if positionDiff < 10 && sizeDiff < 50 && score < bestMatchScore {
                        bestMatchScore = score
                        bestMatchIndex = index
                    }
                }

                guard let matchIndex = bestMatchIndex else { continue }
                usedAXIndices.insert(matchIndex)

                let axInfo = axWindowInfos[matchIndex]
                let isMinimized = accessibility.isWindowMinimized(axInfo.element)

                // 计算窗口所在屏幕
                let screenIndex = NSScreen.screens.firstIndex { screen in
                    screen.frame.intersects(cgWindow.bounds)
                } ?? 0

                let windowInfo = WindowInfo(
                    id: cgWindow.id,  // 使用真正稳定的 CGWindowID
                    title: axInfo.title,  // 使用 Accessibility API 获取的标题
                    appName: app.localizedName ?? bundleId,
                    appBundleId: bundleId,
                    appPID: pid,
                    isMinimized: isMinimized,
                    bounds: cgWindow.bounds,
                    screenIndex: screenIndex
                )

                windows.append(windowInfo)
            }
        }

        return windows
    }

    /// 获取指定应用的窗口
    func getWindows(for bundleId: String) -> [WindowInfo] {
        // 复用 getAllWindows 的逻辑，过滤指定应用
        return getAllWindows().filter { $0.appBundleId == bundleId }
    }
    
    // MARK: - Window Control
    
    /// 最小化窗口
    func minimizeWindow(_ window: WindowInfo) {
        guard let axWindow = findAXWindow(for: window) else { return }
        _ = accessibility.setWindowMinimized(axWindow, minimized: true)
    }
    
    /// 还原窗口
    func unminimizeWindow(_ window: WindowInfo) {
        guard let axWindow = findAXWindow(for: window) else { return }
        _ = accessibility.setWindowMinimized(axWindow, minimized: false)
    }
    
    /// 激活窗口（置于前台）
    func activateWindow(_ window: WindowInfo) {
        // 先激活应用
        activateApp(pid: window.appPID)
        
        // 然后提升窗口
        guard let axWindow = findAXWindow(for: window) else { return }
        
        // 如果窗口被最小化，先还原
        if accessibility.isWindowMinimized(axWindow) {
            _ = accessibility.setWindowMinimized(axWindow, minimized: false)
        }
        
        // 提升窗口
        _ = accessibility.raiseWindow(axWindow)
    }
    
    /// 激活应用
    func activateApp(pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
        app.activate()
    }

    /// 激活应用（通过 Bundle ID）
    func activateApp(bundleId: String) {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleId).first else {
            return
        }
        app.activate()
    }
    
    /// 隐藏应用
    func hideApp(bundleId: String) {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleId).first else {
            return
        }
        app.hide()
    }
    
    /// 显示应用
    func unhideApp(bundleId: String) {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleId).first else {
            return
        }
        app.unhide()
    }

    // MARK: - Offscreen Window Management

    /// 存储窗口原始位置（用于 moveOffscreen 模式）
    private static var originalPositions: [CGWindowID: CGPoint] = [:]

    /// 将窗口移动到屏幕外
    func moveWindowOffscreen(_ window: WindowInfo) {
        guard let axWindow = findAXWindow(for: window) else { return }

        // 保存原始位置
        if let currentPosition = accessibility.getWindowPosition(axWindow) {
            WindowService.originalPositions[window.id] = currentPosition
        }

        // 移动到屏幕外（左侧 -10000）
        let offscreenPosition = CGPoint(x: -10000, y: window.bounds.origin.y)
        _ = accessibility.setWindowPosition(axWindow, position: offscreenPosition)
    }

    /// 恢复窗口到原始位置
    func restoreWindowPosition(_ window: WindowInfo) {
        guard let axWindow = findAXWindow(for: window),
              let originalPosition = WindowService.originalPositions[window.id] else {
            return
        }

        _ = accessibility.setWindowPosition(axWindow, position: originalPosition)
        WindowService.originalPositions.removeValue(forKey: window.id)
    }

    // MARK: - Private Methods

    private func findAXWindow(for window: WindowInfo) -> AXUIElement? {
        let appElement = accessibility.getApplicationElement(pid: window.appPID)
        let axWindows = accessibility.getWindows(for: appElement)

        // 优先按标题匹配
        if let match = axWindows.first(where: { accessibility.getWindowTitle($0) == window.title }) {
            return match
        }

        // 备选：按标题前缀匹配（处理标题动态变化的情况，如带有 "修改标记" 的编辑器）
        let titlePrefix = String(window.title.prefix(20))
        return axWindows.first { axWindow in
            guard let axTitle = accessibility.getWindowTitle(axWindow) else { return false }
            return axTitle.hasPrefix(titlePrefix)
        }
    }
}

