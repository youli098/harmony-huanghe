# 申忆 — 黄河文化分布式数字档案

> HarmonyOS（开源鸿蒙）应用 · bundleName `cn.huanghe.memory` · versionName 1.0.0
> 河南省高校信创大赛 · 开源鸿蒙赛题一「黄河记忆」参赛作品

「申忆」是一款黄河文化数字档案 App：把黄河流域 57 处遗址的图文、考古发现、历史事件、诗词、文旅信息、文物与标签结构化沉淀为可浏览、可检索、可收藏、可共建的数字档案，并通过鸿蒙分布式能力在手机 / 平板之间同步收藏与笔记。

---

## 功能概览

| 模块 | 说明 |
|------|------|
| 首页 `HomeTab` | 推荐卡片流（懒加载 List + LazyForEach），毛玻璃卡片视觉 |
| 探索 `ExploreTab` | 三维度筛选（年代 / 类型 / 城市）+ 关键词检索 |
| 地图 `MapWidget` / `CityPage` | 手绘风黄河遗址分布图，按城市聚落浏览 |
| 详情 `SiteDetail` | 遗址图文、考古发现、历史事件、诗词、文旅、文物、章节条导航 |
| 笔记 `NotesTab` | 遗址随笔，与收藏一同参与分布式同步 |
| 我的 `MineTab` | 收藏、共建记录、文档资料、探索进度、知识图谱 |
| 知识图谱 `GraphCanvas` | Canvas 手绘知识图谱（极简金弧风格），中心节点 + 遗址关系网 |
| 推荐算法 | 可解释推荐：打分权重 = 标签重合(5) > 同年代(3) > 同城市(2) > 同类型(1) > 无关(0)，行为加成封顶 4 分，理由行与打分维度一一对应 |
| 分布式同步 | `DISTRIBUTED_DATASYNC` 权限 + ArkData KVStore，手机 ↔ 平板同步收藏与笔记 |
| 备份恢复 `BackupCodec` | 备份包含收藏 / 笔记 / 共建 / 文档 / 资料 / 进度 / 图谱全字段，幂等归一化 + 旧版兼容 |

---

## 技术栈

- **语言 / UI**：ArkTS + ArkUI（声明式）
- **工程模型**：hvigor 构建，`modelVersion 26.0.0`
- **目标设备**：phone / tablet
- **测试框架**：@ohos/hypium 1.0.25（+ hamock 1.0.0）
- **数据**：`entry/src/main/resources/rawfile/sites.json` — 57 处黄河遗址，字段：`id / name / era / type / city / location / period / summary / description / discovery / events / poems / tourism / tags / relics`

---

## 目录结构

```
harmony_huanghe/
├── AppScope/                  # 应用级配置（app.json5 / 应用名「申忆」）
├── entry/src/main/ets/
│   ├── pages/                 # Index / HomeTab / ExploreTab / MapWidget /
│   │                          # CityPage / SiteDetail / NotesTab / MineTab
│   ├── components/            # GraphCanvas（知识图谱）/ VecIcons
│   ├── data/                  # SiteRepository / SiteDataSource / SiteIcon /
│   │                          # UserStore / BackupCodec / TrailReport
│   ├── model/Site.ets         # 遗址数据模型
│   ├── theme/                 # Theme / Motion（视觉与动效规范）
│   ├── utils/                 # Logger / ContentKey / SharedNav
│   └── entryability/          # EntryAbility / EntryBackupAbility
├── entry/src/main/resources/rawfile/sites.json   # 57 处遗址内容库
├── entry/src/test/            # hypium 单元测试（3 组 14 用例）
└── docs/                      # 设计方案 / 路演 PPT / 测试执行记录 / 素材
```

---

## 构建

DevEco Studio 直接打开工程即可。命令行构建（Windows / Git-Bash）：

```bash
export DEVECO_SDK_HOME="D:/devexo/DevEco Studio/sdk"
node "D:/devexo/DevEco Studio/tools/hvigor/bin/hvigorw.js" \
  --mode module -p module=entry@default -p product=default \
  assembleHap --no-daemon
```

产物：`entry/build/default/outputs/default/`。注意：hvigor 输出重定向到文件再 grep，勿直接接管道。

## 测试

单元测试位于 `entry/src/test/`：

| 测试组 | 覆盖 | 用例数 |
|--------|------|--------|
| RecommendAlgorithm | 打分权重序 / 排除自身与已收藏 / topN 截断 / 行为加成封顶 / 可解释理由 | 6 |
| BackupCodec | 复合键归一化 / 旧版条目迁移 / 幂等 / 缺省回填 / 全字段保留 | 5 |
| ContentAndSearch | 内容字段完整 / 三维度筛选 / 关键词检索 | 3 |

**当前结果：14 / 14 全部通过**（记录见 `docs/测试执行记录.txt`）。在 DevEco Studio 中右键测试文件运行；命令行可用本地 hypium 真实执行器（DevEco 自带 TS 转译 + 真实 hypium 库）。

---

## 已知限制

- **分布式同步需真机验证**：模拟器的 ArkData 分布式能力官方不支持，双机同步需真机（或真机 + 平板）联调；代码路径完整保留，路演演示时说明模拟器限制。
- **冲突收敛**：KVStore 版本机制负责多端写入收敛，属双设备集成测试范畴，未纳入纯逻辑单测。

---

## 竞赛与交付

- 赛题：开源鸿蒙赛题一「黄河记忆」
- 交付三件套（设计方案 docx / 路演 PPT / 演示视频）在仓库外独立维护，不随工程提交
- 提交材料红线：**不得出现校名 / 队名 / 指导老师 / 选手姓名**
