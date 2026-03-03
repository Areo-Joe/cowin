//
//  MenuBarButton.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import SwiftUI

// MARK: - Menu Bar Button
/// Menu Bar 中的按钮样式
struct MenuBarButton: View {
    let title: String
    let icon: String
    var shortcut: String? = nil
    let action: () -> Void
    
    @State private var isHovering = false
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .frame(width: 20)
                
                Text(title)
                
                Spacer()
                
                if let shortcut = shortcut {
                    Text(shortcut)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isHovering ? Color.primary.opacity(0.05) : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}

// MARK: - Preview
#Preview {
    VStack(alignment: .leading, spacing: 4) {
        MenuBarButton(
            title: "新建窗口组...",
            icon: "plus.circle"
        ) {}

        MenuBarButton(
            title: "设置...",
            icon: "gear"
        ) {}

        MenuBarButton(
            title: "退出 Cowin",
            icon: "power"
        ) {}
    }
    .frame(width: 280)
    .padding()
}

