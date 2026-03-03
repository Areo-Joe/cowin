#!/usr/bin/env swift
//
//  cowin-cli
//  Cowin 命令行工具
//

import Foundation

// MARK: - CLI

let version = "1.0.0"

func printUsage() {
    print("""
    Cowin CLI v\(version)

    窗口组操作:
      cowin list                      列出所有窗口组
      cowin create <组名>             创建空窗口组
      cowin delete <组名>             删除窗口组
      cowin rename <旧名> <新名>      重命名窗口组
      cowin switch <组名>             切换到指定窗口组

    窗口操作:
      cowin windows                   列出当前所有活动窗口（带 ID）
      cowin show <组名>               显示组内窗口列表
      cowin add <组名> <窗口ID...>    添加窗口到组（ID 从 cowin windows 获取）
      cowin add-all <组名>            添加所有当前窗口到组
      cowin remove <组名> <窗口ID...> 从组中移除窗口

    其他:
      cowin reset                     删除所有窗口组
      cowin help                      显示此帮助信息
      cowin version                   显示版本信息

    示例:
      cowin windows                   # 查看当前窗口列表及 ID
      cowin create "开发"             # 创建空组
      cowin add "开发" 12345 23456    # 添加指定 ID 的窗口到组
      cowin switch "开发"             # 切换到组
    """)
}

func printVersion() {
    print("cowin v\(version)")
}

// MARK: - Communication

func openURL(_ urlString: String) {
    let task = Process()
    task.launchPath = "/usr/bin/open"
    task.arguments = ["-g", urlString]
    task.launch()
    task.waitUntilExit()
}

func sendCommand(_ command: String, waitForResponse: String? = nil) -> String? {
    var result: String?
    var received = false

    let center = DistributedNotificationCenter.default()
    var observer: NSObjectProtocol?

    if let responseName = waitForResponse {
        observer = center.addObserver(
            forName: NSNotification.Name(responseName),
            object: nil,
            queue: nil
        ) { notification in
            result = notification.object as? String
            received = true
        }
    }

    openURL(command)

    if waitForResponse != nil {
        // 使用 RunLoop 等待响应，而不是 semaphore
        let deadline = Date(timeIntervalSinceNow: 3)
        while !received && Date() < deadline {
            RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.1))
        }

        if let observer = observer {
            center.removeObserver(observer)
        }

        if !received {
            print("错误: 无法连接到 Cowin 应用，请确保应用正在运行")
            exit(1)
        }
    }

    return result
}

// MARK: - Group Commands

func listGroups() {
    let result = sendCommand("cowin://list", waitForResponse: "com.joe.cowin.response")
    if let result = result {
        if result.isEmpty || result == "[]" {
            print("(没有窗口组)")
        } else {
            print("窗口组列表:")
            for line in result.components(separatedBy: "\n") where !line.isEmpty {
                print("  \(line)")
            }
        }
    }
}

func createGroup(_ name: String) {
    let encoded = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name
    let result = sendCommand("cowin://create/\(encoded)", waitForResponse: "com.joe.cowin.response")
    if let result = result, result == "ok" {
        print("✓ 已创建窗口组: \(name)")
    } else {
        print("✗ 创建失败: \(result ?? "未知错误")")
    }
}

func deleteGroup(_ name: String) {
    let encoded = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name
    let result = sendCommand("cowin://delete/\(encoded)", waitForResponse: "com.joe.cowin.response")
    if let result = result, result == "ok" {
        print("✓ 已删除窗口组: \(name)")
    } else {
        print("✗ 删除失败: \(result ?? "未知错误")")
    }
}

func renameGroup(_ oldName: String, to newName: String) {
    let oldEncoded = oldName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? oldName
    let newEncoded = newName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? newName
    let result = sendCommand("cowin://rename/\(oldEncoded)/\(newEncoded)", waitForResponse: "com.joe.cowin.response")
    if let result = result, result == "ok" {
        print("✓ 已重命名: \(oldName) -> \(newName)")
    } else {
        print("✗ 重命名失败: \(result ?? "未知错误")")
    }
}

func switchGroup(_ name: String) {
    let encoded = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name
    _ = sendCommand("cowin://switch/\(encoded)", waitForResponse: "com.joe.cowin.response")
    print("✓ 已切换到窗口组: \(name)")
}

func resetGroups() {
    let result = sendCommand("cowin://reset", waitForResponse: "com.joe.cowin.response")
    if let result = result, result == "ok" {
        print("✓ 已删除所有窗口组")
    } else {
        print("✗ 重置失败: \(result ?? "未知错误")")
    }
}

// MARK: - Window Commands

func listWindows() {
    let result = sendCommand("cowin://windows", waitForResponse: "com.joe.cowin.response")
    if let result = result {
        if result.isEmpty || result == "[]" {
            print("(没有活动窗口)")
        } else {
            print("当前活动窗口:")
            for line in result.components(separatedBy: "\n") where !line.isEmpty {
                print("  \(line)")
            }
        }
    }
}

