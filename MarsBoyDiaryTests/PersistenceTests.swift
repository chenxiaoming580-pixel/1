//
//  PersistenceTests.swift
//  火星boy成长日记 (MarsBoyDiaryTests)
//
//  覆盖核心的数据存储与读取逻辑，以及加密备份的往返（round-trip）正确性。
//  全部基于内存型 Core Data 栈，互不污染、可重复运行。
//

import XCTest
import CoreData
@testable import MarsBoyDiary

final class PersistenceTests: XCTestCase {

    private var controller: PersistenceController!
    private var context: NSManagedObjectContext!

    override func setUpWithError() throws {
        controller = PersistenceController.makeInMemory()
        context = controller.viewContext
    }

    override func tearDownWithError() throws {
        controller = nil
        context = nil
    }

    /// 辅助：创建一条记录。
    @discardableResult
    private func makeEntry(title: String,
                           content: String = "",
                           category: DiaryCategory = .learning,
                           date: Date = Date()) -> DiaryEntry {
        let entry = DiaryEntry(context: context)
        entry.id = UUID()
        entry.title = title
        entry.content = content
        entry.category = category
        entry.timestamp = date
        return entry
    }

    // MARK: - 存储与读取

    func testSaveAndFetchEntry() throws {
        makeEntry(title: "学会了 SwiftUI", content: "今天搞懂了 NavigationSplitView", category: .learning)
        try context.save()

        let results = try context.fetch(DiaryEntry.fetchRequest())
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.title, "学会了 SwiftUI")
        XCTAssertEqual(results.first?.category, .learning)
    }

    /// 列表应按时间倒序排列。
    func testFetchSortedByTimestampDescending() throws {
        let now = Date()
        makeEntry(title: "旧", date: now.addingTimeInterval(-3600))
        makeEntry(title: "新", date: now)
        try context.save()

        let request = DiaryEntry.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        let results = try context.fetch(request)

        XCTAssertEqual(results.first?.title, "新")
        XCTAssertEqual(results.last?.title, "旧")
    }

    /// 删除后应查不到。
    func testDeleteEntry() throws {
        let entry = makeEntry(title: "待删除")
        try context.save()
        context.delete(entry)
        try context.save()

        let count = try context.count(for: DiaryEntry.fetchRequest())
        XCTAssertEqual(count, 0)
    }

    /// ViewModel 的类目筛选应只返回匹配项。
    @MainActor
    func testViewModelCategoryFilter() throws {
        makeEntry(title: "读书笔记", category: .learning)
        makeEntry(title: "本月收入", category: .earning)
        try context.save()

        let vm = DiaryListViewModel(context: context)
        vm.selectedCategory = .earning

        XCTAssertEqual(vm.entries.count, 1)
        XCTAssertEqual(vm.entries.first?.title, "本月收入")
    }

    // MARK: - 加密备份往返

    /// 加密 → 解密应还原原文；错误口令应失败。
    func testCryptoRoundTrip() throws {
        let plaintext = Data("敏感的收入数据：本月 ¥12000".utf8)
        let password = "mars2026"

        let encrypted = try CryptoService.encrypt(plaintext, password: password)
        // 密文不应等于明文。
        XCTAssertNotEqual(encrypted, plaintext)

        let decrypted = try CryptoService.decrypt(encrypted, password: password)
        XCTAssertEqual(decrypted, plaintext)

        // 错误口令必须抛错。
        XCTAssertThrowsError(try CryptoService.decrypt(encrypted, password: "wrong"))
    }

    /// 完整备份导出 → 导入应保持记录一致（幂等）。
    func testBackupExportImportRoundTrip() throws {
        makeEntry(title: "项目 A 上线", content: "收入 ¥3000", category: .earning)
        makeEntry(title: "读完《原则》", category: .learning)
        try context.save()

        let password = "backup-pass"
        let url = try BackupService.exportEncrypted(context: context, password: password)

        // 在一个全新的内存栈中导入，验证不依赖原数据。
        let freshController = PersistenceController.makeInMemory()
        let imported = try BackupService.importEncrypted(from: url,
                                                         password: password,
                                                         context: freshController.viewContext)
        XCTAssertEqual(imported, 2)

        let count = try freshController.viewContext.count(for: DiaryEntry.fetchRequest())
        XCTAssertEqual(count, 2)

        // 再次导入相同文件，应按 id upsert 不产生重复。
        _ = try BackupService.importEncrypted(from: url,
                                              password: password,
                                              context: freshController.viewContext)
        let countAfterSecondImport = try freshController.viewContext.count(for: DiaryEntry.fetchRequest())
        XCTAssertEqual(countAfterSecondImport, 2, "重复导入不应产生重复记录")
    }
}
