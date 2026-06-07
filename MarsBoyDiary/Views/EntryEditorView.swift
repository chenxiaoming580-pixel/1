//
//  EntryEditorView.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  新建/编辑记录界面。大输入框、类目选择，顶部保存按钮即时落盘。
//  内容支持 Markdown：编辑时为纯文本，详情/预览处使用系统 Markdown 渲染。
//

import SwiftUI

struct EntryEditorView: View {
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel: EntryEditorViewModel
    @State private var showSavedToast = false

    init(entry: DiaryEntry?, defaultCategory: DiaryCategory) {
        let ctx = PersistenceController.shared.viewContext
        _viewModel = StateObject(wrappedValue: EntryEditorViewModel(
            context: ctx, entry: entry, defaultCategory: defaultCategory))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("类目") {
                    Picker("类目", selection: $viewModel.category) {
                        ForEach(DiaryCategory.allCases) { c in
                            Label(c.displayName, systemImage: c.symbolName).tag(c)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section("标题") {
                    TextField("一句话概括这条记录", text: $viewModel.title)
                        .font(.body)
                }

                Section {
                    // 大输入框，支持多行与 Markdown 语法书写。
                    TextEditor(text: $viewModel.content)
                        .frame(minHeight: 220)
                        .overlay(alignment: .topLeading) {
                            if viewModel.content.isEmpty {
                                Text("记录今天的认知、收获或里程碑…\n支持 Markdown：# 标题、- 列表、**加粗**")
                                    .foregroundColor(.secondary)
                                    .padding(.top, 8)
                                    .allowsHitTesting(false)
                            }
                        }
                } header: {
                    Text("内容（支持 Markdown）")
                }
            }
            .navigationTitle(viewModel.isEditing ? "编辑记录" : "新建记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if viewModel.save() {
                            showSavedToast = true
                            // 略作停留让用户看到 Toast，再关闭。
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { dismiss() }
                        }
                    }
                    .disabled(!viewModel.canSave)
                    .fontWeight(.semibold)
                }
            }
            .toast(isPresented: $showSavedToast, style: .success, message: "已保存")
        }
    }
}
