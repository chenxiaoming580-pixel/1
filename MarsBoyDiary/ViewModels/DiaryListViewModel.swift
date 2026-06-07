//
//  DiaryListViewModel.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  列表页的 ViewModel（MVVM）。负责：拉取、筛选、搜索、删除、清空。
//  视图只读取 @Published 状态并触发意图方法，不直接接触 Core Data。
//

import Foundation
import CoreData
import Combine

@MainActor
final class DiaryListViewModel: ObservableObject {

    // MARK: - 对外状态
    @Published private(set) var entries: [DiaryEntry] = []
    /// 当前选中的类目筛选，nil 表示「全部」。
    @Published var selectedCategory: DiaryCategory? = nil {
        didSet { reload() }
    }
    /// 搜索关键词。
    @Published var searchText: String = "" {
        didSet { reload() }
    }

    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
        reload()
    }

    // MARK: - 读取

    /// 按当前筛选与搜索条件重新加载，时间倒序。
    func reload() {
        let request = DiaryEntry.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]

        var predicates: [NSPredicate] = []
        if let category = selectedCategory {
            predicates.append(NSPredicate(format: "categoryRaw == %@", category.rawValue))
        }
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !keyword.isEmpty {
            // 标题或内容包含关键词（忽略大小写）。
            predicates.append(NSPredicate(format: "title CONTAINS[cd] %@ OR content CONTAINS[cd] %@",
                                          keyword, keyword))
        }
        if !predicates.isEmpty {
            request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
        }

        do {
            entries = try context.fetch(request)
        } catch {
            assertionFailure("加载记录失败: \(error)")
            entries = []
        }
    }

    // MARK: - 删除

    /// 删除单条记录。
    func delete(_ entry: DiaryEntry) {
        context.delete(entry)
        save()
        reload()
    }

    /// 通过列表 onDelete 的索引集删除。
    func delete(at offsets: IndexSet) {
        offsets.map { entries[$0] }.forEach(context.delete)
        save()
        reload()
    }

    /// 清空全部记录（带二次确认在视图层处理）。满足检查清单的「数据清除功能」。
    func deleteAll() {
        let request: NSFetchRequest<NSFetchRequestResult> = NSFetchRequest(entityName: "DiaryEntry")
        let batchDelete = NSBatchDeleteRequest(fetchRequest: request)
        batchDelete.resultType = .resultTypeObjectIDs
        do {
            let result = try context.execute(batchDelete) as? NSBatchDeleteResult
            // 批量删除绕过上下文，需手动把变更合并回 viewContext。
            if let ids = result?.result as? [NSManagedObjectID] {
                NSManagedObjectContext.mergeChanges(fromRemoteContextSave: [NSDeletedObjectsKey: ids],
                                                    into: [context])
            }
        } catch {
            assertionFailure("清空失败: \(error)")
        }
        reload()
    }

    // MARK: - 私有
    private func save() {
        guard context.hasChanges else { return }
        do { try context.save() } catch { assertionFailure("保存失败: \(error)") }
    }
}
