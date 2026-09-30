/**
 * 内容引用纯逻辑（无 UI、无 Site 依赖，可单测）。
 * contentKey = kind:siteId:itemKey
 * itemKey：
 *   site → siteId；relic → relic.id
 *   discovery → d{hash(text)}；event → e{id}；poem → p{id}
 * 兼容旧键 d0/e0/p0（按下标回退由 NotesTab.evidenceLabel 处理，仅限纯数字后缀）。
 */
export type ContentKindName = 'site' | 'relic' | 'discovery' | 'event' | 'poem';

export interface ParsedContentKey {
  kind: string;
  siteId: string;
  itemKey: string;
}

/** FNV-1a 32-bit，唯一实现 */
export function stableHash(input: string): string {
  let h: number = 2166136261;
  for (let i = 0; i < input.length; i++) {
    h = h ^ input.charCodeAt(i);
    h = Math.imul(h, 16777619) >>> 0;
  }
  return h.toString(16);
}

export function formatContentKey(kind: string, siteId: string, itemKey: string): string {
  return `${kind}:${siteId}:${itemKey}`;
}

export function parseContentKey(key: string): ParsedContentKey | null {
  const i1 = key.indexOf(':');
  if (i1 < 0) {
    return null;
  }
  const kind = key.substring(0, i1);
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

export function shortTitle(text: string, maxLen: number): string {
  if (text.length <= maxLen) {
    return text;
  }
  return `${text.substring(0, maxLen)}…`;
}
