/**
 * 遗址数据模型（赛题一核心 schema v1）
 *
 * 设计依据：赛题原文要求详情页包含「图文介绍、考古发现、历史事件、相关诗词及现代文旅信息」
 * 三维度：era 年代 / type 类型 / city 城市 —— 对应 Explore 页筛选器
 */

// ===== 维度常量（筛选器数据源）=====
// 年代：赛题原文「仰韶→龙山→夏商→周→汉唐→宋」
export const ERAS: string[] = ['仰韶', '龙山', '夏商', '周', '汉唐', '宋'];
// 类型：赛题原文「都城遗址/墓葬群/窑址/古建筑」，另保留聚落遗址与石窟寺作为扩展
export const TYPES: string[] = ['都城遗址', '聚落遗址', '墓葬群', '窑址', '古建筑', '石窟寺'];
// 城市：赛题原文沿线五市（安阳不在列表内，已移除）
export const CITIES: string[] = ['三门峡', '洛阳', '郑州', '开封', '濮阳'];

export interface SitePoem {
  title: string;
  author: string;
  content: string;
  note: string;
}

export interface SiteEvent {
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
