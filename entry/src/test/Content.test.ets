/**
 * 内容与检索单元测试（赛题必做功能 1：文化资源展示与检索 + 离线内容质量）
 * 对真实预置数据（rawfile/sites.json，57 处遗址）做全量校验：
 * 字段完整性、三维度筛选、关键词检索。
 */
import { describe, beforeAll, it, expect } from '@ohos/hypium';
import { Site } from '../main/ets/model/Site';
import { SiteRepository } from '../main/ets/data/SiteRepository';
import { loadRealSites } from './TestKit';

export default function testsuite() {
  describe('ContentAndSearch', () => {
    beforeAll(async () => {
      await loadRealSites();
    });

    it('全部遗址内容字段完整（图文/考古/事件/诗词/文旅/标签/文物）', 0, () => {
      const sites: Site[] = SiteRepository.getAll();
      expect(sites.length).assertLargerOrEqual(50);
      let bad: number = 0;
      sites.forEach((s: Site) => {
        const ok: boolean = s.name.length > 0 && s.era.length > 0 && s.type.length > 0
          && s.city.length > 0 && s.location.length > 0 && s.period.length > 0
          && s.summary.length > 0 && s.description.length > 0
          && s.discovery.length > 0 && s.events.length > 0 && s.poems.length > 0
          && s.tourism.address.length > 0 && s.tags.length > 0 && s.relics.length > 0;
        if (!ok) {
          bad = bad + 1;
        }
      });
      expect(bad).assertEqual(0);
    });

    it('三维度筛选（年代/类型/城市）结果与条件一致', 0, () => {
      const all: Site[] = SiteRepository.filter('', '', '', '');
      expect(all.length).assertEqual(SiteRepository.getAll().length);

      const byEra: Site[] = SiteRepository.filter('仰韶', '', '', '');
      expect(byEra.length).assertLarger(0);
      let badEra: number = 0;
      byEra.forEach((s: Site) => {
        if (s.era !== '仰韶') {
          badEra = badEra + 1;
        }
      });
      expect(badEra).assertEqual(0);

      const byCity: Site[] = SiteRepository.filter('', '', '洛阳', '');
      expect(byCity.length).assertLarger(0);
      let badCity: number = 0;
      byCity.forEach((s: Site) => {
        if (s.city !== '洛阳') {
          badCity = badCity + 1;
        }
      });
      expect(badCity).assertEqual(0);

      const byType: Site[] = SiteRepository.filter('', '都城遗址', '', '');
      expect(byType.length).assertLarger(0);
      let badType: number = 0;
      byType.forEach((s: Site) => {
        if (s.type !== '都城遗址') {
          badType = badType + 1;
        }
      });
      expect(badType).assertEqual(0);
    });

    it('关键词检索命中名称；未知关键词零结果', 0, () => {
      const first: Site = SiteRepository.getAll()[0];
      const kw: string = first.name.substring(0, 2);
      const hits: Site[] = SiteRepository.filter('', '', '', kw);
      expect(hits.length).assertLarger(0);
      let found: boolean = false;
      hits.forEach((s: Site) => {
        if (s.id === first.id) {
          found = true;
        }
      });
      expect(found).assertTrue();
      expect(SiteRepository.filter('', '', '', '不存在的关键词xyz9527').length).assertEqual(0);
    });
  });
}
