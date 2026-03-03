//
//  AccessibilityService.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import Foundation
import AppKit
import ApplicationServices

// MARK: - Accessibility Service
/// 管理辅助功能权限和底层 AX API 调用
final class AccessibilityService {
    // MARK: - Singleton
    
    static let shared = AccessibilityService()
    
    private init() {}
    
    // MARK: - Permission Check
    
    /// 检查是否有辅助功能权限（不触发弹窗）
    func hasPermission() -> Bool {
        return AXIsProcessTrusted()
    }
    
    /// 检查权限，如果没有则请求（会触发系统弹窗）
    func checkAndRequestPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }
    
    /// 打开系统偏好设置的辅助功能页面
    func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
    
    // MARK: - AXUIElement Operations
    
    /// 获取应用的 AXUIElement
    func getApplicationElement(pid: pid_t) -> AXUIElement {
        return AXUIElementCreateApplication(pid)
    }
    
    /// 获取系统级 AXUIElement
    func getSystemWideElement() -> AXUIElement {
        return AXUIElementCreateSystemWide()
    }
    
    /// 获取属性值
    func getAttribute<T>(_ element: AXUIElement, attribute: String) -> T? {
        var value: AnyObject?
        let result = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        guard result == .success else { return nil }
        return value as? T
    }
    
    /// 设置属性值
    func setAttribute(_ element: AXUIElement, attribute: String, value: AnyObject) -> Bool {
        let result = AXUIElementSetAttributeValue(element, attribute as CFString, value)
        return result == .success
    }
    
    /// 执行动作
    func performAction(_ element: AXUIElement, action: String) -> Bool {
        let result = AXUIElementPerformAction(element, action as CFString)
        return result == .success
    }
    
    /// 检查属性是否可设置
    func isAttributeSettable(_ element: AXUIElement, attribute: String) -> Bool {
        var settable: DarwinBoolean = false
        let result = AXUIElementIsAttributeSettable(element, attribute as CFString, &settable)
        return result == .success && settable.boolValue
    }
    
    // MARK: - Window Operations
    
    /// 获取应用的所有窗口
    func getWindows(for app: AXUIElement) -> [AXUIElement] {
        guard let windows: CFArray = getAttribute(app, attribute: kAXWindowsAttribute) else {
            return []
        }
        return (0..<CFArrayGetCount(windows)).compactMap { index in
            let ptr = CFArrayGetValueAtIndex(windows, index)
            return ptr.map { unsafeBitCast($0, to: AXUIElement.self) }
        }
    }
    
    /// 获取窗口标题
    func getWindowTitle(_ window: AXUIElement) -> String? {
        return getAttribute(window, attribute: kAXTitleAttribute)
    }
    
    /// 获取窗口是否最小化
    func isWindowMinimized(_ window: AXUIElement) -> Bool {
        let minimized: Bool? = getAttribute(window, attribute: kAXMinimizedAttribute)
        return minimized ?? false
    }
    
    /// 设置窗口最小化状态
    func setWindowMinimized(_ window: AXUIElement, minimized: Bool) -> Bool {
        return setAttribute(window, attribute: kAXMinimizedAttribute, value: minimized as AnyObject)
    }
    
    /// 激活窗口（置于前台）
    func raiseWindow(_ window: AXUIElement) -> Bool {
        return performAction(window, action: kAXRaiseAction)
    }
    
    /// 获取窗口位置
    func getWindowPosition(_ window: AXUIElement) -> CGPoint? {
        guard let value: AXValue = getAttribute(window, attribute: kAXPositionAttribute) else {
            return nil
        }
        var point = CGPoint.zero
        guard AXValueGetValue(value, .cgPoint, &point) else { return nil }
        return point
    }
    
    /// 获取窗口大小
    func getWindowSize(_ window: AXUIElement) -> CGSize? {
        guard let value: AXValue = getAttribute(window, attribute: kAXSizeAttribute) else {
            return nil
        }
        var size = CGSize.zero
        guard AXValueGetValue(value, .cgSize, &size) else { return nil }
        return size
    }
    
    /// 设置窗口位置
    func setWindowPosition(_ window: AXUIElement, position: CGPoint) -> Bool {
        var point = position
        guard let value = AXValueCreate(.cgPoint, &point) else { return false }
        return setAttribute(window, attribute: kAXPositionAttribute, value: value)
    }
    
    /// 设置窗口大小
    func setWindowSize(_ window: AXUIElement, size: CGSize) -> Bool {
        var windowSize = size
        guard let value = AXValueCreate(.cgSize, &windowSize) else { return false }
        return setAttribute(window, attribute: kAXSizeAttribute, value: value)
    }
}

