# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 构建与运行

**测试设备**：永远在 **iPad mini 4 真机**（iPadOS 15+）上验证；不在模拟器上 build/run。由开发者在 Xcode 中手动 Run。

```bash
# Xcode 打开
open Zyra.xcodeproj

# 真机一键运行（已连接的 iPad / iPadOS 15+，开发者自行执行）
./scripts/run.sh
```

## 资源生成

```bash
python3 scripts/build_character_set.py          # 1300 字字表
python3 scripts/generate_character_templates.py  # 笔画模板（需网络，从 hanzi-writer-data 拉取）
python3 scripts/build_curriculum_catalog.py      # 统编版 1–6 年级写字/识字表 → CurriculumCatalog.json
```

首页可选「全部字库 / 教材生字」（年级、册别、写字表/识字表），设置持久化；战斗开始时 `CharacterPool.applyScope` 过滤出题。

## 项目架构

```
Zyra/App/                    # 入口：ZyraApp.swift + AppRouter（home ↔ battle 双屏路由）
Zyra/Core/Models/            # 数据类型：PlayerState, BossState, Grade, BattlePhase, CharacterTemplate
Zyra/Core/Utils/             # 工具：AudioManager, GeometryNormalize, JudgeCalibration, ZyraFontLoader
Zyra/Engine/                 # 纯逻辑引擎（无 SwiftUI 依赖）
Zyra/Features/Battle/        # 战斗主界面：MVVM（BattleView + BattleViewModel）
Zyra/Features/Home/          # 首页：HomeView（视频背景 + 开始按钮）
Zyra/Resources/              # 字体、音频、视频、字模 JSON
```

### 架构分层

- **Engine 层**（纯逻辑，不依赖 SwiftUI）：
  - `BattleEngine` — 伤害公式（PERFECT: 60, GREAT: 30, 超必杀: 300）
  - `JudgeEngine` — PencilKit 笔迹 → 归一化 → 笔画匹配贪心算法 → 整字形分 → 综合评分
  - `BossEngine` — Boss AI 攻击节奏
  - `CharacterPool` / `CharacterTemplateStore` — 字库随机出字 + 字模懒加载
  - `ComboEngine` / `EnergyEngine` — 连击计数 + 能量管理

- **Feature 层**（SwiftUI）：
  - `BattleViewModel` — 核心状态机：管理 `phase`（playing/victory/defeat）和 `uiState`（normalWriting/perfectFeedback/greatFeedback/missBossAlert...共 9 态）
  - `BattleView` — 全屏 ZStack 层叠：背景视频 + BattleSceneView + HUD/Overlay + 写字板 + EnergyRing
  - `EffectPlayer` — 演出调度（全屏视频、屏幕震动、角色姿态）
  - `EffectTimeline` — 所有演出时长常量（与 mp4 视频对齐）
  - `PencilCanvasView` + `PencilCanvasHandle` — PencilKit 手写输入（iOS 15 兼容）

### 核心数据流

1. 用户书写 → `PencilCanvasHandle` 持有 PKDrawing
2. 提交 → `submitWriting()` → 异步 `JudgeEngine` 评分（笔画归一化 + 贪心匹配 + 形分/笔分）
3. 评分结果 → `BattleEngine.applyGrade()` → 更新 PlayerState / BossState
4. 根据 Grade 触发演出序列（全屏视频 + 扣血 + 屏幕震动 + 音效）
5. Boss/Player HP ≤ 0 → 进入 victory/defeat 阶段

### 评分体系

- **PERFECT**：score ≥ 80，伤害 60，能量 +20
- **GREAT**：score ≥ 60，伤害 30，能量 +10
- **MISS**：score < 60，玩家扣血 10，触发 Boss 攻击演出（警告 → 全屏视频 → 恢复）

能量满 100 可释放超必杀（伤害 300）。

### 兼容性

- 最低 iPadOS 15（PencilKit API 需避免 iOS 16+ 的 `parametricRange`，使用 `interpolatedLocation`/`interpolatedPoint`）
- 通过 `force`/`azimuth`/`altitude` 区分初代 Pencil 与手指，自动切换判字宽松度

## 编码规则

- **Think Before Coding**：先陈述假设，有疑问先问，展示权衡
- **Simplicity First**：只写最小必要代码，无投机性抽象/配置
- **Surgical Changes**：只改用户要求的，不改无关代码，风格完全一致
- **Goal-Driven Execution**：任务转为可验证目标，多步任务先输出 Plan
- 用简体中文回复
- 不要主动 `git commit`
- 代码引用用 `` ```startLine:endLine:filepath `` 格式
