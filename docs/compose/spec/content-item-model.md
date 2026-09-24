---
feature: content-item-model
status: in-progress
updated: 2026-09-14
branch: compose/content-item-model
commits: 
---

# 内容条目模型 · 文物/任意条目收藏笔记 + 备份闭环 + 包名统一

## Report

## [S1] Problem

赛题一要求：收藏「遗址、**文物条目**」；对「**任意内容条目**」加笔记；推荐「遗址**或文物**」；主题归类覆盖文物；备份完整迁移「收藏、笔记、主题标签及**知识图谱**」；学习进度属同步对象却不在备份内。当前仅有遗址级收藏/笔记，`BackupPackage` 无 progress/graph，包名 `com.example.huanghememory` 与文档宣称 `cn.huanghe.memory` 矛盾。

## [S2] Design

### 2.1 内容条目 ContentRef

```typescript
export type ContentKind = 'site' | 'relic' | 'discovery' | 'event' | 'poem';

export interface ContentRef {
  kind: ContentKind;
  siteId: string;
  itemKey: string; // site: siteId | relic: relic.id | discovery: `d${i}` | event: `e${i}` | poem: `p${i}`
  title: string;   // 展示名（遗址名 / 文物名 / 条目摘要）
}
```

- **site**：整处遗址（兼容旧 `fav:{siteId}`）
- **relic**：`Site.relics[]` 中的文物条目
- **discovery / event / poem**：详情页六层中的可指句子条（0-based index）
- tourism 整块不作为笔记锚点（赛题「任意内容条目」覆盖资源条目，文旅信息属服务字段）——若后续需要可扩 `kind`

### 2.2 文物数据

`Site` 增加：

```typescript
export interface SiteRelic {
  id: string;      // 站内唯一 `${siteId}_r${n}`
  name: string;
  summary: string;
}
```

`sites.json` 每遗址 2–3 条 `relics`，名称/摘要基于该遗址类型、年代与 discovery 口径生成，禁止编造具体考古编号以外的「馆藏编号」。

### 2.3 用户数据契约（UserStore）

| 对象 | 变更 |
|------|------|
| `FavEntry` | `id` 改为复合键 `${kind}:${siteId}:${itemKey}`；新增 `kind/siteId/itemKey/title`；保留 `ts/tags` |
| `NoteEntry` | 新增 `kind/itemKey/title`；保留 `id/siteId/text/ts/tag` |
| `ProgressEntry` | 不变（仍 site 级学习进度） |
| `KnowledgeGraphSnapshot` | **新增**：`tags: string[]` + `nodes: {siteId,title,tags,percent}[]` + `ts` |
| `BackupPackage` | **新增** `progresses: ProgressEntry[]` 与 `graph: KnowledgeGraphSnapshot` |

**KV Key**

```
fav:{kind}:{siteId}:{itemKey}   -> FavEntry
  兼容读取旧 fav:{siteId} 视为 kind=site,itemKey=siteId
note:{noteId}                   -> NoteEntry（内嵌 ContentRef 字段）
progress:{siteId}               -> ProgressEntry JSON
graph:snapshot                  -> KnowledgeGraphSnapshot JSON（主题标签索引 + 节点状态）
profile:local / coedit: / doc: / backup:  不变
```

**备份/恢复**

- `backupAll()`：打包 favs + notes + coedits + docs + profile + **progresses** + **graph**（graph 由当前 favs/progresses/tags 派生快照，一并落库）
- `restoreLatest()`：还原上述全部；旧包无 `progresses/graph` 时跳过并降级计数
- 冲突：仍以记录 `ts` 最新者胜出（KV 版本收敛）

### 2.4 推荐扩展

`SiteRepository.recommend` 保持遗址排序；`SiteDetail` 关联推荐区增加「相关文物」：取 top 推荐遗址的前 1–2 件 `relics`，可点进所属遗址。评分规则不变。

### 2.5 包名

`AppScope/app.json5` 的 `bundleName` 与 `UserStore` 的 `BUNDLE_NAME` **统一为** `cn.huanghe.memory`。

### 2.6 UI 契约

| 页面 | 行为 |
|------|------|
| SiteDetail | 遗址整页收藏/笔记（kind=site）保留；discovery/event/poem/relic 条目右侧提供「收藏」「笔记」入口；笔记表单带上 ContentRef |
| MineTab | 收藏列表显示 kind 徽章与 title；标签筛选含自定义主题 |
| NotesTab | 列表显示目标 title；筛选/排序/合并逻辑兼容新字段（按 siteId 聚合合并仍可用） |
| ExploreTab | 关键词命中 relic.name/summary |
| 同步面板 | 备份摘要含进度条数与图谱节点数 |

### 2.7 测试边界

- 无现成单测框架；以 `hvigor`/`assembleHap` 编译通过 + 静态断言脚本（键格式、BackupPackage 字段、sites relics 覆盖率、包名唯一）为验收
- 双端同步不在本轮（保持 T10–T14 待实测口径）

## [S3] Out of Scope

- 演示视频、组队报名、RAR 打包
- 双端真机组网实测
- 签名证书
- tourism 子条目笔记
- 重写推荐算法本身

## Tasks

- [ ] T1: 写入本规格 — acceptance: 契约覆盖 ContentRef/relics/BackupPackage/包名 (covers: S2)
- [ ] T2: 扩展 Site/ContentRef/UserStore 并统一包名 — acceptance: 类型与 KV 契约落地，`BUNDLE_NAME=cn.huanghe.memory` (covers: S2.1–2.3, 2.5)
- [ ] T3: sites.json 为 57 遗址补 relics — acceptance: 每站 ≥2 条，id 唯一，加载无空 name (covers: S2.2)
- [ ] T4: SiteDetail 任意条目收藏/笔记 — acceptance: site/relic/discovery/event/poem 均可收藏与笔记 (covers: S2.6; depends: T2, T3)
- [ ] T5: Mine/Notes/Explore/推荐/备份 UI 闭环 — acceptance: 列表展示 title/kind，备份含 progresses+graph，推荐含相关文物 (covers: S2.4, 2.6; depends: T2)
- [ ] T6: 构建验证 + 静态契约检查 — acceptance: assembleHap 成功；契约脚本全绿 (covers: S2.7; depends: T2–T5)
- [ ] T7: 独立复审 — acceptance: Spec/Correctness/Consistency 三栏结论，critical 清零 (covers: S2; depends: T6)
