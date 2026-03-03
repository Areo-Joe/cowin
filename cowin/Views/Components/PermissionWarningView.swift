//
//  PermissionWarningView.swift
//  cowin
//
//  Created by joe on 2026/3/1.
//

import SwiftUI

// MARK: - Permission Warning View
/// 辅助功能权限警告视图
struct PermissionWarningView: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
                .font(.title2)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("需要辅助功能权限")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Text("Cowin 需要此权限来控制窗口")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button("授权") {
                AccessibilityService.shared.openAccessibilitySettings()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.orange.opacity(0.1))
        )
        .padding(.horizontal, 8)
        .padding(.top, 8)
    }
}

// MARK: - Preview
#Preview {
    PermissionWarningView()
        .frame(width: 280)
}

