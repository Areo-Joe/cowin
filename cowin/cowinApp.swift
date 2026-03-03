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

        // 注册 URL 处理
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    // MARK: - URL Handling

    @objc private func handleURLEvent(_ event: NSAppleEventDescriptor, withReplyEvent replyEvent: NSAppleEventDescriptor) {
        guard let urlString = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue,
              let url = URL(string: urlString),
              url.scheme == "cowin" else {
            return
        }

        let command = url.host ?? ""
        let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))

        // 在主线程上执行
        Task { @MainActor in
            self.handleCommand(command: command, path: path)
        }
    }

    @MainActor
    private func handleCommand(command: String, path: String) {
        guard let appState = appState else {
            sendResponse("error:应用未初始化")
            return
        }

        let pathParts = path.split(separator: "/").map { String($0).removingPercentEncoding ?? String($0) }

        switch command {
        // 窗口组操作
        case "list":
            let result = appState.windowGroups.enumerated().map { "\($0.offset + 1). \($0.element.name)" }
            sendResponse(result.joined(separator: "\n"))

        case "create":
            guard let name = pathParts.first, !name.isEmpty else {
                sendResponse("error:缺少组名")
                return
            }
            let newGroup = WindowGroup(name: name, icon: "folder", windowRefs: [])
            appState.windowGroups.append(newGroup)
            sendResponse("ok")

        case "delete":
            guard let name = pathParts.first, !name.isEmpty else {
                sendResponse("error:缺少组名")
                return
            }
            if let index = appState.windowGroups.firstIndex(where: { $0.name == name }) {
                appState.windowGroups.remove(at: index)
                sendResponse("ok")
            } else {
                sendResponse("error:窗口组不存在")
            }

        case "rename":
            guard pathParts.count >= 2 else {
                sendResponse("error:缺少参数")
                return
            }
            let oldName = pathParts[0]
            let newName = pathParts[1]
            if let index = appState.windowGroups.firstIndex(where: { $0.name == oldName }) {
                appState.windowGroups[index].name = newName
                sendResponse("ok")
            } else {
                sendResponse("error:窗口组不存在")
            }

        case "switch":
            guard let name = pathParts.first, !name.isEmpty else {
                sendResponse("error:缺少组名")
                return
            }
            if let group = appState.windowGroups.first(where: { $0.name == name }) {
                appState.switchToGroup(group)
                sendResponse("ok")
            } else {
                sendResponse("error:窗口组不存在")
            }

        // 窗口操作
        case "windows":
            let windows = appState.getAllWindows()
            // 显示格式: ID [应用名] 标题
            let result = windows.map { "\($0.id)  [\($0.appName)] \($0.title)" }
            sendResponse(result.joined(separator: "\n"))

        case "show":
            guard let name = pathParts.first, !name.isEmpty else {
                sendResponse("error:缺少组名")
                return
            }
            guard let group = appState.windowGroups.first(where: { $0.name == name }) else {
                sendResponse("error:窗口组不存在")
                return
            }
            // 显示格式: ID [应用] 标题
            let result = group.windowRefs.map { "\($0.windowId)  [\($0.appBundleId)] \($0.windowTitle)" }
            sendResponse(result.joined(separator: "\n"))

        case "add":
            guard pathParts.count >= 2 else {
                sendResponse("error:缺少参数")
                return
            }
            let name = pathParts[0]
            let idsStr = pathParts[1]
            let ids = idsStr.split(separator: ",").compactMap { UInt32($0) }

            guard let index = appState.windowGroups.firstIndex(where: { $0.name == name }) else {
                sendResponse("error:窗口组不存在")
                return
            }

            let allWindows = appState.getAllWindows()
            var addedCount = 0
            for id in ids {
                if let window = allWindows.first(where: { $0.id == id }) {
                    let ref = WindowRef.from(window)
                    if !appState.windowGroups[index].windowRefs.contains(ref) {
                        appState.windowGroups[index].windowRefs.append(ref)
                        addedCount += 1
                    }
                }
            }
            sendResponse("ok")

        case "add-all":
            guard let name = pathParts.first, !name.isEmpty else {
                sendResponse("error:缺少组名")
                return
            }
            guard let index = appState.windowGroups.firstIndex(where: { $0.name == name }) else {
                sendResponse("error:窗口组不存在")
                return
            }

            let allWindows = appState.getAllWindows()
            var addedCount = 0
            for window in allWindows {
                let ref = WindowRef.from(window)
                if !appState.windowGroups[index].windowRefs.contains(ref) {
                    appState.windowGroups[index].windowRefs.append(ref)
                    addedCount += 1
                }
            }
            sendResponse("ok:\(addedCount)")

        case "remove":
            guard pathParts.count >= 2 else {
                sendResponse("error:缺少参数")
                return
            }
            let name = pathParts[0]
            let idsStr = pathParts[1]
            let ids = Set(idsStr.split(separator: ",").compactMap { UInt32($0) })

            guard let groupIndex = appState.windowGroups.firstIndex(where: { $0.name == name }) else {
                sendResponse("error:窗口组不存在")
                return
            }

            // 移除匹配 ID 的窗口
            appState.windowGroups[groupIndex].windowRefs.removeAll { ids.contains($0.windowId) }
            sendResponse("ok")

        case "reset":
            appState.windowGroups.removeAll()
            sendResponse("ok")

        default:
            sendResponse("error:未知命令")
        }
    }

    private func sendResponse(_ message: String) {
        DistributedNotificationCenter.default().postNotificationName(
            NSNotification.Name("com.joe.cowin.response"),
            object: message,
            userInfo: nil,
            deliverImmediately: true
        )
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
