import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { Site, SitesFile, eraOrder } from '../model/Site';
import { logInfo, logError } from '../utils/Logger';

/**
 * 内容仓库：应用启动时从 rawfile 加载预置 JSON（离线可用，赛题硬性要求），
 * 常驻内存做检索（20 条量级无需 RDB，内存过滤毫秒级完成）。
 *
 * ArkTS 限制：static 方法内不允许 this（arkts-no-standalone-this），
 * 所以存储用模块级变量，方法内直接引用，不经过 this。
 */

interface Scored {
  s: Site;
  score: number;
}

/** 用户行为线索（赛题必做 5 要求推荐基于收藏与浏览行为） */
export interface BehaviorHint {
  favIds: string[];
  viewedIds: string[];
}

let sites: Site[] = [];
let loaded: boolean = false;

export class SiteRepository {
  static async load(ctx: common.UIAbilityContext): Promise<void> {
    if (loaded) {
      return;
    }
    try {
      const raw: Uint8Array = await ctx.resourceManager.getRawFileContent('sites.json');
      const decoder: util.TextDecoder = util.TextDecoder.create('utf-8');
      const text: string = decoder.decodeToString(raw);
      SiteRepository.loadFromJson(text);
    } catch (e) {
      logError('load sites.json failed', e as Error);
      throw new Error('预置内容加载失败，请重装应用');
    }
  }

  /** 从 JSON 文本装载：load 与单元测试共用同一条解析/校验路径 */
  static loadFromJson(text: string): void {
    const file: SitesFile = JSON.parse(text) as SitesFile;
    if (file === undefined || file.sites === undefined || file.sites.length === 0) {
      throw new Error('sites.json 结构无效');
    }
    sites = file.sites;
    loaded = true;
    logInfo(`SiteRepository loaded: ${sites.length} sites`);
  }

  static isLoaded(): boolean {
    return loaded;
  }

  static getAll(): Site[] {
    return sites;
  }

  static getById(id: string): Site | undefined {
    return sites.find((s: Site) => s.id === id);
  }

  /**
   * 三维度筛选 + 关键词检索（赛题必做功能 1）
   * 空字符串维度 = 不筛该项；关键词匹配名称/简介/标签/城市
   */
  static filter(era: string, type: string, city: string, keyword: string): Site[] {
    let result: Site[] = sites;
    if (era.length > 0) {
      result = result.filter((s: Site) => s.era === era);
    }
    if (type.length > 0) {
      result = result.filter((s: Site) => s.type === type);
    }
    if (city.length > 0) {
      result = result.filter((s: Site) => s.city === city);
    }
    const kw = keyword.trim();
    if (kw.length > 0) {
      result = result.filter((s: Site) => {
        const inName: boolean = s.name.indexOf(kw) >= 0;
        const inSummary: boolean = s.summary.indexOf(kw) >= 0;
        const inCity: boolean = s.city.indexOf(kw) >= 0;
        const inDesc: boolean = s.description.indexOf(kw) >= 0;
        const inLoc: boolean = s.location.indexOf(kw) >= 0;
        const inPeriod: boolean = s.period.indexOf(kw) >= 0;
        const inType: boolean = s.type.indexOf(kw) >= 0;
        const inEra: boolean = s.era.indexOf(kw) >= 0;
        let inDiscovery: boolean = false;
        s.discovery.forEach((d: string) => {
          if (d.indexOf(kw) >= 0) {
            inDiscovery = true;
          }
        });
        let inEvents: boolean = false;
        s.events.forEach((ev) => {
          if (ev.title.indexOf(kw) >= 0 || ev.desc.indexOf(kw) >= 0 || ev.year.indexOf(kw) >= 0) {
            inEvents = true;
          }
        });
        let inPoems: boolean = false;
        s.poems.forEach((p) => {
          if (p.title.indexOf(kw) >= 0 || p.author.indexOf(kw) >= 0
            || p.content.indexOf(kw) >= 0 || p.note.indexOf(kw) >= 0) {
            inPoems = true;
          }
        });
        let inTourism: boolean = false;
        if (s.tourism) {
          inTourism = s.tourism.address.indexOf(kw) >= 0 || s.tourism.tips.indexOf(kw) >= 0
            || s.tourism.level.indexOf(kw) >= 0 || s.tourism.openTime.indexOf(kw) >= 0;
        }
        let inTags: boolean = false;
        s.tags.forEach((t: string) => {
          if (t.indexOf(kw) >= 0) {
            inTags = true;
          }
        });
        let inRelics: boolean = false;
        if (s.relics) {
          s.relics.forEach((r) => {
            if (r.name.indexOf(kw) >= 0 || r.summary.indexOf(kw) >= 0) {
              inRelics = true;
            }
          });
        }
        return inName || inSummary || inCity || inDesc || inLoc || inPeriod
          || inType || inEra || inDiscovery || inEvents || inPoems || inTourism || inTags || inRelics;
      });
    }
    // 按年代轴排序（仰韶→宋）；必须拷贝，避免原地 sort 打乱全局 sites
    return result.slice().sort((a: Site, b: Site) => eraOrder(a.era) - eraOrder(b.era));
  }

