/**
 * 备份恢复编解码单元测试（创新拓展 2：分布式数据备份与恢复）
 * 覆盖：复合键、旧版收藏归一化、新结构幂等、缺省字段回填、完整包字段保留。
 * 冲突收敛（KVStore「最新时间戳为准」）属分布式库内部机制，需双设备集成验证，不在单测范围。
 */
import { describe, it, expect } from '@ohos/hypium';
import {
  emptyGraph, normalizeBackupPackage, normalizeFavEntry, normalizeFavId
} from '../main/ets/data/BackupCodec';
import {
  BackupPackage, FavEntry, KnowledgeGraphSnapshot, ProfileEntry
} from '../main/ets/data/UserStore';

export default function testsuite() {
  describe('BackupCodec', () => {
    it('normalizeFavId 复合键格式 kind:siteId:itemKey', 0, () => {
      expect(normalizeFavId('site', 's1', 's1')).assertEqual('site:s1:s1');
      expect(normalizeFavId('relic', 's1', 'r1')).assertEqual('relic:s1:r1');
    });

    it('旧版收藏条目归一化（id=siteId → 复合键 + title 回退）', 0, () => {
      const legacy: FavEntry = { id: 's1', ts: 123, tags: ['待实地探访'] };
      const out: FavEntry = normalizeFavEntry(legacy, 'fav:s1');
      expect(out.id).assertEqual('site:s1:s1');
      expect(out.kind).assertEqual('site');
      expect(out.siteId).assertEqual('s1');
      expect(out.itemKey).assertEqual('s1');
      expect(out.title).assertEqual('s1');
      expect(out.ts).assertEqual(123);
      expect(out.tags.length).assertEqual(1);
    });

    it('新版收藏条目幂等（归一化不改字段）', 0, () => {
      const modern: FavEntry = {
        id: 'relic:s1:r1', ts: 1, tags: [], kind: 'relic', siteId: 's1', itemKey: 'r1', title: '贾湖骨笛'
      };
      const out: FavEntry = normalizeFavEntry(modern, 'fav:relic:s1:r1');
      expect(out.id).assertEqual('relic:s1:r1');
      expect(out.kind).assertEqual('relic');
      expect(out.siteId).assertEqual('s1');
      expect(out.itemKey).assertEqual('r1');
      expect(out.title).assertEqual('贾湖骨笛');
    });

    it('缺省字段回填：schemaVersion=1 / 空集合 / 空图谱', 0, () => {
      const pkg: BackupPackage = {
        ts: 1, device: 'dev', favs: [], notes: [], coedits: [], docs: [], profile: null
      };
      const n = normalizeBackupPackage(pkg);
      expect(n.schemaVersion).assertEqual(1);
      expect(n.favs.length).assertEqual(0);
      expect(n.notes.length).assertEqual(0);
      expect(n.progresses.length).assertEqual(0);
      expect(n.graph).assertDeepEquals(emptyGraph());
    });

    it('完整备份包字段保留（收藏/笔记/共建/文档/资料/进度/图谱）', 0, () => {
      const graph: KnowledgeGraphSnapshot = {
        tags: ['石窟'], nodes: [{ siteId: 's1', title: 'S1', tags: ['石窟'], percent: 50 }], ts: 9
      };
      const profile: ProfileEntry = { avatar: '🏺', nickname: '雨', motto: 'm', ts: 8 };
      const pkg: BackupPackage = {
        schemaVersion: 1, ts: 100, device: 'phone',
        favs: [{ id: 'site:s1:s1', ts: 1, tags: ['已去过'], kind: 'site', siteId: 's1', itemKey: 's1', title: 'S1' }],
        notes: [{ id: 'n1', siteId: 's1', text: '笔记内容', ts: 2, tag: '研究资料' }],
        coedits: [{ siteId: 's1', siteName: 'S1', text: '档案补充', editor: '平板', ts: 3 }],
        docs: [{ siteId: 's1', siteName: 'S1', content: '合并文档', ts: 4 }],
        profile: profile,
        progresses: [{ siteId: 's1', percent: 60, ts: 5 }],
        graph: graph
      };
      const n = normalizeBackupPackage(pkg);
      expect(n.favs.length).assertEqual(1);
      expect(n.notes.length).assertEqual(1);
      expect(n.coedits.length).assertEqual(1);
      expect(n.docs.length).assertEqual(1);
      expect(n.progresses.length).assertEqual(1);
      expect(n.graph.nodes.length).assertEqual(1);
      expect(n.graph.tags.length).assertEqual(1);
      expect(n.profile !== null).assertTrue();
      expect(n.ts).assertEqual(100);
      expect(n.device).assertEqual('phone');
    });
  });
}
