---
feature: completeness-audit
status: delivered
updated: 2026-09-14
branch: compose/completeness-audit
commits: 2c6470e..2c6470e  # docs commit 08dde58 excluded
---

# 黄河记忆 · 全项目完整性审计

## Report

**What was built** — 对照第三届河南省高校信息技术应用创新大赛赛题一与仓库现状，输出可核验的完整性审计。结论：**当前不可提交**。P0 阻塞 5 项（文物/任意条目收藏笔记、演示视频、组队、RAR 打包、命名）、P1 口径/声明问题 5 项（备份缺学习进度与知识图谱状态、包名虚假勾选、双端未实测、PPT 实拍占位）、P2 卫生项 6 项。五项必做中检索/六层档案/离线/推荐/分布式主链路代码已落地；收藏笔记粒度与备份迁移不满足赛题原文。合规红线对现有 Word/PPT/应用数据扫描命中 0。

**Verification** — `sites.json` 57 条字段与 57 插画 id 全匹配；Word 正文宋体 12pt/1.5；T10/T12–T14 待双端实测；PPT16 实拍占位；无 mp4/rar；包名双源 `com.example.huanghememory` vs 清单 `cn.huanghe.memory`；`BackupPackage` 五字段无 progress。独立复审：Correctness PASS、Codebase consistency PASS、Spec compliance 有保留（D4 原缺结论，已补扫 OK-10），critical = 0。

**Journey log** —
1. 仓库原非 git；`git init` 基线 `2c6470e`。`git worktree add` 被会话策略拒绝（共享 ref 注册表保护），降级原地分支 `compose/completeness-audit`。
2. 路演脚本 `:164`「包名已改为 cn.huanghe.memory」为假勾选——文档不可作为完成判据。
3. 学习进度走 `progress:` 同步，但不进 `BackupPackage`/`restoreLatest`——「完整迁移」在代码层未闭合。
4. 赛题 5 项主要功能在实现侧拆成 F1–F6（六层档案属功能 1），审计表需显式映射，否则复审会对齐失败。
5. 合规扫描必须覆盖 sites.json 与 UI 字符串，不能只扫 Word/PPT。

## [S1] Problem

赛题一《黄河记忆·黄河文化分布式数字档案》的仓库内宣称多处「已完成」，但提交截止前需要一份**可核验证据驱动**的缺口清单：哪些赛题必做未达标、哪些材料规格未满足、哪些工程声明与代码不一致、哪些只能线下完成。本轮交付审计报告，**不改业务代码**。

对照基准：
1. 附件《2026 年（第三届）河南省高等学校信息技术应用创新大赛通知》及附件 1 赛题一、附件 2 报名表（用户附件 PDF，10 页）
2. 仓库内 `entry/src/main/ets/**`、`entry/src/main/resources/rawfile/sites.json`、`docs/黄河记忆-设计方案.docx`、`docs/黄河记忆-路演演示文稿.pptx`、`docs/路演脚本与视频分镜.md`

## [S2] Design

### 2.1 审计维度与判定规则

| 维度 | 判定通过的条件 | 主要证据源 |
|------|----------------|------------|
| D1 赛题必做功能 | 赛题一「主要功能」5 项均有可观察实现（实现侧拆为 F1–F6：F2 六层档案隶属功能 1） | 源码 + sites.json + 设计方案 |
| D2 创新拓展功能 | 3 项加分项有实现且口径与赛题一致 | 源码 + 备份结构 |
| D3 提交材料规格 | Word/视频/PPT/打包命名满足硬性格式 | 赛题「参赛作品内容」 |
| D4 合规红线 | 材料内容零出现队名/选手/老师/院校 | 路演脚本自检 + 抽查 |
| D5 工程一致性 | 文档宣称与源码/配置一致 | 交叉比对 |
| D6 参赛流程 | 组队/报名/时间节点可执行 | 通知正文 |

**对抗性预设（Steelman）**：先假设「项目已可提交」——设计方案十章齐全、PPT 18 页、57 处档案六层字段 57/57 齐、插画 57/57 对齐、`assembleHap` 曾 BUILD SUCCESSFUL、路演脚本已列合规红线。该预设在 D1 收藏/笔记粒度、D2 备份覆盖、D3 视频与打包、D5 包名、D6 组队共 5 处被直接证伪，故**不能**判定为可提交。

### 2.2 已达标项（抽样核实）

