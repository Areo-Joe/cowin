//
//  GroupEditorView.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import SwiftUI

// MARK: - Group Editor Mode
enum GroupEditorMode: Identifiable {
    case create
    case edit(WindowGroup)
    
    var id: String {
        switch self {
        case .create: return "create"
        case .edit(let group): return group.id.uuidString
        }
    }
    
    var title: String {
        switch self {
        case .create: return "新建窗口组"
        case .edit: return "编辑窗口组"
        }
    }
}

// MARK: - Group Editor View
struct GroupEditorView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    
    let mode: GroupEditorMode
    
    @State private var name: String = ""
    @State private var selectedIcon: String = "folder"
    @State private var windowRefs: [WindowRef] = []
    @State private var isShowingWindowPicker = false
    
    // 常用图标
    private let availableIcons = [
        "folder", "folder.fill", "doc", "doc.fill",
        "terminal", "chevron.left.forwardslash.chevron.right",
        "globe", "network", "server.rack",
        "hammer", "wrench", "gearshape",
        "book", "book.fill", "graduationcap",
        "music.note", "film", "photo",
        "message", "envelope", "phone"
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题栏
            headerView
            
            Divider()
            
            // 内容
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // 名称输入
                    nameSection
                    
                    // 图标选择
                    iconSection
                    
                    // 窗口列表
                    windowsSection
                }
                .padding()
            }
            
            Divider()
            
            // 操作按钮
            footerView
        }
        .frame(width: 400, height: 500)
        .onAppear(perform: loadInitialData)
        .sheet(isPresented: $isShowingWindowPicker) {
            WindowPickerView(selectedRefs: $windowRefs)
                .environmentObject(appState)
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            Text(mode.title)
                .font(.headline)
            Spacer()
        }
        .padding()
    }
    
    private var nameSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("名称")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            TextField("输入窗口组名称", text: $name)
                .textFieldStyle(.roundedBorder)
        }
    }
    
    private var iconSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("图标")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(36)), count: 8), spacing: 8) {
                ForEach(availableIcons, id: \.self) { icon in
                    Button {
                        selectedIcon = icon
                    } label: {
                        Image(systemName: icon)
                            .font(.system(size: 16))
                            .frame(width: 32, height: 32)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(selectedIcon == icon ? Color.accentColor.opacity(0.2) : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(selectedIcon == icon ? Color.accentColor : Color.clear, lineWidth: 2)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    private var windowsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("窗口")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Spacer()

                Button {
                    isShowingWindowPicker = true
                } label: {
                    Label("添加", systemImage: "plus")
                }
                .buttonStyle(.borderless)
            }

            if windowRefs.isEmpty {
                Text("点击添加按钮选择要包含的窗口")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.secondary.opacity(0.1))
                    .cornerRadius(8)
            } else {
                windowRefsList
            }
        }
    }

    private var windowRefsList: some View {
        // 获取当前所有活动窗口，用于检查哪些 ref 仍然有效
        let currentWindows = appState.getAllWindows()
        let currentWindowIds = Set(currentWindows.map { $0.id })

        return ForEach(windowRefs) { ref in
            WindowRefRowView(ref: ref, isValid: currentWindowIds.contains(ref.windowId)) {
                windowRefs.removeAll { $0.id == ref.id }
            }
        }
    }
    
    private var footerView: some View {
        HStack {
            if case .edit(let group) = mode {
                Button("删除", role: .destructive) {
                    appState.deleteGroup(group)
                    dismiss()
                }
            }
            
            Spacer()
            
            Button("取消") {
                dismiss()
            }
            
            Button("保存") {
                saveGroup()
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .disabled(name.isEmpty)
        }
        .padding()
    }
    
    // MARK: - Methods
    
    private func loadInitialData() {
        if case .edit(let group) = mode {
            name = group.name
            selectedIcon = group.icon
            windowRefs = group.windowRefs
        }
    }
    
    private func saveGroup() {
        switch mode {
        case .create:
            var group = appState.createGroup(name: name, icon: selectedIcon)
            group.windowRefs = windowRefs
            appState.updateGroup(group)
            
        case .edit(var group):
            group.name = name
            group.icon = selectedIcon
            group.windowRefs = windowRefs
            appState.updateGroup(group)
        }
    }
}

// MARK: - Window Ref Row View
struct WindowRefRowView: View {
    let ref: WindowRef
    let isValid: Bool
    let onRemove: () -> Void

    var body: some View {
        HStack {
            Image(systemName: isValid ? "app.fill" : "app.badge.checkmark")
                .foregroundColor(isValid ? .secondary : .orange)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(ref.displayName)
                        .font(.subheadline)
                        .foregroundColor(isValid ? .primary : .secondary)

                    if !isValid {
                        Text("已关闭")
                            .font(.caption2)
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Color.orange)
                            .cornerRadius(3)
                    }
                }

                Text(ref.appBundleId)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(8)
        .background(isValid ? Color.secondary.opacity(0.1) : Color.orange.opacity(0.1))
        .cornerRadius(6)
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(isValid ? Color.clear : Color.orange.opacity(0.3), lineWidth: 1)
        )
    }
}

