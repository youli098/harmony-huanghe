/**
 * 遗址数据模型（赛题一核心 schema v2 · 内容条目）
 *
 * 设计依据：赛题原文要求详情页包含「图文介绍、考古发现、历史事件、相关诗词及现代文旅信息」；
 * 收藏/笔记粒度覆盖「遗址、文物条目」与「任意内容条目」。
 * 三维度：era 年代 / type 类型 / city 城市 —— 对应 Explore 页筛选器
 */

// ===== 维度常量（筛选器数据源）=====
// 年代：赛题原文「仰韶→龙山→夏商→周→汉唐→宋」
export const ERAS: string[] = ['仰韶', '龙山', '夏商', '周', '汉唐', '宋'];
// 类型：赛题原文「都城遗址/墓葬群/窑址/古建筑」，另保留聚落遗址与石窟寺作为扩展
export const TYPES: string[] = ['都城遗址', '聚落遗址', '墓葬群', '窑址', '古建筑', '石窟寺'];
// 城市：赛题原文沿线五市（安阳不在列表内，已移除）
export const CITIES: string[] = ['三门峡', '洛阳', '郑州', '开封', '濮阳'];

/** 内容条目类型：遗址 / 文物 / 考古发现 / 历史事件 / 相关诗词 */
export type ContentKind = 'site' | 'relic' | 'discovery' | 'event' | 'poem';

/** 统一内容引用：收藏与笔记的挂载点 */
export interface ContentRef {
  kind: ContentKind;
  siteId: string;
  itemKey: string;
  title: string;
}

/** 复合键 contentKey=kind:siteId:itemKey；KV 收藏键为 `fav:` + contentKey */
export function contentKey(ref: ContentRef): string {
  return `${ref.kind}:${ref.siteId}:${ref.itemKey}`;
}

/** FNV-1a 32-bit，内容稳定 id，与数组顺序无关 */
export function stableHash(input: string): string {
  let h: number = 2166136261;
  for (let i = 0; i < input.length; i++) {
    h = h ^ input.charCodeAt(i);
    h = Math.imul(h, 16777619) >>> 0;
  }
  return h.toString(16);
}

export function discoveryItemKey(text: string): string {
  return `d${stableHash(text)}`;
}

export function eventItemKey(id: string): string {
  return `e${id}`;
}

export function poemItemKey(id: string): string {
  return `p${id}`;
}

export interface SitePoem {
  id: string;
  title: string;
  author: string;
  content: string;
  note: string;
}

export interface SiteEvent {
  id: string;
  year: string;
  title: string;
  desc: string;
}

export interface SiteTourism {
  address: string;
  openTime: string;
  ticket: string;
  level: string;
  tips: string;
}

/** 文物条目（赛题必做 2：可收藏的「文物条目」） */
export interface SiteRelic {
  id: string;
  name: string;
  summary: string;
  /** 所属遗址 id（跨站推荐回跳用） */
  siteId: string;
}

export interface Site {
  id: string;
  name: string;
  era: string;
  type: string;
  city: string;
  location: string;
  period: string;
  summary: string;
  description: string;
  discovery: string[];
  events: SiteEvent[];
  poems: SitePoem[];
  tourism: SiteTourism;
  tags: string[];
  relics: SiteRelic[];
}

export interface SitesFile {
  version: number;
  sites: Site[];
}

/** 年代在时间轴上的顺序索引（仰韶→宋） */
export function eraOrder(era: string): number {
  const idx = ERAS.indexOf(era);
  return idx >= 0 ? idx : 99;
}

/** 从站点构建各类 ContentRef */
export function siteRef(site: Site): ContentRef {
  return { kind: 'site', siteId: site.id, itemKey: site.id, title: site.name };
}

export function relicRef(site: Site, relic: SiteRelic): ContentRef {
  return { kind: 'relic', siteId: site.id, itemKey: relic.id, title: relic.name };
}

export function discoveryRef(site: Site, index: number): ContentRef {
  const raw: string | undefined = site.discovery[index];
  const text: string = raw !== undefined ? raw : '';
  const title = text.length > 18 ? `${text.substring(0, 18)}…` : text;
  return { kind: 'discovery', siteId: site.id, itemKey: discoveryItemKey(text), title: title };
}

export function eventRef(site: Site, index: number): ContentRef {
  const ev = site.events[index];
  const title = ev ? `${ev.year} ${ev.title}` : `e${index}`;
  const key = ev && ev.id !== undefined && ev.id.length > 0 ? eventItemKey(ev.id) : `e${index}`;
  return { kind: 'event', siteId: site.id, itemKey: key, title: title };
}

export function poemRef(site: Site, index: number): ContentRef {
  const p = site.poems[index];
  const title = p ? `${p.title}·${p.author}` : `p${index}`;
  const key = p && p.id !== undefined && p.id.length > 0 ? poemItemKey(p.id) : `p${index}`;
  return { kind: 'poem', siteId: site.id, itemKey: key, title: title };
}
