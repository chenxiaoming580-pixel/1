//
//  ShareSheet.swift
//  火星boy成长日记 (MarsBoyDiary)
//
//  对 UIActivityViewController 的 SwiftUI 封装，用于通过 AirDrop / iCloud Drive
//  等系统渠道分享导出的加密备份文件。
//

import SwiftUI
import UIKit

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