| 编号 | 项 | 证据 | 置信 |
|------|----|------|------|
| OK-01 | 六层档案字段齐全 | `sites.json` 57/57 含 summary/description/discovery/events/poems/tourism | 【高】 |
| OK-02 | 唯一插画与 site id 对齐 | `site_${id}.jpg` 与 57 个 id 全匹配，无缺无冗 | 【高】 |
| OK-03 | 空诗词 = 0 | poems 空计数 0 | 【高】 |
| OK-04 | 三维筛选 + 关键词检索 | `ExploreTab` / `SiteRepository` 内存检索 | 【高】 |
| OK-05 | 离线全量浏览 | rawfile 预置 JSON + 图片，无网络 API 依赖 | 【高】 |
| OK-06 | 行为化推荐 | `SiteRepository.recommend` + `SiteDetail.loadBehaviorRecommend` | 【高】 |
| OK-07 | 分布式主链路代码存在 | `UserStore`：DEVICE_COLLABORATION + autoSync + dataChange + 冲突快照 | 【高】 |
| OK-08 | Word 正文格式 | 宋体 12pt（小四）+ 1.5 倍行距；章节覆盖设计思路/功能/架构/选型/测试 | 【高】 |
| OK-09 | 五城口径 | 三门峡/洛阳/郑州/开封/濮阳；分布 19/13/9/9/7 = 57 | 【高】 |
| OK-10 | D4 合规红线（现有材料） | 对 docx/pptx/sites.json/应用 ets·json 扫描「指导老师/参赛选手/领队/学院/大学/学校/队名/筑梦」等：命中 0。**尚未覆盖**未生成的视频与 RAR 文件名 | 【高】 |

### 2.3 缺口清单（按严重度）

#### P0 — 直接影响赛题必做评分或取消资格风险

| ID | 缺口 | 赛题原文依据 | 现状证据 | 置信 |
|----|------|--------------|----------|------|
| G-01 | **仅遗址级收藏，无「文物条目」** | 「支持用户收藏感兴趣的遗址、**文物条目**」 | `FavEntry.id` 即 siteId；`Site` 无文物子实体；检索占位文案写「文物」但无数据模型 | 【高】 |
| G-02 | **笔记不能挂在「任意内容条目」** | 「对**任意内容条目**添加自定义笔记」 | `NoteEntry.siteId` 仅遗址维度；详情页笔记块绑定整页遗址 | 【高】 |
| G-03 | **演示视频缺失** | mp4 ≤100MB、≤5 分钟、全方位展示功能 | 全库无 .mp4/.mov；仅有分镜脚本 | 【高】 |
| G-04 | **组队不满足报名硬条件** | 2–3 名选手 + 1–2 名指导老师，不得跨校 | 路演清单自记「当前仅 1 人，阻塞报名」 | 【高】 |
| G-05 | **作品 RAR 未打包** | 命名「赛题序号+赛题名称+XX 学校团队名称」 | 无 .rar；且校队名只能出现在**文件名** | 【高】 |

#### P1 — 必做/加分口径未闭合或声明虚假

| ID | 缺口 | 赛题原文依据 | 现状证据 | 置信 |
|----|------|--------------|----------|------|
| G-06 | **备份包未覆盖学习进度** | 加分项 2：收藏、笔记、主题标签及知识图谱「完整迁移与一键恢复」；必做 3 明确进度随收藏/笔记同步 | `BackupPackage` 仅 favs/notes/coedits/docs/profile；`ProgressEntry` 在 `progress:` 前缀同步但**不进备份**；`restoreLatest` 亦不还原 progress | 【高】 |
| G-07 | **知识图谱未作为可迁移状态** | 同上「知识图谱…完整迁移」 | 图谱由 `SiteDetail.graphNodes()` 静态推导；备份无 graph/主题索引字段。若口径定义为「主题标签衍生」，则 G-06 修好后可宣称覆盖，但**当前文档未定义该口径** | 【中】 |
| G-08 | **包名与清单宣称不一致** | 分布式 `createDeviceManager(bundleName)` 必须与应用一致 | `AppScope/app.json5` = `com.example.huanghememory`；`UserStore.ets:7` 模块级 `const BUNDLE_NAME` 同值；`docs/路演脚本与视频分镜.md:164` 勾选「包名已改为 cn.huanghe.memory」——**该勾选为假** | 【高】 |
| G-09 | **双端分布式专项 T10–T14 未实测** | 必做 3 是核心评分项 | Word 测试表 T10/T12/T13/T14 =「待双端实测确认」；PPT 第 17 页「下一步」仍列该项 | 【高】 |
| G-10 | **PPT 实拍占位未替换** | 演示文稿需图文并茂、对应讲解 ≤10 分钟 | 第 16 页仍为「【实拍占位】双设备并排录屏」；清单要求第 7/8/9 页换真机/模拟器截图 | 【高】 |

