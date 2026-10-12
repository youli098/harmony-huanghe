# -*- coding: utf-8 -*-
from pathlib import Path

p = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\model\Site.ets')
t = p.read_text(encoding='utf-8')
old = '''/** FNV-1a 32-bit，内容稳定 id，与数组顺序无关 */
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
'''
new = '''// 键算法唯一实现见 utils/ContentKey.ets；此处 re-export 保持既有 import 兼容
import { stableHash, discoveryItemKey, eventItemKey, poemItemKey } from '../utils/ContentKey';

export { stableHash, discoveryItemKey, eventItemKey, poemItemKey };
'''
if old not in t:
    raise SystemExit('block not found')
t = t.replace(old, new, 1)
# dedupe extra blank lines
while '\n\n\n\n' in t:
    t = t.replace('\n\n\n\n', '\n\n\n')
p.write_text(t, encoding='utf-8')
print('SiteEvent', 'interface SiteEvent' in t)
print('id string', 'id: string' in t)
print('function stableHash', t.count('function stableHash'))
print('brace', t.count('{') - t.count('}'))
