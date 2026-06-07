//
//  EntryEditorViewModel.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  新建/编辑单条记录的 ViewModel。同时处理「新建」与「编辑既有记录」两种模式。
//

import Foundation
import CoreData

@MainActor
final class EntryEditorViewModel: ObservableObject {

    @Published var title: String
    @Published var content: String
    @Published var category: DiaryCategory

    private let context: NSManagedObjectContext
    /// 正在编辑的既有记录；为 nil 表示新建。
    private let editingEntry: DiaryEntry?

    /// 是否为编辑模式。
    var isEditing: Bool { editingEntry != nil }

    /// 标题非空才允许保存。
    var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// - Parameters:
    ///   - entry: 传入既有记录则进入编辑模式；nil 为新建。
    ///   - defaultCategory: 新建时的默认类目（通常取当前筛选的类目）。
    init(context: NSManagedObjectContext,
         entry: DiaryEntry? = nil,
         defaultCategory: DiaryCategory = .mindGrowth) {
        self.context = context
        self.editingEntry = entry
        self.title = entry?.title ?? ""
        self.content = entry?.content ?? ""
        self.category = entry?.category ?? defaultCategory
    }

    /// 保存记录。每次保存后即时落盘，满足「数据修改后自动保存」要求。
    /// - Returns: 是否保存成功。
    @discardableResult
    func save() -> Bool {
        guard canSave else { return false }

        let entry = editingEntry ?? DiaryEntry(context: context)
        if editingEntry == nil {
            entry.id = UUID()
        }
        entry.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.content = content
        entry.category = category
        // 编辑既有记录时更新时间戳为「最后修改时间」；新建则为创建时间。
        entry.timestamp = Date()

        do {
            try context.save()
            return true
        } catch {
            assertionFailure("保存记录失败: \(error)")
            return false
        }
    }
}
