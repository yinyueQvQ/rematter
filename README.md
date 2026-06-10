# rematter

一款 iOS 探索合成游戏：在世界各地采集自然素材，于合成台施展工艺，用 Core ML 生成独一无二的造物。

## 功能

- **世界探索** — 竹林、平原、丘陵、湿地、沙漠、极地等场景，点击热点采集素材
- **背包管理** — 查看已收集的材料与数量
- **合成台** — 选择最多 3 种材料 + 工艺（编织 / 雕刻 / 裁剪 / 打磨 / 锻造），AI 生成合成物
- **收藏馆** — 保存、分类、收藏你的作品
- **个人中心** — 合成历史与用户信息

## 技术栈

| 模块 | 技术 |
|------|------|
| UI | SwiftUI |
| 本地 AI 合成 | AnimeGAN（风格迁移）+ IS-Net（图像分割） |
| 可选 SD 生图 | [apple/ml-stable-diffusion](https://github.com/apple/ml-stable-diffusion) |
| 数据持久化 | UserDefaults + Codable |
| 最低系统 | iOS 16.2+（SD 功能），推荐 iOS 17+ |

## 项目结构

```
rematter/
├── rematter/                  # 主应用源码
│   ├── Views/                 # 界面（地图、合成台、收藏、个人中心等）
│   ├── Models/                # 数据模型与 DataStore
│   ├── CoreML/                # AI 合成管理器
│   └── Assets.xcassets/       # 图片资源
├── rematter.xcodeproj/
├── rematterTests/
└── rematterUITests/
```

## 快速开始

### 环境要求

- macOS + Xcode 16+
- 真机或模拟器（Core ML 推理在真机上体验更佳）

### 运行步骤

1. 克隆仓库
   ```bash
   git clone https://github.com/yinyueQvQ/rematter.git
   cd rematter
   ```

2. 用 Xcode 打开 `rematter.xcodeproj`

3. 在 **Signing & Capabilities** 中选择你自己的 Team（替换 `DEVELOPMENT_TEAM`）

4. 选择目标设备，点击 Run (⌘R)

### Core ML 模型

仓库通过 Git LFS 托管以下模型（克隆后需安装 [Git LFS](https://git-lfs.com)）：

| 文件 | 用途 | 大小 |
|------|------|------|
| `CoreML/animeganPaprika.mlmodel` | AnimeGAN 风格迁移 | ~8 MB |
| `CoreML/is-net-genral-use.mlmodel` | IS-Net 背景分割 | ~168 MB |

```bash
git lfs install
git lfs pull
```

### Stable Diffusion（可选）

SD 生图为可选功能，模型**不包含在仓库中**（体积过大）。如需启用：

1. 按 [apple/ml-stable-diffusion](https://github.com/apple/ml-stable-diffusion) 文档下载 Core ML 模型
2. 将 `stable_diffusion_models` 文件夹放入以下任一位置：
   - App Bundle 内（`rematter/stable_diffusion_models/`）
   - 设备 Documents 目录

未配置 SD 模型时，合成台会使用 AnimeGAN + IS-Net 管线，SD 不可用时会自动降级为占位图。

## 不该提交到 Git 的内容

以下内容已在 `.gitignore` 中排除：

| 类型 | 示例 |
|------|------|
| 系统文件 | `.DS_Store` |
| Xcode 用户配置 | `xcuserdata/`、`*.xcuserstate` |
| 构建产物 | `build/`、`DerivedData/` |
| 备份文件 | `*.bak` |
| 大型外部模型 | `stable_diffusion_models/` |
| 密钥与证书 | `.env`、`*.pem`、`*.p12` |

## 许可证

本项目仅供学习交流使用。Core ML 模型请遵循各自原作者的许可协议。

## 作者

[yinyueQvQ](https://github.com/yinyueQvQ)
