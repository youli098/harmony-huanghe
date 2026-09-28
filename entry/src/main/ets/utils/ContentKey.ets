/**
 * 内容引用纯逻辑（无 UI、无 this，可单测）。
 * contentKey = kind:siteId:itemKey
 * itemKey 约定：
 *   site      → siteId
 *   relic     → relic.id
 *   discovery → d{hash(text)}   （与数组顺序无关）
 *   event     → e{id}           （sites.json event.id）
 *   poem      → p{id}           （sites.json poem.id）
 * 兼容旧键：d{index}/e{index}/p{index}，解析时按下标回退。
 */
import { ContentKind, Site } from '../model/Site';

export interface ParsedContentKey {
  kind: ContentKind;
  siteId: string;
  itemKey: string;
}

/** FNV-1a 32-bit，稳定、无依赖 */
export function stableHash(input: string): string {
  let h: number = 2166136261;
  for (let i = 0; i < input.length; i++) {
    h = h ^ input.charCodeAt(i);
    h = Math.imul(h, 16777619) >>> 0;
  }
  return h.toString(16);
}

export function formatContentKey(kind: ContentKind, siteId: string, itemKey: string): string {
  return `${kind}:${siteId}:${itemKey}`;
}

export function parseContentKey(key: string): ParsedContentKey | null {
  const i1 = key.indexOf(':');
  if (i1 < 0) {
    return null;
  }
  const kind = key.substring(0, i1) as ContentKind;
  const rest = key.substring(i1 + 1);
  const i2 = rest.indexOf(':');
  if (i2 < 0) {
    return null;
  }
  return {
    kind: kind,
    siteId: rest.substring(0, i2),
    itemKey: rest.substring(i2 + 1)
  };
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

export function relicItemKey(id: string): string {
  return id;
}

/** 截断短标题 */
export function shortTitle(text: string, maxLen: number): string {
  if (text.length <= maxLen) {
    return text;
  }
  return `${text.substring(0, maxLen)}…`;
}

/**
 * 依据 contentKey 解析展示标题。
 * 新键：按 id/hash；旧键 d0/e0/p0：按下标。
 */
export function resolveContentTitle(key: string, site: Site | null): string {
  if (!site) {
    return key;
  }
  const parsed = parseContentKey(key);
  if (!parsed) {
    return key;
  }
  const itemKey = parsed.itemKey;
  if (parsed.kind === 'site') {
    return site.name;
  }
  if (parsed.kind === 'relic') {
    for (let i = 0; i < site.relics.length; i++) {
      if (site.relics[i].id === itemKey) {
        return site.relics[i].name;
      }
    }
    return itemKey;
  }
  if (parsed.kind === 'discovery') {
    // 新：d{hash}
    for (let i = 0; i < site.discovery.length; i++) {
      if (discoveryItemKey(site.discovery[i]) === itemKey) {
        return shortTitle(site.discovery[i], 12);
      }
    }
    // 旧：d{index}
    if (itemKey.indexOf('d') === 0) {
      const idx = parseInt(itemKey.substring(1), 10);
      if (idx >= 0 && idx < site.discovery.length) {
        return shortTitle(site.discovery[idx], 12);
      }
    }
    return itemKey;
  }
  if (parsed.kind === 'event') {
    for (let i = 0; i < site.events.length; i++) {
      const ev = site.events[i];
      const evId = ev.id !== undefined && ev.id.length > 0 ? eventItemKey(ev.id) : `e${i}`;
      if (evId === itemKey) {
        return `${ev.year} ${ev.title}`;
      }
    }
    if (itemKey.indexOf('e') === 0) {
      const idx = parseInt(itemKey.substring(1), 10);
      if (idx >= 0 && idx < site.events.length) {
        return `${site.events[idx].year} ${site.events[idx].title}`;
      }
    }
    return itemKey;
  }
  if (parsed.kind === 'poem') {
    for (let i = 0; i < site.poems.length; i++) {
      const p = site.poems[i];
      const pId = p.id !== undefined && p.id.length > 0 ? poemItemKey(p.id) : `p${i}`;
      if (pId === itemKey) {
        return p.title;
      }
    }
    if (itemKey.indexOf('p') === 0) {
      const idx = parseInt(itemKey.substring(1), 10);
      if (idx >= 0 && idx < site.poems.length) {
        return site.poems[idx].title;
      }
    }
    return itemKey;
  }
  return itemKey;
}
