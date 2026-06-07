//
//  PersistenceController.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  Core Data 栈。使用「编程式」NSManagedObjectModel，本地 SQLite 持久化。
//  - 纯本地：不依赖任何网络或后端服务，满足离线使用要求。
//  - 数据安全：默认开启文件保护（NSPersistentStoreFileProtectionKey），
//    设备锁屏后数据库文件在磁盘上处于加密保护状态。
//

import CoreData

/// 全局 Core Data 控制器（单例）。
struct PersistenceController {

    /// 生产环境共享实例。
    static let shared = PersistenceController()

    /// 内存实例，供 SwiftUI 预览与单元测试使用（不落盘）。
    static func makeInMemory() -> PersistenceController {
        PersistenceController(inMemory: true)
    }

    let container: NSPersistentContainer

    /// 主上下文便捷访问。
    var viewContext: NSManagedObjectContext { container.viewContext }

    // MARK: - 编程式数据模型

    /// 以代码方式构建 DiaryEntry 实体的托管对象模型。
    /// 与 .xcdatamodeld 等价，但无需额外的编译资源。
    private static let managedObjectModel: NSManagedObjectModel = {
        let model = NSManagedObjectModel()

        let entity = NSEntityDescription()
        entity.name = "DiaryEntry"
        entity.managedObjectClassName = NSStringFromClass(DiaryEntry.self)

        // 属性定义工厂方法
        func attribute(_ name: String,
                       _ type: NSAttributeType,
                       optional: Bool = false) -> NSAttributeDescription {
            let attr = NSAttributeDescription()
            attr.name = name
            attr.attributeType = type
            attr.isOptional = optional
            return attr
        }

        entity.properties = [
            attribute("id", .UUIDAttributeType),
            attribute("title", .stringAttributeType),
            attribute("content", .stringAttributeType),
            attribute("categoryRaw", .stringAttributeType),
            attribute("timestamp", .dateAttributeType)
        ]

        model.entities = [entity]
        return model
    }()

    // MARK: - 初始化

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "MarsBoyDiary",
                                          managedObjectModel: Self.managedObjectModel)

        let description = container.persistentStoreDescriptions.first
        if inMemory {
            // 内存存储：用于预览与测试。
            description?.url = URL(fileURLWithPath: "/dev/null")
        } else {
            // 启用文件保护，锁屏后磁盘文件加密。
            description?.setOption(FileProtectionType.complete as NSObject,
                                   forKey: NSPersistentStoreFileProtectionKey)
        }

        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                // 加载失败属于不可恢复的开发期错误，直接崩溃以便尽早发现。
                fatalError("Core Data 存储加载失败: \(error), \(error.userInfo)")
            }
        }

        // 合并策略：以内存中的修改为准，便于导入时覆盖更新。
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    // MARK: - 保存

    /// 安全保存。仅在有变更时落盘，避免无意义写入。
    /// 每次数据修改后调用，满足「自动保存避免丢失」要求。
    @discardableResult
    func save() -> Bool {
        let context = container.viewContext
        guard context.hasChanges else { return true }
        do {
            try context.save()
            return true
        } catch {
            assertionFailure("保存失败: \(error)")
            return false
        }
    }
}
