//
//  MarsBoyDiaryApp.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  应用入口。注入 Core Data 上下文；首次启动展示欢迎与权限/隐私说明。
//
//  ── 如何运行 ──────────────────────────────────────────────
//  1. 用 Xcode 14+ 打开 MarsBoyDiary.xcodeproj。
//  2. 选择任意 iOS 16+ 模拟器（如 iPhone 15）或真机。
//  3. 直接 Run（⌘R）。本应用纯本地存储，无需登录或网络。
//  4. 权限：应用不主动请求相机/定位等敏感权限；导入备份时由系统
//     文件选择器临时授权读取所选文件，无需在设置中预先开启。
//  ─────────────────────────────────────────────────────────
//

import SwiftUI

@main
struct MarsBoyDiaryApp: App {
    private let persistence = PersistenceController.shared

    /// 是否已展示过首启引导（含隐私/数据说明）。
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistence.viewContext)
                .sheet(isPresented: Binding(
                    get: { !hasSeenOnboarding },
                    set: { if !$0 { hasSeenOnboarding = true } })) {
                    OnboardingView { hasSeenOnboarding = true }
                        .interactiveDismissDisabled()
                }
            // 跟随系统深色/浅色模式（已在各视图使用语义色适配）。
        }
    }
}
