//
//  BackupService.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  备份的业务逻辑：把 Core Data 记录序列化为 JSON、加密、写文件；
//  以及反向的导入流程。文件通过系统分享面板（AirDrop / iCloud Drive）传输。
//

import Foundation
import CoreData

/// 备份文件的载荷（未加密前的明文结构）。
struct BackupPayload: Codable {
    /// 备份格式版本。
    var schemaVersion: Int
    /// 导出时间。
    var exportedAt: Date
    /// 应用版本，仅作信息记录。
    var appVersion: String
    /// 全部记录。
    var entries: [DiaryEntryDTO]
}

enum BackupError: LocalizedError {
    case encodingFailed
    case decodingFailed
    case fileWriteFailed
    case fileReadFailed

    var errorDescription: String? {
        switch self {
        case .encodingFailed:  return "数据编码失败。"
        case .decodingFailed:  return "备份内容解析失败（可能不是本应用的备份）。"
        case .fileWriteFailed: return "写入备份文件失败。"
        case .fileReadFailed:  return "读取备份文件失败。"
        }
    }
}

struct BackupService {

    static let schemaVersion = 1
    /// 自定义扩展名，便于系统识别并与本应用关联。
    static let fileExtension = "mbdiary"

    // MARK: - 导出

    /// 把全部记录导出为「加密的备份文件」，返回临时文件 URL 以供分享。
    /// - Parameters:
    ///   - context: Core Data 上下文。
    ///   - password: 用户口令，用于加密。
    static func exportEncrypted(context: NSManagedObjectContext, password: String) throws -> URL {
        // 1. 取出全部记录并转为 DTO。
        let request = DiaryEntry.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        let entries = try context.fetch(request).map(DiaryEntryDTO.init)

        // 2. 组装载荷。
        let payload = BackupPayload(
            schemaVersion: schemaVersion,
            exportedAt: Date(),
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0",
            entries: entries
        )

        // 3. JSON 编码。
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let plaintext: Data
        do {
            plaintext = try encoder.encode(payload)
        } catch {
            throw BackupError.encodingFailed
        }

        // 4. 加密（敏感数据如收入随整份备份一并被加密）。
        let encrypted = try CryptoService.encrypt(plaintext, password: password)

        // 5. 写入临时目录文件。
        let fileName = "MarsBoyDiary-\(Self.timestampString()).\(fileExtension)"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try encrypted.write(to: url, options: .atomic)
        } catch {
            throw BackupError.fileWriteFailed
        }
        return url
    }

    // MARK: - 导入

    /// 从加密备份文件导入记录。
    /// - Returns: 导入（新增 + 更新）的记录条数。
    /// 采用「按 id 去重」策略：已存在则更新，不存在则新增（幂等导入）。
    @discardableResult
    static func importEncrypted(from url: URL,
                                password: String,
                                context: NSManagedObjectContext) throws -> Int {
        // 处理 iCloud / 文件 App 提供的安全作用域 URL。
        let needsScope = url.startAccessingSecurityScopedResource()
        defer { if needsScope { url.stopAccessingSecurityScopedResource() } }

        let encrypted: Data
        do {
            encrypted = try Data(contentsOf: url)
        } catch {
            throw BackupError.fileReadFailed
        }

        // 解密
        let plaintext = try CryptoService.decrypt(encrypted, password: password)

        // 解码
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload: BackupPayload
        do {
            payload = try decoder.decode(BackupPayload.self, from: plaintext)
        } catch {
            throw BackupError.decodingFailed
        }

        // 合并写入。
        var affected = 0
        for dto in payload.entries {
            try upsert(dto, into: context)
            affected += 1
        }
        if context.hasChanges { try context.save() }
        return affected
    }

    // MARK: - 私有

    /// 按 id upsert 一条记录。
    private static func upsert(_ dto: DiaryEntryDTO, into context: NSManagedObjectContext) throws {
        let request = DiaryEntry.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", dto.id as CVarArg)
        request.fetchLimit = 1

        let entry = try context.fetch(request).first ?? DiaryEntry(context: context)
        entry.id = dto.id
        entry.title = dto.title
        entry.content = dto.content
        entry.categoryRaw = dto.categoryRaw
        entry.timestamp = dto.timestamp
    }

    private static func timestampString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: Date())
    }
}
