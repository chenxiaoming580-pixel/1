//
//  ToastView.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  轻量级 Toast 提示。用于保存/导入导出等操作的结果反馈。
//

import SwiftUI

/// Toast 类型，决定图标与配色。
enum ToastStyle {
    case success, error, info

    var symbol: String {
        switch self {
        case .success: return "checkmark.circle.fill"
        case .error:   return "exclamationmark.triangle.fill"
        case .info:    return "info.circle.fill"
        }
    }
    var color: Color {
        switch self {
        case .success: return Theme.earning
        case .error:   return Theme.accent
        case .info:    return Theme.learning
        }
    }
}

struct ToastView: View {
    let style: ToastStyle
    let message: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: style.symbol)
                .foregroundColor(style.color)
            Text(message)
                .font(.subheadline.weight(.medium))
                .foregroundColor(.primary)
                .lineLimit(2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
        .padding(.horizontal, 24)
    }
}

// MARK: - 便捷修饰符

extension View {
    /// 在视图底部展示一个自动消失的 Toast。
    /// - Parameters:
    ///   - isPresented: 绑定的显隐状态。
    ///   - style: 样式。
    ///   - message: 文案。
    ///   - duration: 自动消失时长（秒）。
    func toast(isPresented: Binding<Bool>,
               style: ToastStyle,
               message: String,
               duration: TimeInterval = 2.0) -> some View {
        ZStack {
            self
            if isPresented.wrappedValue {
                VStack {
                    Spacer()
                    ToastView(style: style, message: message)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .padding(.bottom, 32)
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                                withAnimation { isPresented.wrappedValue = false }
                            }
                        }
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: isPresented.wrappedValue)
            }
        }
    }
}
