//
//  Category.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  固定的四个成长记录类目。按需求不允许用户自定义新增。
//  使用枚举保证类目集合在编译期固定，避免脏数据。
//

import SwiftUI

/// 成长记录的固定类目。
/// - 注意: `rawValue` 会被持久化到 Core Data 的 `categoryRaw` 字段，
///        因此一旦发布，已有的 case 字符串不可随意修改，否则旧数据将无法映射。
enum DiaryCategory: String, CaseIterable, Identifiable, Codable {
    case mindGrowth   // 心智成长（认知、情绪）
    case learning     // 学习进步（技能、读书）
    case earning      // 赚钱实战（项目、收入）
    case milestone    // 里程碑事件（年度/季度大事）

    var id: String { rawValue }

    /// 用于界面展示的中文名称。
    var displayName: String {
        switch self {
        case .mindGrowth: return "心智成长"
        case .learning:   return "学习进步"
        case .earning:    return "赚钱实战"
        case .milestone:  return "里程碑事件"
        }
    }

    /// 子标题/说明文案，帮助用户理解类目范围。
    var subtitle: String {
        switch self {
        case .mindGrowth: return "认知 · 情绪"
        case .learning:   return "技能 · 读书"
        case .earning:    return "项目 · 收入"
        case .milestone:  return "年度 · 季度大事"
        }
    }

    /// SF Symbols 图标名（系统自带矢量图标，无需引入第三方资源）。
    var symbolName: String {
        switch self {
        case .mindGrowth: return "brain.head.profile"
        case .learning:   return "books.vertical.fill"
        case .earning:    return "dollarsign.circle.fill"
        case .milestone:  return "flag.checkered"
        }
    }

    /// 是否包含敏感信息（如收入）。导出时会额外标注，整体备份均做加密。
    var isSensitive: Bool {
        self == .earning
    }

    /// 类目主题色，统一从 Theme 取色，保持视觉一致。
    var tintColor: Color {
        switch self {
        case .mindGrowth: return Theme.mind
        case .learning:   return Theme.learning
        case .earning:    return Theme.earning
        case .milestone:  return Theme.milestone
        }
    }
}
