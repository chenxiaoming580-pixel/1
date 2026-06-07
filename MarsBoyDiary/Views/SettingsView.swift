//
//  SettingsView.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  设置与备份页：一键导出（加密）、导入、清除全部数据（二次确认）。
//

import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.managedObjectContext) private var context
    @StateObject private var backupVM: BackupViewModel

    // 导出
    @State private var showExportPasswordPrompt = false
    @State private var exportPassword = ""
    @State private var showShareSheet = false

    // 导入
    @State private var showImporter = false
    @State private var pendingImportURL: URL?
    @State private var showImportPasswordPrompt = false
    @State private var importPassword = ""

    // 清除
    @State private var showClearConfirm = false

    // Toast
    @State private var showToast = false
    @State private var toastStyle: ToastStyle = .success
    @State private var toastMessage = ""

    init() {
        let ctx = PersistenceController.shared.viewContext
        _backupVM = StateObject(wrappedValue: BackupViewModel(context: ctx))
    }

    var body: some View {
        Form {
            // MARK: 备份
            Section {
                Button {
                    exportPassword = ""
                    showExportPasswordPrompt = true
                } label: {
                    Label("导出加密备份", systemImage: "square.and.arrow.up")
                }

                Button {
                    showImporter = true
                } label: {
                    Label("导入备份", systemImage: "square.and.arrow.down")
                }
            } header: {
                Text("数据备份")
            } footer: {
                Text("导出的备份为加密的 .\(BackupService.fileExtension) 文件，含收入等敏感信息均已加密。可通过 AirDrop 或 iCloud Drive 保存与传输。请牢记口令，遗失将无法恢复。")
            }

            // MARK: 危险操作
            Section {
                Button(role: .destructive) {
                    showClearConfirm = true
                } label: {
                    Label("清除全部数据", systemImage: "trash")
                }
            } header: {
                Text("危险操作")
            } footer: {
                Text("将永久删除本机所有记录，操作不可撤销。建议先导出备份。")
            }

            // MARK: 关于
            Section("关于") {
                LabeledContent("版本", value: appVersion)
                LabeledContent("存储方式", value: "本地 Core Data · 离线")
            }
        }
        .navigationTitle("设置与备份")
        .navigationBarTitleDisplayMode(.inline)
        // 进度遮罩
        .overlay {
            if backupVM.isWorking {
                ProgressOverlay(message: workingMessage)
            }
        }
        // 导出口令输入
        .alert("设置备份口令", isPresented: $showExportPasswordPrompt) {
            SecureField("口令（至少 4 位）", text: $exportPassword)
            Button("导出") {
                guard exportPassword.count >= 4 else {
                    presentToast(.error, "口令至少 4 位")
                    return
                }
                backupVM.export(password: exportPassword)
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("此口令用于加密备份，导入时需输入相同口令。")
        }
        // 导入文件选择
        .fileImporter(isPresented: $showImporter,
                      allowedContentTypes: [.data, .json],
                      allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    pendingImportURL = url
                    importPassword = ""
                    showImportPasswordPrompt = true
                }
            case .failure(let error):
                presentToast(.error, error.localizedDescription)
            }
        }
        // 导入口令输入
        .alert("输入备份口令", isPresented: $showImportPasswordPrompt) {
            SecureField("口令", text: $importPassword)
            Button("导入") {
                guard let url = pendingImportURL else { return }
                backupVM.importBackup(from: url, password: importPassword) {
                    NotificationCenter.default.post(name: .diaryDataDidChange, object: nil)
                }
            }
            Button("取消", role: .cancel) {}
        }
        // 清除二次确认
        .confirmationDialog("确认清除全部数据？",
                            isPresented: $showClearConfirm,
                            titleVisibility: .visible) {
            Button("清除全部", role: .destructive) {
                DiaryListViewModel(context: context).deleteAll()
                presentToast(.success, "已清除全部数据")
                NotificationCenter.default.post(name: .diaryDataDidChange, object: nil)
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("此操作不可撤销，将删除本机所有记录。")
        }
        // 分享面板
        .sheet(isPresented: $showShareSheet) {
            if let url = backupVM.exportedFileURL {
                ShareSheet(items: [url])
            }
        }
        // 监听 backupVM 阶段变化，弹出 Toast 或分享面板
        .onChange(of: backupVM.phase) { phase in
            switch phase {
            case .success(let msg):
                if backupVM.exportedFileURL != nil {
                    showShareSheet = true
                }
                presentToast(.success, msg)
                backupVM.reset()
            case .failure(let msg):
                presentToast(.error, msg)
                backupVM.reset()
            default:
                break
            }
        }
        .toast(isPresented: $showToast, style: toastStyle, message: toastMessage)
    }

    // MARK: - 辅助

    private var workingMessage: String {
        if case let .working(msg) = backupVM.phase { return msg }
        return "处理中…"
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private func presentToast(_ style: ToastStyle, _ message: String) {
        toastStyle = style
        toastMessage = message
        withAnimation { showToast = true }
    }
}

/// 处理中遮罩，带进度指示。
private struct ProgressOverlay: View {
    let message: String
    var body: some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea()
            VStack(spacing: 14) {
                ProgressView()
                    .controlSize(.large)
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.primary)
            }
            .padding(28)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

extension Notification.Name {
    /// 数据发生外部变更（导入/清除）后广播，列表收到后刷新。
    static let diaryDataDidChange = Notification.Name("diaryDataDidChange")
}
