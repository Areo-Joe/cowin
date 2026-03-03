//
//  WindowPickerView.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import SwiftUI

// MARK: - Window Picker View
/// 窗口选择器视图
struct WindowPickerView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    
    @Binding var selectedRefs: [WindowRef]
    
    @State private var windows: [WindowInfo] = []
    @State private var searchText = ""
    @State private var selectedWindows: Set<CGWindowID> = []
    
    var filteredWindows: [WindowInfo] {
        if searchText.isEmpty {
            return windows
        }
        let query = searchText.lowercased()
        return windows.filter {
            $0.title.lowercased().contains(query) ||
            $0.appName.lowercased().contains(query)
        }
    }
    
    // 按应用分组
    var groupedWindows: [String: [WindowInfo]] {
        Dictionary(grouping: filteredWindows) { $0.appName }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // 标题栏
            headerView

            Divider()

            // 搜索栏
            searchBar

            Divider()

            // 窗口列表
            windowList

            Divider()

            // 底部按钮
            footerView
        }
        .frame(width: 450, height: 450)
        .onAppear {
            refreshWindows()
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            Text("选择窗口")
                .font(.headline)
            
            Spacer()
            
            Button {
                refreshWindows()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help("刷新窗口列表")
        }
        .padding()
    }
    
    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            
            TextField("搜索窗口或应用...", text: $searchText)
                .textFieldStyle(.plain)
        }
        .padding(8)
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(8)
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
    
    private var windowList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(groupedWindows.keys.sorted(), id: \.self) { appName in
                    if let appWindows = groupedWindows[appName] {
                        appSection(appName: appName, windows: appWindows)
                    }
                }
            }
            .padding()
        }
    }
    
    private func appSection(appName: String, windows: [WindowInfo]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(appName)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            
            ForEach(windows) { window in
                windowRow(window)
            }
        }
    }
    
    private func windowRow(_ window: WindowInfo) -> some View {
        let isSelected = selectedWindows.contains(window.id)
        
        return Button {
            if isSelected {
                selectedWindows.remove(window.id)
            } else {
                selectedWindows.insert(window.id)
            }
        } label: {
            HStack {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .accentColor : .secondary)
                
                VStack(alignment: .leading) {
                    Text(window.title)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    
                    if window.isMinimized {
                        Text("已最小化")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
                
                Spacer()
            }
            .padding(8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }
    
    private var footerView: some View {
        HStack {
            Text("已选择 \(selectedWindows.count) 个窗口")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
            
            Button("取消") {
                dismiss()
            }
            
            Button("添加") {
                addSelectedWindows()
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .disabled(selectedWindows.isEmpty)
        }
        .padding()
    }
    
    // MARK: - Methods
    
    private func refreshWindows() {
        windows = appState.getAllWindows()
    }
    
    private func addSelectedWindows() {
        for windowId in selectedWindows {
            guard let window = windows.first(where: { $0.id == windowId }) else { continue }

            let ref = WindowRef.from(window)

            if !selectedRefs.contains(ref) {
                selectedRefs.append(ref)
            }
        }
    }
}

