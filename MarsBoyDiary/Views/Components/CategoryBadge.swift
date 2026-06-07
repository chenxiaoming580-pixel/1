//
//  CategoryBadge.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  类目标签小组件，列表与详情复用。
//

import SwiftUI

struct CategoryBadge: View {
    let category: DiaryCategory
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: category.symbolName)
                .font(.caption2)
            if !compact {
                Text(category.displayName)
                    .font(.caption.weight(.semibold))
            }
        }
        .foregroundColor(category.tintColor)
        .padding(.horizontal, compact ? 6 : 10)
        .padding(.vertical, 5)
        .background(category.tintColor.opacity(0.15), in: Capsule())
    }
}
