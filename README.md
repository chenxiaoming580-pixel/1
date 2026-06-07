# 火星boy成长日记 (MarsBoyDiary)

记录 17–20 岁学习、赚钱与心智成长的 **纯本地 · 离线 · 加密备份** iOS 应用。

- **平台**：iOS 16+ · SwiftUI · Xcode 14+
- **架构**：MVVM
- **存储**：Core Data（本地，启用文件保护）
- **备份**：AES-GCM + PBKDF2 加密的 `.mbdiary` 文件，经 AirDrop / iCloud Drive 传输
- **依赖**：无任何第三方 / 付费 SDK（仅系统框架 SwiftUI / CoreData / CryptoKit / CommonCrypto）

## 快速开始
```
open MarsBoyDiary.xcodeproj
# 选择 iPhone 15 (iOS 16+) 模拟器 → ⌘R 运行 → ⌘U 跑测试
```

## 目录结构
```
MarsBoyDiary/
├── App/            应用入口
├── Models/         类目枚举、Core Data 实体、备份 DTO
├── Persistence/    Core Data 栈（编程式模型）
├── Services/       加密(CryptoService) 与 备份(BackupService)
├── ViewModels/     列表 / 编辑 / 备份 三个 VM
├── Views/          界面与组件
├── Theme/          配色与样式
├── Resources/      Assets.xcassets
└── Info.plist
MarsBoyDiaryTests/  单元测试
用户使用指南.md      面向用户的使用手册
```

详见 [用户使用指南.md](./用户使用指南.md)。
