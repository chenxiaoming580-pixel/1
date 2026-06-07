//
//  OnboardingView.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  首次启动引导，明确说明数据存储与权限用途（满足权限管理要求）。
//

import SwiftUI

struct OnboardingView: View {
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            Image(systemName: "flame.fill")
                .font(.system(size: 56))
                .foregroundColor(Theme.accent)
                .padding(.bottom, 12)
            Text("火星boy成长日记")
                .font(.largeTitle.bold())
            Text("记录 17–20 岁的学习、赚钱与心智成长")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 22) {
                FeatureRow(icon: "lock.shield.fill",
                           title: "数据仅存本机",
                           detail: "所有记录使用 Core Data 保存在你的设备上，不上传任何服务器，可完全离线使用。")
                FeatureRow(icon: "key.fill",
                           title: "加密备份",
                           detail: "导出备份时用你设置的口令加密，收入等敏感信息得到保护。")
                FeatureRow(icon: "hand.raised.fill",
                           title: "最小权限",
                           detail: "不索取相机、定位、通讯录等权限；仅在你主动导入备份时，由系统临时授权读取所选文件。")
            }
            .padding(.vertical, 32)
            .padding(.horizontal, 8)

            Spacer()

            Button(action: onContinue) {
                Text("开始记录")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
            }
        }
        .padding(24)
    }
}

private struct FeatureRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(Theme.accent)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
    }
}
