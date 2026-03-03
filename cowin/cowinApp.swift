//
//  cowinApp.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import SwiftUI

@main
struct CowinApp: App {
    // MARK: - State
    @StateObject private var appState = AppState()

    // MARK: - App Delegate
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // 设置窗口
        Settings {
            SettingsView()
                .environmentObject(appState)
        }
    }

    init() {
        // AppDelegate 会处理菜单栏图标
    }
}

// MARK: - App Delegate
/// 处理应用生命周期事件和菜单栏
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var appState: AppState?
    private var eventMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 创建 AppState
        appState = AppState()

        // 检查辅助功能权限
        AccessibilityService.shared.checkAndRequestPermission()

        // 设置菜单栏图标
        setupMenuBar()
    }

    func applicationWillTerminate(_ notification: Notification) {
        // 清理事件监听
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }

    // MARK: - Menu Bar Setup

    private func setupMenuBar() {
        // 创建状态栏图标
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "square.on.square", accessibilityDescription: "Cowin")
            button.action = #selector(togglePopover)
            button.target = self
        }

        // 创建 Popover
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 300, height: 400)
        popover?.behavior = .transient  // 点击外部时关闭
        popover?.animates = true

        if let appState = appState {
            popover?.contentViewController = NSHostingController(
                rootView: MenuBarView()
                    .environmentObject(appState)
            )
        }

        // 监听点击外部关闭
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            if let popover = self?.popover, popover.isShown {
                popover.performClose(nil)
            }
        }
    }

    @objc private func togglePopover() {
        guard let popover = popover, let button = statusItem?.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            // 更新内容
            if let appState = appState {
                popover.contentViewController = NSHostingController(
                    rootView: MenuBarView()
                        .environmentObject(appState)
                )
            }
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)

            // 确保 popover 窗口可以接收键盘事件
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
