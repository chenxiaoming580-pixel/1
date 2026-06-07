//
//  ContentView.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  根视图：采用 NavigationSplitView 实现「侧边抽屉切换类目 + 主列表」结构。
//  在 iPhone 上自动折叠为可滑出的抽屉，在 iPad 上为常驻侧栏。
//

import SwiftUI

struct ContentView: View {
    @Environment(\.managedObjectContext) private var context

    /// 侧栏当前选择，nil 代表「全部」。使用可选枚举包裹以便表达「全部」项。
    @State private var sidebarSelection: SidebarItem? = .all

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $sidebarSelection)
        } detail: {
            switch sidebarSelection {
            case .settings?:
                SettingsView()
            default:
                // 用选择项的 id 作为 key，切换类目时重建列表 VM，保证状态干净。
                EntryListView(category: sidebarSelection?.category)
                    .id(sidebarSelection)
            }
        }
        .tint(Theme.accent)
    }
}

/// 侧栏条目：全部 / 各类目 / 设置。
enum SidebarItem: Hashable {
    case all
    case category(DiaryCategory)
    case settings

    /// 映射到列表筛选用的类目；全部与设置为 nil。
    var category: DiaryCategory? {
        if case let .category(c) = self { return c }
        return nil
    }
}

// MARK: - 侧栏

struct SidebarView: View {
    @Binding var selection: SidebarItem?

    var body: some View {
        List(selection: $selection) {
            Section {
                Label("全部记录", systemImage: "tray.full.fill")
                    .tag(SidebarItem.all)
            }

            Section("成长类目") {
                ForEach(DiaryCategory.allCases) { category in
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(category.displayName)
                            Text(category.subtitle)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    } icon: {
                        Image(systemName: category.symbolName)
                            .foregroundColor(category.tintColor)
                    }
                    .tag(SidebarItem.category(category))
                }
            }

            Section {
                Label("设置与备份", systemImage: "gearshape.fill")
                    .tag(SidebarItem.settings)
            }
        }
        .navigationTitle("火星boy成长日记")
        .listStyle(.sidebar)
    }
}
