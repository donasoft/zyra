# Zyra / 字斗

iPad 横屏练字战斗 MVP（iPadOS 15+）。

## 打开项目

```bash
open Zyra.xcodeproj
```

在 Xcode 中选择 **iPad** 模拟器或真机（iPadOS 15+），横屏运行。

## 重新生成资源

```bash
# 1300 字字表
python3 scripts/build_character_set.py

# 笔画模板（需网络，从 hanzi-writer-data 拉取）
python3 scripts/generate_character_templates.py

# 导入 PNG + 刷新 Xcode 工程
python3 scripts/create_xcode_project.py
```

## 一键运行（不用每次点 Xcode Run）

**模拟器（推荐开发调试）：**

```bash
./scripts/run_sim.sh
```

自动打开 iPad mini 模拟器、构建、安装并启动。换其他 iPad 模拟器：

```bash
ZYRA_SIM_ID=90C2A714-DA12-4B4D-B09C-259B56807DFF ./scripts/run_sim.sh
```

**真机（已连接的 iPad）：**

```bash
./scripts/run.sh
```

- 自动识别已连接的 iPad（iPadOS 15+）
- 命令行完成 **构建**（约 10 秒，增量更快）
- 若无 `ios-deploy`，会自动向 Xcode 发送 **⌘R** 完成安装启动

指定设备 UDID（可选）：

```bash
ZYRA_DEVICE_ID=YOUR_DEVICE_UDID ./scripts/run.sh
```

### 完全脱离 Xcode GUI（可选）

iOS 15 真机需 `ios-deploy`（新版 `devicectl` 不支持 iOS 15）：

```bash
brew install ios-deploy   # 若 Homebrew 镜像报错，需先修复 brew 源
./scripts/run.sh
```


## 结构

- `Zyra/` — SwiftUI + PencilKit 应用
- `docs/mvp_assets/` — 美术资源源文件
- `docs/UI-SPEC.md` — 界面规格
- `scripts/` — 字表与模板生成

## 玩法

首页 → 战斗 → 书写汉字 → PERFECT/GREAT/MISS → 能量满释放必杀 → 胜负。

字库：《通用规范汉字表》一级字表前 1300 字，随机出字。
