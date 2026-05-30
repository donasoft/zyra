<!-- GSD:project-start source:PROJECT.md -->
## Project

**ZYRA（元素符文学院）**

一款面向约 10 岁男孩的 iPad 横屏离线手写 RPG 练字游戏。孩子「以为在打游戏，实际上在练字」——每个汉字是一个元素符文，写字即施法，写得越标准，技能越强、特效越酷。PRD 定义 MVP 功能边界；`界面参考` 中的高保真 PNG 是核心 4 屏（首页、世界地图、写字战斗、Boss 战）的像素级视觉交付目标。

**Core Value:** 让孩子**主动、持续地练字**（单次 >10 分钟、第二天仍愿意打开），同时界面足够「像游戏不像教育 App」，不因视觉落差而流失。

### Constraints

- **Platform**: iPad only，横屏，完全离线
- **Performance**: iPad mini 4 为最低性能目标；禁止 3D 实时渲染、高粒子密度、blur stacking
- **Architecture**: MVVM；单文件 <300 行；禁止巨型 View、逻辑写进 View
- **Visual**: 深色魔法学院风；避免幼儿园卡通、教育 App 风；核心 4 屏追求像素级一致
- **Scope**: MVP 50 字 / 火元素 / 单 Boss — 先验证孩子是否愿意玩
<!-- GSD:project-end -->

<!-- GSD:stack-start source:research/STACK.md -->
## Technology Stack

