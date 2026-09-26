---
feature: note-research-innovation
status: delivered
updated: 2026-09-14
branch: compose/note-research-innovation
commits: 1f64271..b046d16
---

# 笔记研究化创新：证据锚 + 时空双轴 + 研学足迹

## Report

**What was built** — 笔记从文本列表升级为研究构件：(1) `NoteEntry.evidence?: string[]` 证据锚，详情页写笔记可勾选本遗址 discovery/event/poem/relic 为依据，卡片展示短标题芯片，编辑弹层可增删；(2) NotesTab 增加「年代 / 城市」投影，按 ERAS/CITIES 分组；(3)「生成研学足迹」产出 `doc:trail`，按沿黄五城→年代→时间汇总全部笔记。AR / 语音 / 端侧 LLM 明确不做。

**Verification** — `docs/_check_content_item.py` PASS；NotesTab/SiteDetail/UserStore 括号平衡 0、无 `?.`/`??`；独立复审 5 项验收 PASS、critical=0；复审指出的编辑增删与证据芯片已在 `b046d16` 补齐。assembleHap：PRE-EXISTING（本会话无 hvigor CLI）。

**Journey log** —
1. 创新点收敛：排除 AR/语音/手写，锁定证据锚+双轴+足迹，与 ContentRef/分布式同构。
2. `saveNote` 第五参 optional evidence，兼容旧笔记。
3. 证据芯片用 contentKey 解析标题（discovery/event 下标 key），勿用数组下标当长期 id 的问题在足迹报告同样存在——内容重排会错位，属已知债。
4. 复审把「编辑可增删/芯片标题」当验收缺口，即使无 critical 也补实现。

## [S1] Problem

笔记与遗址档案已可按 ContentRef 挂载，但仍是「文本列表」：无法引用证据句、无法按年代/城市投影、无法生成研学路径报告。赛题要「个人学习与研究记录」，需要把笔记升级为可引用、可投影、可成文的知识构件。AR 明确不做。

## [S2] Design

### 2.1 证据锚（Claim → Evidence）

`NoteEntry` 增加：

```typescript
evidence?: string[]; // contentKey 列表，如 discovery:yangshao:d0
```

- 详情页写笔记时，列出本遗址 discovery / event / poem / relic 可勾选为「依据」
- 笔记卡片展示证据芯片（标题截断）；编辑可增删
- 兼容旧笔记（无 evidence 字段）

### 2.2 时空双轴投影

NotesTab `viewMode` 扩展为 `time | site | era | city | doc`

- **era**：按 `site.era` 分组，组内按年代序（仰韶→宋）
- **city**：按 `site.city` 分组，城市序固定 `CITIES`（沿黄五市）
- 组头显示数量；点组头可跳过（保持简单，不强制展开动画）

### 2.3 研学足迹报告

- 入口：doc 视图区「生成研学足迹」
- 规则：全部笔记按 `CITIES` 顺序 → 站内按 `eraOrder` → 每站笔记时间升序
- 产出 `DocEntry` key=`doc:trail`，结构：

```
《黄河研学足迹》
生成时间 / 笔记 N 条 / 覆盖 M 城
【三门峡】
  · 遗址名（年代）｜标签｜时间
    笔记正文
    依据：…
```

- 随分布式库同步；可再次生成覆盖

### 2.4 Out of Scope

- AR / 语音 / 手写
- 端侧 LLM
- 真实地图打点（城市分组已够路演）
- 迁移旧 noteId

## [S3] Out of Scope

见 2.4。

## Tasks

- [x] T1: 规格 — acceptance: 契约含 evidence/双轴/足迹 (covers: S2)
- [x] T2: NoteEntry.evidence + saveNote + 详情页证据勾选 — acceptance: 证据可存可展示可编辑 (covers: S2.1)
- [x] T3: NotesTab era/city 投影 — acceptance: 两视图分组正确 (covers: S2.2; depends: T2)
- [x] T4: 研学足迹报告 — acceptance: doc:trail 按五城顺序生成 (covers: S2.3; depends: T2)
- [x] T5: 验证 + 复审 — acceptance: 契约脚本/静态检查通过，复审 critical=0 (covers: S2)
