//
//  EntryListView.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  主列表页：时间倒序卡片，支持搜索；右下角悬浮按钮快速新建。
//

import SwiftUI

struct EntryListView: View {
    /// 当前类目筛选；nil 表示「全部」。
    let category: DiaryCategory?

    @Environment(\.managedObjectContext) private var context
    @StateObject private var viewModel: DiaryListViewModel

    @State private var showingEditor = false
    @State private var editingEntry: DiaryEntry? = nil

    // 列表标题
    private var navTitle: String { category?.displayName ?? "全部记录" }

    init(category: DiaryCategory?) {
        self.category = category
        // 用工程提供的共享上下文初始化 VM；预览/测试可注入内存上下文。
        let ctx = PersistenceController.shared.viewContext
        _viewModel = StateObject(wrappedValue: DiaryListViewModel(context: ctx))
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            content

            // 悬浮新建按钮（FloatingActionButton）
            Button {
                editingEntry = nil
                showingEditor = true
            } label: {
                Image(systemName: "plus")
                    .font(.title2.weight(.bold))
                    .foregroundColor(.white)
                    .frame(width: 58, height: 58)
                    .background(Theme.accent, in: Circle())
                    .shadow(color: Theme.accent.opacity(0.4), radius: 10, y: 6)
            }
            .padding(24)
            .accessibilityLabel("新建记录")
        }
        .navigationTitle(navTitle)
        .searchable(text: $viewModel.searchText, prompt: "搜索标题或内容")
        .onAppear {
            // 进入页面时应用类目筛选并刷新（覆盖切换类目的场景）。
            viewModel.selectedCategory = category
        }
        // 导入/清除等外部数据变更后刷新列表。
        .onReceive(NotificationCenter.default.publisher(for: .diaryDataDidChange)) { _ in
            viewModel.reload()
        }
        .sheet(isPresented: $showingEditor, onDismiss: { viewModel.reload() }) {
            EntryEditorView(entry: editingEntry,
                            defaultCategory: category ?? .mindGrowth)
        }
    }

    // MARK: - 列表内容 / 空状态

    @ViewBuilder
    private var content: some View {
        if viewModel.entries.isEmpty {
            emptyState
        } else {
            List {
                ForEach(viewModel.entries) { entry in
                    Button {
                        editingEntry = entry
                        showingEditor = true
                    } label: {
                        EntryRow(entry: entry)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.appSurface)
                }
                .onDelete(perform: viewModel.delete(at:))
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.appBackground)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundColor(Theme.accent)
            Text("还没有记录")
                .font(.headline)
            Text("点击右下角的 + 写下你的第一条成长记录")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.appBackground)
    }
}

// MARK: - 单行卡片

struct EntryRow: View {
    @ObservedObject var entry: DiaryEntry

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                CategoryBadge(category: entry.category)
                Spacer()
                Text(Self.dateFormatter.string(from: entry.timestamp))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Text(entry.title)
                .font(.headline)
                .lineLimit(1)
            if !entry.content.isEmpty {
                Text(entry.content)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 6)
    }
}