func showGroup(_ name: String) {
    let encoded = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name
    let result = sendCommand("cowin://show/\(encoded)", waitForResponse: "com.joe.cowin.response")
    if let result = result {
        if result.isEmpty || result == "[]" {
            print("窗口组 \"\(name)\" 中没有窗口")
        } else if result.hasPrefix("error:") {
            print("✗ \(result.dropFirst(6))")
        } else {
            print("窗口组 \"\(name)\" 的窗口:")
            for line in result.components(separatedBy: "\n") where !line.isEmpty {
                print("  \(line)")
            }
        }
    }
}

func addWindows(_ groupName: String, windowIds: [UInt32]) {
    let encoded = groupName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? groupName
    let ids = windowIds.map(String.init).joined(separator: ",")
    let result = sendCommand("cowin://add/\(encoded)/\(ids)", waitForResponse: "com.joe.cowin.response")
    if let result = result, result == "ok" {
        print("✓ 已添加 \(windowIds.count) 个窗口到 \"\(groupName)\"")
    } else {
        print("✗ 添加失败: \(result ?? "未知错误")")
    }
}

func addAllWindows(_ groupName: String) {
    let encoded = groupName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? groupName
    let result = sendCommand("cowin://add-all/\(encoded)", waitForResponse: "com.joe.cowin.response")
    if let result = result {
        if result == "ok" || result.hasPrefix("ok:") {
            let count = result.hasPrefix("ok:") ? result.dropFirst(3) : "所有"
            print("✓ 已添加 \(count) 个窗口到 \"\(groupName)\"")
        } else {
            print("✗ 添加失败: \(result)")
        }
    }
}

func removeWindows(_ groupName: String, windowIds: [UInt32]) {
    let encoded = groupName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? groupName
    let ids = windowIds.map(String.init).joined(separator: ",")
    let result = sendCommand("cowin://remove/\(encoded)/\(ids)", waitForResponse: "com.joe.cowin.response")
    if let result = result, result == "ok" {
        print("✓ 已从 \"\(groupName)\" 移除 \(windowIds.count) 个窗口")
    } else {
        print("✗ 移除失败: \(result ?? "未知错误")")
    }
}

// MARK: - Main

func main() {
    let args = Array(CommandLine.arguments.dropFirst())

    guard let command = args.first else {
        printUsage()
        return
    }

    switch command {
    // 窗口组操作
    case "list":
        listGroups()

    case "create":
        guard args.count > 1 else {
            print("错误: 请指定窗口组名称")
            print("用法: cowin create <组名>")
            exit(1)
        }
        createGroup(args.dropFirst().joined(separator: " "))

    case "delete":
        guard args.count > 1 else {
            print("错误: 请指定窗口组名称")
            print("用法: cowin delete <组名>")
            exit(1)
        }
        deleteGroup(args.dropFirst().joined(separator: " "))

    case "rename":
        guard args.count >= 3 else {
            print("错误: 请指定旧名称和新名称")
            print("用法: cowin rename <旧名> <新名>")
            exit(1)
        }
        renameGroup(args[1], to: args.dropFirst(2).joined(separator: " "))

    case "switch":
        guard args.count > 1 else {
            print("错误: 请指定窗口组名称")
            print("用法: cowin switch <组名>")
            exit(1)
        }
        switchGroup(args.dropFirst().joined(separator: " "))

    // 窗口操作
    case "windows":
        listWindows()

    case "show":
        guard args.count > 1 else {
            print("错误: 请指定窗口组名称")
            print("用法: cowin show <组名>")
            exit(1)
        }
        showGroup(args.dropFirst().joined(separator: " "))

    case "add":
        guard args.count >= 3 else {
            print("错误: 请指定窗口组名称和窗口 ID")
            print("用法: cowin add <组名> <窗口ID...>")
            exit(1)
        }
        let groupName = args[1]
        let ids = args.dropFirst(2).compactMap { UInt32($0) }
        if ids.isEmpty {
            print("错误: 请指定有效的窗口 ID")
            exit(1)
        }
        addWindows(groupName, windowIds: ids)

    case "add-all":
        guard args.count > 1 else {
            print("错误: 请指定窗口组名称")
            print("用法: cowin add-all <组名>")
            exit(1)
        }
        addAllWindows(args.dropFirst().joined(separator: " "))

    case "remove":
        guard args.count >= 3 else {
            print("错误: 请指定窗口组名称和窗口 ID")
            print("用法: cowin remove <组名> <窗口ID...>")
            exit(1)
        }
        let groupName = args[1]
        let ids = args.dropFirst(2).compactMap { UInt32($0) }
        if ids.isEmpty {
            print("错误: 请指定有效的窗口 ID")
            exit(1)
        }
        removeWindows(groupName, windowIds: ids)

    // 其他
    case "reset":
        resetGroups()

    case "help", "-h", "--help":
        printUsage()

    case "version", "-v", "--version":
        printVersion()

    default:
        print("未知命令: \(command)")
        printUsage()
        exit(1)
    }
}

main()
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))

