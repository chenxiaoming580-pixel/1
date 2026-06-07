//
//  Theme.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  统一的视觉规范：极简、扁平化，深灰底 + 火星橙强调色。
//  所有颜色都通过语义化入口提供，便于深色模式适配与后续调整。
//

import SwiftUI

enum Theme {

    /// 火星橙强调色 #EF4444（设计稿指定）。
    static let accent = Color(hex: 0xEF4444)

    // MARK: - 类目配色（在火星橙基础上做区分，整体保持克制）
    static let mind     = Color(hex: 0x8B5CF6) // 紫
    static let learning = Color(hex: 0x3B82F6) // 蓝
    static let earning  = Color(hex: 0x10B981) // 绿
    static let milestone = accent              // 橙（里程碑用强调色突出）

    // MARK: - 间距与圆角
    static let cornerRadius: CGFloat = 14
    static let cardPadding: CGFloat = 16
}

extension Color {
    /// 通过 0xRRGGBB 十六进制创建颜色。
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    /// 跟随系统的分组背景色，自动适配深色模式。
    static let appBackground = Color(.systemGroupedBackground)
    /// 卡片表面色，自动适配深色模式。
    static let appSurface = Color(.secondarySystemGroupedBackground)
}
