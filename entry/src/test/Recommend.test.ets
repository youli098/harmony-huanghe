/**
 * 推荐算法单元测试（赛题必做功能 5：智能关联推荐 + 可解释推荐）
 * 覆盖：打分权重序、排除自身/已收藏、topN 截断、行为加成与封顶、理由文本与打分维度一致。
 * 每个用例自带独立 fixture 宇宙（loadFromJson 整体替换全局数据），用例间互不干扰。
 */
import { describe, it, expect } from '@ohos/hypium';
import { Site } from '../main/ets/model/Site';
import { SiteRepository, BehaviorHint } from '../main/ets/data/SiteRepository';

function site(id: string, era: string, city: string, type: string, tags: string[]): Site {
  return {
    id: id, name: id, era: era, type: type, city: city,
    location: 'loc', period: 'p', summary: 's', description: 'd',
    discovery: ['d1'],
    events: [{ id: 'e1', year: 'Y', title: 't', desc: 'dd' }],
    poems: [{ id: 'p1', title: 'pt', author: 'au', content: 'c', note: 'n' }],
    tourism: { address: 'a', openTime: 'o', ticket: 't', level: 'l', tips: 'ti' },
    tags: tags,
    relics: [{ id: 'r1', name: 'r', summary: 'rs', siteId: id }]
  };
}

function loadUniverse(list: Site[]): void {
  SiteRepository.loadFromJson(JSON.stringify({ version: 1, sites: list }));
}

function ids(rec: Site[]): string[] {
  const out: string[] = [];
  rec.forEach((s: Site) => {
    out.push(s.id);
  });
  return out;
}

export default function testsuite() {
  describe('RecommendAlgorithm', () => {
    it('打分权重序：标签重合(5)>同年代(3)>同城市(2)>同类型(1)>无关(0)', 0, () => {
      loadUniverse([
        site('A', 'E1', 'C1', 'T1', ['g1', 'g2']),
        site('B', 'E1', 'C2', 'T2', []),
        site('C', 'E2', 'C1', 'T2', []),
        site('D', 'E2', 'C2', 'T1', []),
        site('E', 'E2', 'C2', 'T1', ['g1', 'g2']),
        site('F', 'E3', 'C3', 'T3', [])
      ]);
      const rec: Site[] = SiteRepository.recommend(SiteRepository.getById('A') as Site, 5);
      expect(ids(rec)).assertDeepEquals(['E', 'B', 'C', 'D', 'F']);
    });

    it('推荐结果排除自身与已收藏条目', 0, () => {
      loadUniverse([
        site('A', 'E1', 'C1', 'T1', []),
        site('B', 'E1', 'C2', 'T2', []),
        site('C', 'E2', 'C1', 'T2', [])
      ]);
      const hint: BehaviorHint = { favIds: ['B'], viewedIds: [] };
      const rec: Site[] = SiteRepository.recommend(SiteRepository.getById('A') as Site, 10, hint);
      expect(ids(rec)).assertDeepEquals(['C']);
    });

    it('topN 截断生效', 0, () => {
      loadUniverse([
        site('A', 'E1', 'C1', 'T1', []),
        site('B', 'E1', 'C2', 'T2', []),
        site('C', 'E2', 'C1', 'T2', []),
        site('D', 'E2', 'C2', 'T2', [])
      ]);
      const rec: Site[] = SiteRepository.recommend(SiteRepository.getById('A') as Site, 2);
      expect(rec.length).assertEqual(2);
      expect(ids(rec)).assertDeepEquals(['B', 'C']);
    });

    it('行为加成生效且封顶4分（收藏再多不淹没站点相似度）', 0, () => {
      loadUniverse([
        site('A', 'E1', 'C1', 'T1', ['g1', 'g2']),
        site('Y', 'E1', 'C1', 'T1', ['g1', 'g2']),
        site('X', 'E1', 'C5', 'T5', []),
        site('G', 'E4', 'C4', 'T4', []),
        site('F1', 'E4', 'C4', 'T4', []),
        site('F2', 'E4', 'C4', 'T4', []),
        site('F3', 'E4', 'C4', 'T4', []),
        site('F4', 'E4', 'C4', 'T4', [])
      ]);
      // G 无任何属性相似度(0)，4 个同维度收藏各加 2+1.5+1=4.5 → 18，封顶 4；
      // 若不封顶 G=18 会排到 Y(10) 前——断言 Y 第一即验证封顶
      const hint: BehaviorHint = { favIds: ['F1', 'F2', 'F3', 'F4'], viewedIds: [] };
      const rec: Site[] = SiteRepository.recommend(SiteRepository.getById('A') as Site, 10, hint);
      const order: string[] = ids(rec);
      expect(order[0]).assertEqual('Y');
      expect(order[1]).assertEqual('G');
      expect(order.indexOf('G') < order.indexOf('X')).assertTrue();
    });

    it('推荐理由与打分维度一一对应（可解释推荐）', 0, () => {
      loadUniverse([
        site('A', 'E1', 'C1', 'T1', ['g1', 'g2']),
        site('B', 'E1', 'C2', 'T2', []),
        site('C', 'E2', 'C1', 'T2', []),
        site('D', 'E2', 'C2', 'T1', []),
        site('E', 'E2', 'C2', 'T1', ['g1', 'g2']),
        site('F', 'E3', 'C3', 'T3', [])
      ]);
      const a: Site = SiteRepository.getById('A') as Site;
      expect(SiteRepository.explain(a, SiteRepository.getById('B') as Site)).assertEqual('同属E1');
      expect(SiteRepository.explain(a, SiteRepository.getById('C') as Site)).assertEqual('同在C1');
      expect(SiteRepository.explain(a, SiteRepository.getById('D') as Site)).assertEqual('同为T1');
      expect(SiteRepository.explain(a, SiteRepository.getById('E') as Site)).assertContain('共同标签：g1、g2');
      expect(SiteRepository.explain(a, SiteRepository.getById('F') as Site)).assertEqual('跨时期关联线索');
    });

    it('行为命中时理由标注「结合你的收藏与浏览」', 0, () => {
      loadUniverse([
        site('A', 'E1', 'C1', 'T1', []),
        site('G', 'E4', 'C4', 'T4', []),
        site('F1', 'E5', 'C5', 'T4', [])
      ]);
      const hint: BehaviorHint = { favIds: ['F1'], viewedIds: [] };
      const reason: string = SiteRepository.explain(
        SiteRepository.getById('A') as Site, SiteRepository.getById('G') as Site, hint);
      expect(reason).assertContain('结合你的收藏与浏览');
    });
  });
}
