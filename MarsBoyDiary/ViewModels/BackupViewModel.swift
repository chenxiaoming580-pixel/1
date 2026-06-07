//
//  BackupViewModel.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  封装导出/导入流程的状态机，向视图暴露进度与结果，
//  满足「加载与保存状态需有明确提示」的体验要求。
//
//  线程安全：所有 Core Data 访问都通过 `context.perform` 在该上下文自身的队列上执行，
//  避免跨线程使用 NSManagedObjectContext 造成的数据竞争。
//

import Foundation
import CoreData

@MainActor
final class BackupViewModel: ObservableObject {

    /// 进行中的任务状态。
    enum Phase: Equatable {
        case idle
        case working(String)      // 关联文案，用于进度提示
        case success(String)
        case failure(String)
    }

    @Published private(set) var phase: Phase = .idle
    /// 导出成功后生成的待分享文件 URL。
    @Published var exportedFileURL: URL? = nil

    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    var isWorking: Bool {
        if case .working = phase { return true }
        return false
    }

    // MARK: - 导出

    func export(password: String) {
        phase = .working("正在加密并导出…")
        let ctx = context
        Task {
            do {
                // 在上下文队列上执行读取 + 加密 + 写文件，保证线程安全。
                let url = try await ctx.perform {
                    try BackupService.exportEncrypted(context: ctx, password: password)
                }
                self.exportedFileURL = url
                self.phase = .success("导出成功，可分享备份文件")
            } catch {
                self.phase = .failure(error.localizedDescription)
            }
        }
    }

    // MARK: - 导入

    func importBackup(from url: URL, password: String, onFinished: @escaping () -> Void) {
        phase = .working("正在解密并导入…")
        let ctx = context
        Task {
            do {
                let count = try await ctx.perform {
                    try BackupService.importEncrypted(from: url, password: password, context: ctx)
                }
                self.phase = .success("成功导入 \(count) 条记录")
                onFinished()
            } catch {
                self.phase = .failure(error.localizedDescription)
            }
        }
    }

    /// 重置状态（提示消失后调用）。
    func reset() {
        phase = .idle
    }
}
