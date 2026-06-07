//
//  DiaryEntry.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  Core Data 实体的 NSManagedObject 子类（手写，配合编程式数据模型）。
//  采用编程式模型（见 PersistenceController）而非 .xcdatamodeld，
//  以避免在手工生成的工程中处理 .momd 资源编译，降低出错概率。
//

import CoreData

/// 单条成长日记记录。
@objc(DiaryEntry)
public final class DiaryEntry: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var title: String
    @NSManaged public var content: String
    /// 持久化的类目原始值，对应 `DiaryCategory.rawValue`。
    @NSManaged public var categoryRaw: String
    @NSManaged public var timestamp: Date
}

extension DiaryEntry {
    /// 便捷的类目访问器。读取时若数据异常则回退到 `.mindGrowth`，保证 UI 不崩溃。
    var category: DiaryCategory {
        get { DiaryCategory(rawValue: categoryRaw) ?? .mindGrowth }
        set { categoryRaw = newValue.rawValue }
    }

    /// 标准化的 fetch request，供列表与测试复用。
    @nonobjc public class func fetchRequest() -> NSFetchRequest<DiaryEntry> {
        NSFetchRequest<DiaryEntry>(entityName: "DiaryEntry")
    }
}

// MARK: - 备份用的可编解码快照

/// 用于 JSON 导入/导出的纯值类型快照。
/// 将 Core Data 对象与序列化格式解耦，便于版本演进。
struct DiaryEntryDTO: Codable, Identifiable {
    var id: UUID
    var title: String
    var content: String
    var categoryRaw: String
    var timestamp: Date

    init(entry: DiaryEntry) {
        self.id = entry.id
        self.title = entry.title
        self.content = entry.content
        self.categoryRaw = entry.categoryRaw
        self.timestamp = entry.timestamp
    }

    init(id: UUID, title: String, content: String, categoryRaw: String, timestamp: Date) {
        self.id = id
        self.title = title
        self.content = content
        self.categoryRaw = categoryRaw
        self.timestamp = timestamp
    }
}
