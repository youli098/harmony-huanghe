/**
 * 备份包编解码（纯逻辑）。
 * schemaVersion：1 = 含 progresses / graph / 内容条目级 fav/note
 */
import { ContentKind } from '../model/Site';
import {
  BackupPackage, DocEntry, FavEntry, KnowledgeGraphSnapshot, NoteEntry,
  ProfileEntry, CoEditEntry, ProgressEntry
} from '../data/UserStore';

export const BACKUP_SCHEMA_VERSION: number = 1;

export function emptyGraph(): KnowledgeGraphSnapshot {
  return { tags: [], nodes: [], ts: 0 };
}

export function normalizeFavId(kind: ContentKind, siteId: string, itemKey: string): string {
  return `${kind}:${siteId}:${itemKey}`;
}

/**
 * 旧 FavEntry（id=siteId 或缺 kind）→ 新结构。
 * fallbackKey 形如 fav:... 或 contentKey。
 */
export function normalizeFavEntry(raw: FavEntry, fallbackKey: string): FavEntry {
  const hasKind: boolean = raw.kind !== undefined && raw.siteId !== undefined && raw.itemKey !== undefined;
  const tags: string[] = raw.tags !== undefined ? raw.tags : [];
  if (hasKind) {
    const kind = raw.kind as ContentKind;
    const siteId = raw.siteId as string;
    const itemKey = raw.itemKey as string;
    const fixed: FavEntry = {
      id: normalizeFavId(kind, siteId, itemKey),
      ts: raw.ts,
      tags: tags
    };
    fixed.kind = kind;
    fixed.siteId = siteId;
    fixed.itemKey = itemKey;
    fixed.title = raw.title;
    return fixed;
  }
  let siteId: string = raw.siteId !== undefined ? raw.siteId : raw.id;
  if (fallbackKey.indexOf('fav:') === 0) {
    const rest: string = fallbackKey.substring(4);
    if (rest.indexOf(':') < 0 && rest.length > 0) {
      siteId = rest;
    }
  }
  let title: string = siteId;
  if (raw.title !== undefined && raw.title.length > 0 && raw.title !== raw.id) {
    title = raw.title;
  }
  const out: FavEntry = {
    id: normalizeFavId('site', siteId, siteId),
    ts: raw.ts,
    tags: tags
  };
  out.kind = 'site';
  out.siteId = siteId;
  out.itemKey = siteId;
  out.title = title;
  return out;
}

export interface NormalizedBackup {
  schemaVersion: number;
  ts: number;
  device: string;
  favs: FavEntry[];
  notes: NoteEntry[];
  coedits: CoEditEntry[];
  docs: DocEntry[];
  profile: ProfileEntry | null;
  progresses: ProgressEntry[];
  graph: KnowledgeGraphSnapshot;
}

/** 任意历史 BackupPackage JSON → 当前结构 */
export function normalizeBackupPackage(pkg: BackupPackage): NormalizedBackup {
  const favsRaw: FavEntry[] = pkg.favs !== undefined ? pkg.favs : [];
  const favs: FavEntry[] = [];
  for (let i = 0; i < favsRaw.length; i++) {
    favs.push(normalizeFavEntry(favsRaw[i], `fav:${favsRaw[i].id}`));
  }
  return {
    schemaVersion: pkg.schemaVersion !== undefined ? pkg.schemaVersion : 1,
    ts: pkg.ts,
    device: pkg.device,
    favs: favs,
    notes: pkg.notes !== undefined ? pkg.notes : [],
    coedits: pkg.coedits !== undefined ? pkg.coedits : [],
    docs: pkg.docs !== undefined ? pkg.docs : [],
    profile: pkg.profile !== undefined ? pkg.profile : null,
    progresses: pkg.progresses !== undefined ? pkg.progresses : [],
    graph: pkg.graph !== undefined ? pkg.graph : emptyGraph()
  };
}