## Recommended Stack
### Core Technologies
| Technology | Version | Purpose | Why Recommended | Confidence |
|------------|---------|---------|-----------------|------------|
| **Xcode** | 26.0+（当前提交门槛） | 编译、调试、Instruments 性能分析 | 自 2026-04-28 起，App Store Connect 要求使用 Xcode 26 + iOS/iPadOS 26 SDK 构建；与部署目标无关，仍可面向旧系统 | HIGH |
| **Swift** | 6.0（Language Mode: **Swift 5**） | 应用语言 | Swift 6 编译器随 Xcode 26 默认；MVP 阶段保持 Swift 5 语言模式，避免 strict concurrency 迁移阻塞 7 天交付 | HIGH |
| **SwiftUI** | iPadOS 15+ API 子集 | UI 层、导航、动画、主题 | PRD 已定；声明式 UI 适合 Feature Modular + MVVM；核心 4 屏以静态切图 + 固定布局为主，SwiftUI 足够 | HIGH |
| **PencilKit** | iPadOS 13+（桥接层） | 低延迟手写采集 | Apple 官方手写框架；`PKStroke`/`PKStrokePath` 提供笔顺、压力、时序，是自定义评分引擎的唯一正确输入源 | HIGH |
| **UIKit（桥接）** | 随 SDK | `PKCanvasView` 包装 | PencilKit 无原生 SwiftUI View；`UIViewRepresentable` 是 Apple WWDC20 及社区公认模式，非「混用混乱」而是必要边界 | HIGH |
| **Core Data** | 随 SDK | 本地存档（等级、金币、字成绩、解锁） | PRD 已定；支持 iPadOS 15（iPad mini 4 上限）；关系型进度数据比 JSON 文件更适合查询与迁移 | HIGH |
| **Foundation + Codable JSON** | 随 SDK | 50 字静态字库 | PRD 已定；汉字笔顺/中线数据预处理后打包进 Bundle，运行时只读 | HIGH |
### Supporting Libraries
| Library | Version | Purpose | When to Use | Confidence |
|---------|---------|---------|-------------|------------|
| **Make Me a Hanzi 数据**（预处理为 Bundle JSON） | upstream `graphics.txt` | 标准字 `medians` + `strokes` SVG path | 构建脚本将 MVP 50 字转为 PRD 定义的 `{ hanzi, strokes: [[x,y]...] }` 格式；离线嵌入，不依赖 CDN | HIGH |
| **AVFoundation**（`AVAudioPlayer`） | 随 SDK | 战斗 SFX、写字反馈音 | 离线音效播放的标准方案；比第三方音频库更轻 | HIGH |
| **UIKit Haptics**（`UIImpactFeedbackGenerator`） | 随 SDK | 95+ 暴击震动 | PRD 要求屏幕轻震；Core Haptics 过重，简单 impact 足够 | HIGH |
| **SwiftUI Canvas / Path** | iPadOS 15+ | 笔顺演示动画、能量轨迹 | 用 `medians` 驱动 `Path` 动画，避免引入 SVG 解析库 | MEDIUM |
| **XCTest** | 随 Xcode | 评分引擎单元测试 | 四维度算法必须可回归；与 UI 解耦测试 | HIGH |
| **Instruments（SwiftUI 模板）** | Xcode 26 | iPad mini 4 帧率/卡顿诊断 | Apple 官方性能工具；在最低配真机上验证 30–60fps 目标 | HIGH |
### Development Tools
| Tool | Purpose | Notes |
|------|---------|-------|
| **Xcode 26** | IDE、Simulator、Archive | 模拟器选 iPad mini 4 类设备（或 A8 同级 iPad）做烟雾测试；最终性能以真机为准 |
| **Asset Catalog** | PNG 切图、@2x/@3x、颜色集 | 从 `界面参考` 量取色值；Boss/背景作静态图，不做运行时矢量重建 |
| **Core Data Model Editor**（`.xcdatamodeld`） | 实体：`UserProgress`、`WordScore`、`UnlockState` | 启用 lightweight migration；`NSMergeByPropertyObjectTrumpMergePolicy` |
| **Python/Swift 构建脚本**（仓库 `Scripts/`） | Make Me a Hanzi → MVP JSON | 一次性离线转换，非运行时依赖 |
| **Git LFS**（可选） | 大 PNG 资源 | 若 UI 切图 >100MB，避免 git 膨胀 |
## Platform Targets
| Setting | Value | Rationale |
|---------|-------|-----------|
| **Minimum Deployment** | **iPadOS 15.0** | iPad mini 4 最高支持 iPadOS 15.x；这是硬约束，决定 API 选型 |
| **Target Devices** | iPad only，横屏（Landscape） | `Info.plist`: `UISupportedInterfaceOrientations~ipad` 仅 Landscape |
| **Build SDK** | iPadOS 26 SDK（Xcode 26） | App Store 提交要求；与部署目标分离 |
| **Performance baseline** | iPad mini 4（A8, 2GB RAM, Metal A8） | 禁止 3D、高粒子、blur stacking；动画 ≤0.3s，转场 200ms |
## Architecture Stack（与 PRD 对齐）
| Layer | Technology | Pattern |
|-------|------------|---------|
| App Entry | `@main` SwiftUI App | 注入 `PersistenceController`、`AppRouter` |
| Features | SwiftUI Views | Home / Map / Writing / Battle / Reward — 每 Feature 独立文件夹 |
| ViewModels | `ObservableObject` + `@Published` | **不用 `@Observable`**（需 iOS 17+，会放弃 mini 4） |
| Handwriting | `CanvasRepresentable` → `PKCanvasView` | `drawingPolicy = .default`（Pencil 写、手指不画）；隐藏 `PKToolPicker` |
| Scoring Engine | 纯 Swift `ScoringEngine` | 后台 `DispatchQueue`/`Task` 跑 DTW 简化版；结果回主线程 |
| Data | Core Data + `SaveManager` | Repository 模式隔离 `NSManagedObjectContext` |
| Word DB | Bundle JSON | 启动时加载 50 字到内存字典 |
## Installation
# 1. 创建 Xcode 工程
# Product Name: ZYRA
# Interface: SwiftUI | Language: Swift
# Devices: iPad | Minimum Deployments: iPadOS 15.0
# 2. 在 Signing & Capabilities 中
# - 不启用 iCloud / Push（MVP 完全离线）
# - 不启用 App Groups（无 Widget）
# 3. 添加系统 Frameworks（Xcode 自动链接，无需 SPM）
# - SwiftUI, PencilKit, CoreData, AVFoundation
# 4. 字库预处理（一次性，仓库 Scripts/）
## Alternatives Considered
| Recommended | Alternative | When to Use Alternative |
|-------------|-------------|------------------------|
| **Core Data** | SwiftData | 若放弃 iPad mini 4、最低 iPadOS 17+，可迁移 SwiftData 减少样板代码 |
| **ObservableObject** | `@Observable`（Observation） | 最低版本升到 iPadOS 17+ 后，ViewModel 可逐步迁移 |
| **自定义 stroke 评分** | Vision `VNRecognizeTextRequest` | 仅用于「识别写了什么字」，无法评笔顺/结构/节奏；不适合 PRD 四维度 |
| **PencilKit** | 自研 `UIView` + `UIBezierPath` | 失去 Apple Pencil 压力/倾斜/低延迟优化；维护成本极高 |
| **SwiftUI 动画 + PNG** | SpriteKit 粒子 | Boss 碎裂等特效若真机掉帧，可**局部**引入 `SKEmitterNode` 包装为 `SpriteView` |
| **Make Me a Hanzi** | 自描 50 字 SVG | 时间不够；Make Me a Hanzi 是 Hanzi Writer 生态标准数据源 |
| **NavigationView** | `NavigationStack` | 最低版本 ≥ iPadOS 16 时可换；当前 mini 4 约束下必须用 `NavigationView` |
## What NOT to Use
| Avoid | Why | Use Instead |
|-------|-----|-------------|
| **SwiftData** | 需 iPadOS 17+；与 PRD Core Data 决策冲突；放弃 mini 4 | Core Data + Repository |
| **`@Observable` / Observation** | iPadOS 17+ only | `ObservableObject` + `@Published` |
| **`NavigationStack` / `NavigationPath`** | iPadOS 16+ only | `NavigationView` + enum route |
| **SceneKit / RealityKit / Unity** | PRD 禁止复杂 3D；A8 GPU 扛不住 | 静态 PNG Boss + SwiftUI 位移/缩放动画 |
| **Vision OCR 作为评分核心** | 识别「是什么字」，不评笔顺/结构/稳定性/节奏 | `PKStroke` path + 简化 DTW |
| **ML 手写识别 SDK**（百度/讯飞等） | 需联网或超大模型；与离线 MVP 冲突 | 本地 stroke 几何匹配 |
| **HanziWriter（JS）/ WebView** | 非原生、性能差、与 PencilKit 数据流不匹配 | 预处理 medians → Swift `Path` |
| **Lottie / Rive** | 额外依赖 + 运行时解析；老 iPad 上 JSON 动画可能掉帧 | 预导出 PNG 序列或 SwiftUI 原生动画 |
| **Firebase / CloudKit** | MVP 完全离线 | Core Data 本地 SQLite |
| **Realm** | PRD 已定 Core Data；多一套 ORM | Core Data |
| **CocoaPods 第三方 UI 库** | 与像素级定制 UI 冲突；增加维护面 | 自建 `UI/Components` |
| **`.blur()` / 多层 `.shadow()` 叠加** | A8 上触发离屏渲染，易掉帧 | 预渲染 glow 切图 |
| **Canvas 上自定义 UIGestureRecognizer** | 与 PencilKit 内部手势冲突（黑屏 bug） | 仅用 `PKCanvasViewDelegate` |
| **每笔画实时持久化 `PKDrawing`** | 长笔记场景已证实可低于 60fps | 仅在「提交」时序列化 |
| **PaperKit（iOS 26+）** | 完整 markup 体验，过重；ZYRA 只需田字格单画布 | PencilKit `PKCanvasView` |
## Stack Patterns by Variant
- 部署目标 **iPadOS 15.0**
- 状态管理 **ObservableObject**；导航 **NavigationView**
- 禁用 iOS 16+ 修饰符（`scrollTargetBehavior`、`containerRelativeFrame` 等）
- 所有特效在 mini 4 真机 Profile，目标 60fps、底线 30fps
- 部署目标升至 **iPadOS 17.0**
- ViewModel 迁移 `@Observable`；持久化可评估 SwiftData
- 可用 `NavigationStack`、更多 SwiftUI 2024+ API
- 仅 Battle Feature 引入 **SpriteKit** `SKEmitterNode`（单文件 `<300` 行 wrapper）
- 粒子数上限 ~30；暴击时播放 0.3s 预烘焙 PNG 序列兜底
- `drawingPolicy = .anyInput`（允许手指+笔）
- 提供设置项切换；默认 `.default` 优先 Apple Pencil 体验
## Version Compatibility
| Component | Compatible With | Notes |
|-----------|-----------------|-------|
| Xcode 26 + iPadOS 26 SDK | Deployment Target iPadOS 15.0 | 官方支持：SDK ≠ 最低系统；用 `#available` _guard 新 API |
| PencilKit | iPadOS 13+ | `PKCanvasViewDrawingPolicy` 需 iPadOS 14+；mini 4 可运行 |
| `PKContentVersion` | iPadOS 17+ | 可选；用于 forward-compatible drawing 序列化 |
| Core Data | iPadOS 15+ | `NSPersistentContainer` 稳定；background context 用 `perform` |
| Swift 6 compiler + Swift 5 mode | 全部上述 | `@MainActor` ViewModel 与 Core Data 需显式隔离 |
| Make Me a Hanzi JSON | 任意 iPadOS | 构建时转换为 0–1 归一化坐标，消除 Y 轴向下递减 quirks |
| SF Symbols | iPadOS 15+ | 导航图标可用；主视觉仍以自定义 PNG 为准 |
## Key Implementation Notes
### PencilKit 桥接（Writing Feature）
### 评分引擎（Engine Feature）
- **输入：** `PKDrawing.strokes` → `PKStrokePath.interpolatedPoints(by: .distance(8))`
- **预处理：** 归一化到 unit box、重采样统一点数（PRD §21.3）
- **笔顺：** stroke 顺序 + 简化 DTW（PRD 明确「不做重算法」）
- **结构：** bounding box 重心/比例 vs 标准字 medians
- **稳定性：** path 曲率/jitter 方差
- **节奏：** `creationDate` + point `timeOffset` 统计
- **执行：** `Task.detached(priority: .userInitiated)` 或 background queue；**禁止在 View.body 中算分**
### 像素级 UI
- 从 PNG 参考提取：hex 色值、间距、圆角 → `UI/Theme/DesignTokens.swift`
- 大图 `@2x` Asset Catalog；避免运行时 `GeometryReader` 嵌套
- 固定字号/间距用 `CGFloat` token，不用 Dynamic Type（游戏 UI 非阅读 App）
### Core Data 实体（MVP）
| Entity | Key Fields |
|--------|------------|
| `UserProgress` | level, coins, streakDays, elementPower |
| `WordScore` | hanzi, structure, strokeOrder, stability, rhythm, bestTotal, attemptCount |
| `UnlockState` | wordId, isUnlocked, worldId |
## Sources
- [Apple Upcoming Requirements — SDK minimum (2026-04-28)](https://developer.apple.com/news/upcoming-requirements/?id=02032026a) — Xcode 26 / iOS 26 SDK 提交门槛 — **HIGH**
- [PKCanvasViewDrawingPolicy](https://developer.apple.com/documentation/pencilkit/pkcanvasviewdrawingpolicy) — 手掌/Pencil 输入策略 — **HIGH**
- [PKStrokePath.interpolatedPoints](https://developer.apple.com/documentation/pencilkit/pkstrokepath-swift.struct/interpolatedpoints(in:by:)) — 评分采样 — **HIGH**
- [WWDC20 — Inspect, modify, and construct PencilKit drawings](https://developer.apple.com/videos/play/wwdc2020/10148/) — stroke 检查与模板匹配 — **HIGH**
- [Understanding and improving SwiftUI performance](https://developer.apple.com/documentation/Xcode/understanding-and-improving-swiftui-performance) — 老设备优化 — **HIGH**
- [Adopting SwiftData for a Core Data app](https://developer.apple.com/documentation/coredata/adopting_swiftdata_for_a_core_data_app/) — 确认 Core Data 仍为复杂持久化首选 — **HIGH**
- [Make Me a Hanzi (skishore/makemeahanzi)](https://github.com/skishore/makemeahanzi) — 9000+ 字 medians/strokes — **HIGH**
- [EveryMac — iPad mini 4 max iPadOS 15.x](https://everymac.com/ios) — 最低性能设备 OS 上限 — **HIGH**
- ZYRA PRD V1 + PROJECT.md — 技术栈、架构、MVP 边界 — **HIGH**
- Rork PencilKit 生产指南 — debounce 持久化、勿每 stroke 保存 — **MEDIUM**
- KanjiKanaTrainer (GitHub) — PencilKit + medians 评分参考实现 — **MEDIUM**
<!-- GSD:stack-end -->

<!-- GSD:conventions-start source:CONVENTIONS.md -->
## Conventions

Conventions not yet established. Will populate as patterns emerge during development.
<!-- GSD:conventions-end -->

<!-- GSD:architecture-start source:ARCHITECTURE.md -->
## Architecture

Architecture not yet mapped. Follow existing patterns found in the codebase.
<!-- GSD:architecture-end -->

<!-- GSD:skills-start source:skills/ -->
## Project Skills

No project skills found. Add skills to any of: `.claude/skills/`, `.agents/skills/`, `.cursor/skills/`, `.github/skills/`, or `.codex/skills/` with a `SKILL.md` index file.
<!-- GSD:skills-end -->

<!-- GSD:workflow-start source:GSD defaults -->
## GSD Workflow Enforcement

Before using Edit, Write, or other file-changing tools, start work through a GSD command so planning artifacts and execution context stay in sync.

Use these entry points:
- `/gsd-quick` for small fixes, doc updates, and ad-hoc tasks
- `/gsd-debug` for investigation and bug fixing
- `/gsd-execute-phase` for planned phase work

Do not make direct repo edits outside a GSD workflow unless the user explicitly asks to bypass it.
<!-- GSD:workflow-end -->



<!-- GSD:profile-start -->
## Developer Profile

> Profile not yet configured. Run `/gsd-profile-user` to generate your developer profile.
> This section is managed by `generate-claude-profile` -- do not edit manually.
<!-- GSD:profile-end -->
