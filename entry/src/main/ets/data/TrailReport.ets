/**
 * 研学足迹报告生成（纯逻辑）。
 * 排序：沿黄五城 CITIES 序 → 站内 eraOrder → 站内 ts 升序
 */
import { Site, eraOrder, CITIES } from '../model/Site';
import { NoteEntry } from './UserStore';

export interface TrailReportResult {
  content: string;
  cityCount: number;
  noteCount: number;
}

export interface TrailSiteInfo {
  id: string;
  name: string;
  era: string;
  city: string;
}

function p2(v: number): string {
  return v < 10 ? `0${v}` : `${v}`;
}

function fmtTime(ts: number): string {
  const d = new Date(ts);
  return `${d.getFullYear()}-${p2(d.getMonth() + 1)}-${p2(d.getDate())} ${p2(d.getHours())}:${p2(d.getMinutes())}`;
}

export function buildTrailReport(
  notes: NoteEntry[],
  resolve: (siteId: string) => TrailSiteInfo | null
): TrailReportResult {
  const now = new Date();
  let content = '《黄河研学足迹》\n';
  content += `生成于 ${now.getFullYear()}-${p2(now.getMonth() + 1)}-${p2(now.getDate())} ${p2(now.getHours())}:${p2(now.getMinutes())}\n`;
  content += `笔记 ${notes.length} 条 · 覆盖沿黄五城见下文\n`;
  content += '━━━━━━━━━━━━━━━━\n\n';
  let cityCount = 0;
  CITIES.forEach((city: string) => {
    const cityNotes: NoteEntry[] = [];
    notes.forEach((n: NoteEntry) => {
      const s = resolve(n.siteId);
      if (s && s.city === city) {
        cityNotes.push(n);
      }
    });
    if (cityNotes.length === 0) {
      return;
    }
    cityCount += 1;
    content += `【${city}】\n`;
    const bySite = new Map<string, NoteEntry[]>();
    cityNotes.forEach((n: NoteEntry) => {
      const arr = bySite.get(n.siteId);
      if (arr) {
        arr.push(n);
      } else {
        bySite.set(n.siteId, [n]);
      }
    });
    const siteIds: string[] = [];
    bySite.forEach((v: NoteEntry[], k: string) => {
      siteIds.push(k);
    });
    siteIds.sort((a: string, b: string) => {
      const sa = resolve(a);
      const sb = resolve(b);
      const ea = sa ? eraOrder(sa.era) : 99;
      const eb = sb ? eraOrder(sb.era) : 99;
      return ea - eb;
    });
    siteIds.forEach((sid: string) => {
      const s = resolve(sid);
      const name = s ? s.name : sid;
      const era = s ? s.era : '';
      const list = bySite.get(sid);
      if (!list) {
        return;
      }
      list.sort((x: NoteEntry, y: NoteEntry) => x.ts - y.ts);
      content += `  · ${name}（${era}）\n`;
      list.forEach((n: NoteEntry) => {
        const target = n.title !== undefined && n.title.length > 0 ? ` → ${n.title}` : '';
        content += `    【${n.tag}】${target} ${n.text}\n      —— ${fmtTime(n.ts)}\n`;
        if (n.evidence !== undefined && n.evidence.length > 0) {
          content += `      关联材料：${n.evidence.length} 条\n`;
        }
      });
      content += '\n';
    });
  });
  content += `\n— 共 ${cityCount} 座沿黄城市 —\n`;
  const result: TrailReportResult = {
    content: content,
    cityCount: cityCount,
    noteCount: notes.length
  };
  return result;
}

export function trailResolver(site: Site | undefined): TrailSiteInfo | null {
  if (!site) {
    return null;
  }
  const info: TrailSiteInfo = {
    id: site.id,
    name: site.name,
    era: site.era,
    city: site.city
  };
  return info;
}