  /**
   * 智能关联推荐（赛题必做功能 5）
   * 基础相似度 = 同年代(+3) + 同城市(+2) + 同类型(+1) + 标签重合(+2/个)
   * 行为加成（hint 提供时）：与用户收藏过的遗址同年代(+2)/同城市(+1.5)/同类型(+1)，
   *                        与浏览过的遗址同年代(+1)/同城市(+0.5)
   */
  static recommend(site: Site, topN: number, hint?: BehaviorHint): Site[] {
    // 行为线索：汇总用户收藏/浏览过的遗址，用于个性化加权
    const favSites: Site[] = [];
    const viewedSites: Site[] = [];
    if (hint) {
      hint.favIds.forEach((id: string) => {
        const s = sites.find((x: Site) => x.id === id);
        if (s) {
          favSites.push(s);
        }
      });
      hint.viewedIds.forEach((id: string) => {
        const s = sites.find((x: Site) => x.id === id);
        if (s) {
          viewedSites.push(s);
        }
      });
    }

    const scored: Scored[] = [];
    const favIdSet: string[] = hint ? hint.favIds : [];
    sites.forEach((s: Site) => {
      if (s.id === site.id) {
        return;
      }
      // 已收藏的遗址不再推荐（避免把用户已有的内容再推一遍）
      if (favIdSet.indexOf(s.id) >= 0) {
        return;
      }
      let score = 0;
      if (s.era === site.era) {
        score += 3;
      }
      if (s.city === site.city) {
        score += 2;
      }
      if (s.type === site.type) {
        score += 1;
      }
      s.tags.forEach((t: string) => {
        if (site.tags.indexOf(t) >= 0) {
          score += 2;
        }
      });

      // 基于用户行为的个性化加成（赛题要求推荐基于收藏与浏览行为）
      // 加成封顶 4 分：收藏再多也不能淹没「站点相似度」本身
      let behavior = 0;
      favSites.forEach((f: Site) => {
        if (s.era === f.era) {
          behavior += 2;
        }
        if (s.city === f.city) {
          behavior += 1.5;
        }
        if (s.type === f.type) {
          behavior += 1;
        }
      });
      viewedSites.forEach((v: Site) => {
        if (s.era === v.era) {
          behavior += 1;
        }
        if (s.city === v.city) {
          behavior += 0.5;
        }
      });
      score += Math.min(behavior, 4);

      const item: Scored = { s: s, score: score };
      scored.push(item);
    });
    scored.sort((a: Scored, b: Scored) => b.score - a.score);
    const result: Site[] = [];
    const top = scored.slice(0, topN);
    top.forEach((item: Scored) => {
      result.push(item.s);
    });
    return result;
  }

  /**
   * 推荐理由（人话版）：与 recommend() 打分维度一一对应，算法可解释（赛题评审展示点）
   * 同年代 +3 / 同城市 +2 / 同类型 +1 / 标签重合 +2×n / 行为加成封顶 +4
   */
  static explain(from: Site, to: Site, hint?: BehaviorHint): string {
    const parts: string[] = [];
    if (to.era === from.era) {
      parts.push(`同属${to.era}`);
    }
    if (to.city === from.city) {
      parts.push(`同在${to.city}`);
    }
    if (to.type === from.type) {
      parts.push(`同为${to.type}`);
    }
    const shared: string[] = [];
    to.tags.forEach((t: string) => {
      if (from.tags.indexOf(t) >= 0 && shared.length < 2) {
        shared.push(t);
      }
    });
    if (shared.length > 0) {
      parts.push(`共同标签：${shared.join('、')}`);
    }
    if (hint) {
      const ids: string[] = hint.favIds.concat(hint.viewedIds);
      let hit: boolean = false;
      ids.forEach((id: string) => {
        const x: Site | undefined = sites.find((y: Site) => y.id === id);
        if (x && (x.era === to.era || x.city === to.city || x.type === to.type)) {
          hit = true;
        }
      });
      if (hit) {
        parts.push('结合你的收藏与浏览');
      }
    }
    if (parts.length === 0) {
      parts.push('跨时期关联线索');
    }
    return parts.join(' · ');
  }
}