#### P2 — 工程卫生与数据债务（不直接扣功能分，但损害可信度）

| ID | 缺口 | 现状证据 | 置信 |
|----|------|----------|------|
| G-11 | `sites.json` 的 `image` 字段 57/57 空串 | UI 实际用 `site_${id}.jpg` 约定，字段成死数据，模型注释未说明 | 【高】 |
| G-12 | 根目录 17 个 `generated-*.png` 临时图 | 已加入 `.gitignore`，但工作区仍脏；与交付无关 | 【高】 |
| G-13 | `signingConfigs: []` | 仅有 unsigned HAP；真机/分布式调试需 IDE 签名（文档已知，属预期） | 【高】 |
| G-14 | 非 git 仓库 → 本次才 `git init` | 基线 `2c6470e`；`git worktree add` 被会话策略拒绝，降级为原地分支 `compose/completeness-audit` | 【高】 |
| G-15 | `docs/` 混入大量一次性脚本与调试截图 | `_*.py`、`_*.png` 与正式交付物（docx/pptx/脚本）同级，提交包若误打包 docs 会膨胀且含调试痕迹 | 【中】 |
| G-16 | UserStore 注释与实现微漂移 | 注释写 `progress:{siteId} -> number 字符串`，实际存 `ProgressEntry` JSON | 【中】 |

### 2.4 缺口与赛题条款映射

```mermaid
flowchart LR
  subgraph 必做
    F1[展示检索]
    F2[六层档案]
    F3[收藏笔记]
    F4[分布式同步]
    F5[离线浏览]
    F6[智能推荐]
  end
  subgraph 加分
    B1[主题知识库]
    B2[备份恢复]
    B3[多端协同]
  end
  subgraph 材料
    M1[Word]
    M2[Video]
    M3[PPT]
    M4[RAR命名]
  end
  F3 -->|缺文物/任意条目| G01[G-01 G-02]
  F2 --- F1
  F4 -->|未双端实测| G09[G-09]
  B2 -->|缺 progress/图谱状态| G06[G-06 G-07]
  M2 -->|文件不存在| G03[G-03]
  M3 -->|实拍占位| G10[G-10]
  M4 -->|未打包| G05[G-05]
```

### 2.5 修复优先级建议（本轮不实施，供下轮 compose 使用）

1. **必须先做（阻塞参赛）**：G-04 组队与报名材料；G-03 录制剪辑视频；G-05 按命名规范打 RAR。
2. **应立刻改代码（评分口径）**：G-01/G-02 扩展文物或「内容条目」维度的收藏与笔记；G-06/G-07 备份补 progress 并书面定义知识图谱迁移口径；G-08 统一包名为 `cn.huanghe.memory`（或撤销文档虚假勾选）。
3. **提交前闭环**：G-09 双端实测回填 T10–T14；G-10 替换 PPT 占位图。
4. **卫生项**：G-11/G-12/G-15/G-16。

### 2.6 时间盒（来自通知，独立复核）

| 节点 | 日期 | 置信 |
|------|------|------|
| 报名截止 | 2026-10-30 | 【高】 |
| 作品提交截止 | 2026-11-06 | 【高】 |
| 比赛 | 2026-11-13～14，河南财经政法大学（郑东新区） | 【高】 |
| 报名邮箱 | mfjy2018@126.com | 【高】 |
| 作品 QQ 群 | 1072547911 | 【高】 |

## [S3] Out of Scope

- 不修改业务代码、不改 sites.json、不重生成 docx/pptx
- 不录制/剪辑演示视频，不组建参赛队，不代填报名表盖章
- 不做双端真机/模拟器组网实测
- 不处理签名证书与应用市场上架

## Tasks

- [x] T1: 对照赛题通知与源码完成完整性审计 — acceptance: 缺口表覆盖 D1–D6 且每条含证据与置信 (covers: S2)
- [x] T2: 确认修复范围与工作区策略 — acceptance: 用户选定只出报告 + git 工作区方案 (covers: S2)
- [x] T3: 写入本审计报告 — acceptance: `docs/compose/spec/completeness-audit.md` 含 S1–S3 与缺口表 (covers: S2)
- [x] T5: 核验审计报告事实与引用 — acceptance: 每条 P0/P1 可用源码或通知原文复核 (covers: S2; depends: T3)
- [x] T6: 独立复审并交付报告 — acceptance: 复审结论分合规/正确/一致性三栏，critical 清零或记录分歧 (covers: S2; depends: T5)
