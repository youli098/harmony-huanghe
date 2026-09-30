import {
  Site, SiteEvent, SitePoem, SiteRelic, ContentRef,
  siteRef, relicRef, discoveryRef, eventRef, poemRef, contentKey
} from '../model/Site';
import { SiteRepository } from '../data/SiteRepository';
import { userStore, NoteEntry, FavEntry, ProgressEntry } from '../data/UserStore';
import { BehaviorHint } from '../data/SiteRepository';
import { componentUtils } from '@kit.ArkUI';
import { parseContentKey } from '../utils/ContentKey';
import { siteIcon } from '../data/SiteIcon';
import {
  Theme, RADIUS_MD, RADIUS_LG, AppBackground, STATUS_BAR_PAD, NAV_SAFE_BOTTOM, CONTENT_MAX_WIDTH, palette, glassShadow, isDark } from '../theme/Theme';


/** 按关系分组的节点列表（知识节点网络） */
interface GraphGroup {
  relation: string;
  sites: Site[];
}

/**
 * 遗址详情（Index 内 Overlay，不走 router，避免页转场 scale 残留）。
 */
@Component
export struct SiteDetail {
  @StorageLink('isDark') isDark: boolean = false;
  @StorageLink('navOverlaySite') @Watch('onSiteIdChange') siteId: string = '';
  @State site: Site | null = null;
  @State favTags: string[] = [];
  @State customTag: string = '';
  @State isFav: boolean = false;
  @State showTagInput: boolean = false;
  @State noteText: string = '';
  @State noteTag: string = '';
  @State noteEvidence: string[] = [];
  @State showRelPicker: boolean = false;
  @State showNoteInput: boolean = false;
  // ===== 协同共建（创新拓展 3：多端协同编辑）=====
  @State showCoEditInput: boolean = false;
  @State coeditText: string = '';
  @State coeditEditor: string = '';
  @State recommendations: Site[] = [];
  @State relatedRelics: SiteRelic[] = [];
  /** 知识节点网络分组（同年代/同城市/同类型） */
  @State graphGroups: GraphGroup[] = [];
  @State myNotes: NoteEntry[] = [];
  @State noteTarget: ContentRef | null = null;
  @State itemFavKeys: string[] = [];
  /** 收藏条目直达：待滚动定位的内容键（一次性） */
  @State pendingScrollKey: string = '';
  private scroller: Scroller = new Scroller();

  onSiteIdChange(): void {
    this.reloadSite();
  }

  aboutToAppear(): void {
    this.reloadSite();
  }

  private reloadSite(): void {
    // 跨站复用本组件：必须清掉上一遗址的编辑态，避免 noteTarget 粘滞
    this.noteTarget = null;
    this.showNoteInput = false;
    this.noteText = '';
    this.noteTag = '';
    this.showTagInput = false;
    this.customTag = '';
    this.favTags = [];
    this.isFav = false;
    this.myNotes = [];
    this.relatedRelics = [];
    this.recommendations = [];
    if (this.siteId.length === 0) {
      this.site = null;
      return;
    }
    const found: Site | undefined = SiteRepository.getById(this.siteId);
    this.site = found !== undefined ? found : null;
    if (this.site) {
      this.recommendations = SiteRepository.recommend(this.site, 3);
      this.loadBehaviorRecommend();
      this.buildRelatedRelics();
    }
    this.loadFavState();
    this.loadMyNotes();
    this.buildGraphNodes();
    this.showCoEditInput = false;
    this.loadCoEdit();
    this.markLearned();
    // 收藏条目直达：消费一次性定位键，渲染完成后滚到对应内容区块
    const itemKey: string | undefined = AppStorage.get<string>('navOverlayItem');
    this.pendingScrollKey = itemKey !== undefined ? itemKey : '';
    AppStorage.setOrCreate('navOverlayItem', '');
    if (this.pendingScrollKey.length > 0) {
      setTimeout(() => {
        this.scrollToPending();
      }, 220);
    }
  }

  /**
   * 一次性定位：滚动到收藏条目所属内容区块。
   * 各区块仅 1-4 条，落点即条目本身；区块不存在（该类型无内容）时静默。
   */
  private scrollToPending(): void {
    const key: string = this.pendingScrollKey;
    this.pendingScrollKey = '';
    if (key.length === 0) {
      return;
    }
    const parsed = parseContentKey(key);
    if (parsed === null) {
      return;
    }
    let sec = '';
    if (parsed.kind === 'discovery') {
      sec = 'sec_discovery';
    } else if (parsed.kind === 'relic') {
      sec = 'sec_relic';
    } else if (parsed.kind === 'event') {
      sec = 'sec_event';
    } else if (parsed.kind === 'poem') {
      sec = 'sec_poem';
    }
    if (sec.length === 0) {
      return;
    }
    try {
      const item = componentUtils.getRectangleById(sec);
      const view = componentUtils.getRectangleById('detailScroll');
      const delta = this.getUIContext().px2vp(item.windowOffset.y - view.windowOffset.y);
      this.scroller.scrollTo({
        xOffset: 0,
        yOffset: Math.max(0, this.scroller.currentOffset().yOffset + delta - 8)
      });
    } catch (e) {
      // 区块未渲染时不做定位
    }
  }

  // ===== 协同共建（创新拓展 3：多端协同编辑，编辑记录标注来源设备）=====

  /** 加载本遗址的协同共建内容 */
  private async loadCoEdit(): Promise<void> {
    if (!userStore.isReady || this.siteId.length === 0) {
      return;
    }
    const c = await userStore.getCoEdit(this.siteId);
    this.coeditText = c !== null ? c.text : '';
    this.coeditEditor = c !== null ? c.editor : '';
  }

  /** 保存共建词条并同步（空文本 = 删除该词条，与 saveCoEdit 语义一致） */
  private async saveCoEditAction(): Promise<void> {
    if (!userStore.isReady || this.siteId.length === 0) {
      return;
    }
    const name: string = this.site !== null ? this.site.name : this.siteId;
    await userStore.saveCoEdit(this.siteId, name, this.coeditText.trim());
    this.showCoEditInput = false;
    await this.loadCoEdit();
  }

  // ===== 知识节点网络（创新拓展 1：知识结构可视化 + 拓展内容推荐）=====

  /** 从候选里取前 cap 个未用过的站点，并登记到 used（去重、不含自身） */
  private takeNodes(src: Site[], used: string[], cap: number): Site[] {
    const out: Site[] = [];
    src.forEach((s: Site) => {
      if (out.length < cap && used.indexOf(s.id) < 0) {
        out.push(s);
        used.push(s.id);
      }
    });
    return out;
  }

  /** 构建知识节点网络：同年代 3 + 同城市 2 + 同类型 2，去重、不含自身，最多 7 个 */
  private buildGraphNodes(): void {
    const self: Site | null = this.site;
    if (self === null) {
      return;
    }
    const all: Site[] = SiteRepository.getAll();
    const used: string[] = [self.id];
    const eras: Site[] = [];
    const cities: Site[] = [];
    const types: Site[] = [];
    all.forEach((s: Site) => {
      if (s.era === self.era) {
        eras.push(s);
      }
      if (s.city === self.city) {
        cities.push(s);
      }
      if (s.type === self.type) {
        types.push(s);
      }
    });
    const groups: GraphGroup[] = [];
    const g1: Site[] = this.takeNodes(eras, used, 3);
    const g2: Site[] = this.takeNodes(cities, used, 2);
    const g3: Site[] = this.takeNodes(types, used, 2);
    if (g1.length > 0) {
      groups.push({ relation: `同年代 · ${self.era}`, sites: g1 });
    }
    if (g2.length > 0) {
      groups.push({ relation: `同城市 · ${self.city}`, sites: g2 });
    }
    if (g3.length > 0) {
      groups.push({ relation: `同类型 · ${self.type}`, sites: g3 });
    }
    this.graphGroups = groups;
  }

  /** 推荐遗址的关联文物（赛题：推荐遗址或文物） */
  private buildRelatedRelics(): void {
    const out: SiteRelic[] = [];
    const seen: string[] = [];
    const pushUnique = (r: SiteRelic): void => {
      if (out.length >= 4) {
        return;
      }
      if (seen.indexOf(r.id) >= 0) {
        return;
      }
      seen.push(r.id);
      out.push(r);
    };
    this.recommendations.forEach((s: Site) => {
      s.relics.forEach((r: SiteRelic, i: number) => {
        if (i < 2) {
          pushUnique(r);
        }
      });
    });
    // 不再用本站文物凑数：本站文物已在「文物条目」区块展示，混进来冠名「相关」是误导
    this.relatedRelics = out;
  }

  private closeOverlay(): void {
    AppStorage.setOrCreate('navOverlaySite', '');
  }

  /**
   * 学习进度上报（赛题必做 3 明确要求与收藏/笔记一同自动同步）
   * 进入详情记 40%（浏览中）；滚动到底部「现代文旅」哨兵节点出现后记 100%。
   */
  markLearned(): void {
    if (!userStore.isReady || this.siteId.length === 0) {
      return;
    }
    userStore.saveProgress(this.siteId, 40);
  }

  markLearnedDone(): void {
    if (!userStore.isReady || this.siteId.length === 0) {
      return;
    }
    userStore.saveProgress(this.siteId, 100);
  }

  /** 读取本遗址已有的笔记 */
  async loadMyNotes(): Promise<void> {
    if (!userStore.isReady || this.siteId.length === 0) {
      return;
    }
    this.myNotes = await userStore.getNotesBySite(this.siteId);
  }

  /** 删除一条笔记 */
  async removeNote(id: string): Promise<void> {
    await userStore.deleteNote(id);
    await this.loadMyNotes();
  }

  /**
   * 行为化推荐（赛题必做 5：推荐需基于用户收藏与浏览行为）
   * 收集收藏与已读（学习进度>0）遗址作为行为线索，重新计算推荐
   */
  async loadBehaviorRecommend(): Promise<void> {
    if (!userStore.isReady || !this.site) {
      return;
    }
    const snapshot: Site = this.site;
    try {
      const favs: FavEntry[] = await userStore.getAllFavs();
      const progs: ProgressEntry[] = await userStore.getAllProgress();
      // await 后站点可能已切换
      if (this.site !== snapshot) {
        return;
      }
      const favIds: string[] = [];
      favs.forEach((f: FavEntry) => {
        const sid: string = f.siteId !== undefined ? f.siteId : f.id;
        if (sid.length > 0 && favIds.indexOf(sid) < 0) {
          favIds.push(sid);
        }
      });
      const viewedIds: string[] = [];
      progs.forEach((p: ProgressEntry) => {
        if (p.percent > 0) {
          viewedIds.push(p.siteId);
        }
      });
      const hint: BehaviorHint = { favIds: favIds, viewedIds: viewedIds };
      this.recommendations = SiteRepository.recommend(snapshot, 3, hint);
    } catch (e) {
      // 行为数据不可用时保留纯属性相似度推荐
    }
  }

  async loadFavState(): Promise<void> {
    if (!userStore.isReady || this.siteId.length === 0 || !this.site) {
      return;
    }
    const ref = siteRef(this.site);
    const fav = await userStore.getFav(ref);
    this.isFav = fav !== null;
    this.favTags = fav ? fav.tags : [];
    const all = await userStore.getAllFavs();
    const keys: string[] = [];
    all.forEach((f: FavEntry) => {
      keys.push(f.id);
    });
    this.itemFavKeys = keys;
  }

  private siteContentRef(): ContentRef {
    if (!this.site) {
      return { kind: 'site', siteId: this.siteId, itemKey: this.siteId, title: this.siteId };
    }
    return siteRef(this.site);
  }

  async toggleFav(): Promise<void> {
    if (!userStore.isReady || !this.site) {
      return;
    }
    const ref = siteRef(this.site);
    if (this.isFav) {
      await userStore.removeFav(ref);
      this.isFav = false;
      this.favTags = [];
    } else {
      this.favTags = ['待实地探访'];
      await userStore.addFav(ref, this.favTags);
      this.isFav = true;
    }
    await this.loadFavState();
  }

  /** 内容条目级收藏（文物/发现/事件/诗词） */
  async toggleItemFav(ref: ContentRef): Promise<void> {
    if (!userStore.isReady) {
      return;
    }
    const existing = await userStore.getFav(ref);
    if (existing) {
      await userStore.removeFav(ref);
    } else {
      await userStore.addFav(ref, ['研究资料']);
    }
    await this.loadFavState();
  }

  isItemFav(ref: ContentRef): boolean {
    return this.itemFavKeys.indexOf(contentKey(ref)) >= 0;
  }

  openNoteFor(ref: ContentRef): void {
    this.noteTarget = ref;
    this.noteText = '';
    this.noteTag = '';
    this.noteEvidence = [];
    this.showNoteInput = true;
  }

  clearNoteTarget(): void {
    this.noteTarget = null;
    this.noteEvidence = [];
    this.showNoteInput = false;
  }

  /** 本遗址可选证据锚（discovery/event/poem/relic） */
  private evidenceOptions(): ContentRef[] {
    const out: ContentRef[] = [];
    const site = this.site;
    if (!site) {
      return out;
    }
    site.discovery.forEach((d: string, i: number) => {
      out.push(discoveryRef(site, i));
    });
    site.events.forEach((ev: SiteEvent, i: number) => {
      out.push(eventRef(site, i));
    });
    site.poems.forEach((p: SitePoem, i: number) => {
      out.push(poemRef(site, i));
    });
    site.relics.forEach((r: SiteRelic) => {
      out.push(relicRef(site, r));
    });
    return out;
  }

  toggleEvidence(key: string): void {
    const idx = this.noteEvidence.indexOf(key);
    if (idx >= 0) {
      const next = this.noteEvidence.slice();
      next.splice(idx, 1);
      this.noteEvidence = next;
    } else {
      this.noteEvidence = this.noteEvidence.concat([key]);
    }
  }

  /**
   * 切换一个收藏标签（含自定义主题标签，加分项 1：自定义文化主题标签灵活归类）
   * 每次变更立即写回 KVStore，随 autoSync 跨设备同步
   */
  async toggleFavTag(tag: string): Promise<void> {
    if (!this.site) {
      return;
    }
    const ref = siteRef(this.site);
    if (!this.isFav) {
      this.isFav = true;
      this.favTags = [tag];
      await userStore.addFav(ref, this.favTags);
      return;
    }
    const idx: number = this.favTags.indexOf(tag);
    if (idx >= 0) {
      const next: string[] = this.favTags.slice();
      next.splice(idx, 1);
      this.favTags = next;
    } else {
      this.favTags = this.favTags.concat([tag]);
    }
    await userStore.addFav(ref, this.favTags);
  }

  /** 添加自定义主题标签并立即选中；未收藏则自动收藏 */
  async addCustomTag(): Promise<void> {
    const t: string = this.customTag.trim();
    if (t.length === 0 || t.length > 8 || !this.site) {
      return;
    }
    this.customTag = '';
    if (this.favTags.indexOf(t) < 0) {
      this.favTags = this.favTags.concat([t]);
    }
    if (!this.isFav) {
      this.isFav = true;
    }
    await userStore.addFav(siteRef(this.site), this.favTags);
  }

  async saveNote(): Promise<void> {
    if (!userStore.isReady || this.noteText.trim().length === 0) {
      return;
    }
    const ref = this.noteTarget !== null ? this.noteTarget : this.siteContentRef();
    const ev = this.noteEvidence.slice();
    await userStore.saveNote(ref, `n${Date.now()}`, this.noteText.trim(), this.noteTag, ev);
    this.noteText = '';
    this.noteTag = '';
    this.noteTarget = null;
    this.noteEvidence = [];
    this.showNoteInput = false;
    await this.loadMyNotes();
  }

  /** 笔记可选标签 = 固定三档 + 当前站点自定义标签（与上面「标签」区互联） */
  private noteTagOptions(): string[] {
    const base: string[] = ['待实地探访', '已去过', '研究资料'];
    this.favTags.forEach((t: string) => {
      if (base.indexOf(t) < 0) {
        base.push(t);
      }
    });
    return base;
  }

  openDetail(id: string): void {
    // 详情内推荐：切换 Overlay 目标，不 push 路由
    AppStorage.setOrCreate('navOverlaySite', id);
  }

  /** 内容条目右侧：收藏 + 笔记 */
  @Builder
  itemActions(ref: ContentRef) {
    Row({ space: 4 }) {
      Text(this.isItemFav(ref) ? '★' : '☆')
        .fontSize(14)
        .fontColor(this.isItemFav(ref) ? palette(this.isDark).primary : palette(this.isDark).text2)
        .padding(2)
        .onClick(() => {
          this.toggleItemFav(ref);
        })
      Text('✎')
        .fontSize(13)
        .fontColor(palette(this.isDark).primary)
        .padding(2)
        .onClick(() => {
          this.openNoteFor(ref);
        })
    }
  }

  /** 构建知识节点网络：同年代 3 + 同城市 2 + 同类型 2，去重、不含自身，最多 7 个 */





  @Builder
  sectionTitle(title: string) {
    Text(title)
      .fontSize(16)
      .fontWeight(FontWeight.Bold)
      .fontColor(palette(this.isDark).text)
      .margin({ top: 6 })
  }

  build() {
    Stack() {
      AppBackground()
      Column() {
        // 顶栏
        Row({ space: 10 }) {
          Text('←')
            .fontSize(20)
            .fontColor(palette(this.isDark).text)
            .onClick(() => {
              this.closeOverlay();
            })
          Text(this.site ? this.site.name : '详情')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(palette(this.isDark).text)
            .layoutWeight(1)
            .maxLines(1)
          Text(this.isFav ? '♥ 已收藏' : '♡ 收藏')
            .fontSize(13)
            .fontColor(this.isFav ? '#DC2626' : palette(this.isDark).primaryDeep)
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .backgroundColor(palette(this.isDark).cardFill)
            .borderRadius(14)
            .onClick(() => {
              this.toggleFav();
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: STATUS_BAR_PAD + 8, bottom: 8 })

        Scroll(this.scroller) {
          Column({ space: 12 }) {
            if (this.site) {
              // 头部徽章：年代 / 类型 / 城市
              Row({ space: 8 }) {
                Text(this.site.era).badgeStyle()
                Text(this.site.type).badgeStyle()
                Text(this.site.city).badgeStyle()
              }

              // 概览玻璃卡
              Column({ space: 8 }) {
                Text(this.site.summary)
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(palette(this.isDark).text)
                  .lineHeight(22)
                Text(this.site.location)
                  .fontSize(11)
                  .fontColor(palette(this.isDark).text2)
                Text(this.site.period)
                  .fontSize(11)
                  .fontColor(palette(this.isDark).primaryDeep)
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
              .padding(14)
              .borderRadius(RADIUS_LG)
              .backgroundColor(palette(this.isDark).glassColor)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
              .border({ width: 1, color: palette(this.isDark).glassBorder })
              .shadow(glassShadow(this.isDark))

              // 收藏 · 笔记：标签 + 写笔记 + 本遗址笔记列表，合成一块
              Column({ space: 10 }) {
                Row() {
                  Text('收藏 · 笔记')
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(palette(this.isDark).text)
                  Blank()
                  Text(this.isFav ? '已收藏 · 可同步' : '打标签即收藏')
                    .fontSize(10)
                    .fontColor(palette(this.isDark).text2)
                }
                .width('100%')

                // 标签（站点分类，同时可作为本条笔记的标签）
                Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
                  ForEach(this.noteTagOptions(), (t: string) => {
                    Text(t)
                      .fontSize(12)
                      .fontColor(this.favTags.indexOf(t) >= 0 ? '#FFFFFF' : palette(this.isDark).text)
                      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                      .borderRadius(16)
                      .margin({ right: 8, bottom: 8 })
                      .backgroundColor(this.favTags.indexOf(t) >= 0 ? palette(this.isDark).primary : 'transparent')
                      .border({
                        width: 1,
                        color: this.favTags.indexOf(t) >= 0 ? palette(this.isDark).primary : palette(this.isDark).glassBorder
                      })
                      .onClick(() => {
                        this.toggleFavTag(t);
                        // 同步到当前笔记标签：选中则带上，取消则清空
                        if (this.favTags.indexOf(t) >= 0) {
                          this.noteTag = t;
                        } else if (this.noteTag === t) {
                          this.noteTag = '';
                        }
                      })
                  }, (t: string) => t)

                  Text('+ 自定义')
                    .fontSize(12)
                    .fontColor(palette(this.isDark).primaryDeep)
                    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                    .borderRadius(16)
                    .margin({ bottom: 8 })
                    .backgroundColor('transparent')
                    .border({ width: 1, color: palette(this.isDark).primaryDeep, style: BorderStyle.Dashed })
                    .onClick(() => {
                      this.showTagInput = !this.showTagInput;
                    })
                }
                .width('100%')

                if (this.showTagInput) {
                  Row({ space: 8 }) {
                    TextInput({ placeholder: '自定义标签', text: this.customTag })
                      .height(42)
                      .layoutWeight(1)
                      .borderRadius(21)
                      .fontSize(16)
                      .placeholderColor(palette(this.isDark).text3)
                      .fontColor(palette(this.isDark).text)
                      .backgroundColor(palette(this.isDark).inputBg)
                      .border({ width: 1, color: palette(this.isDark).glassBorder })
                      .onChange((v: string) => {
                        this.customTag = v;
                      })
                    Text('确定')
                      .fontSize(15)
                      .fontWeight(FontWeight.Medium)
                      .fontColor('#FFFFFF')
                      .padding({ left: 18, right: 18, top: 10, bottom: 10 })
                      .borderRadius(21)
                      .backgroundColor(palette(this.isDark).primary)
                      .onClick(() => {
                        this.addCustomTag();
                        this.showTagInput = false;
                      })
                  }
                  .width('100%')
                  Text('最多 8 字')
                    .fontSize(11)
                    .fontColor(palette(this.isDark).text2)
                    .width('100%')
                }

                // 写笔记（标签可选：默认沿用上方选中的标签）
                if (this.noteTarget !== null) {
                  Row({ space: 6 }) {
                    Text(`笔记目标：${this.noteTarget.title}`)
                      .fontSize(10)
                      .fontColor(palette(this.isDark).primaryDeep)
                      .layoutWeight(1)
                    Text('取消')
                      .fontSize(10)
                      .fontColor(palette(this.isDark).text2)
                      .onClick(() => {
                        this.clearNoteTarget();
                      })
                  }
                  .width('100%')
                }
                if (!this.showNoteInput) {
                  Text('＋ 写笔记')
                    .fontSize(12)
                    .fontColor('#FFFFFF')
                    .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                    .backgroundColor(palette(this.isDark).primary)
                    .borderRadius(12)
                    .onClick(() => {
                      this.noteTarget = null;
                      this.showNoteInput = true;
                    })
                }
                if (this.showNoteInput) {
                Text(this.noteTag.length > 0 ? `笔记将带标签「${this.noteTag}」` : '笔记标签可选，不选也可保存')
                  .fontSize(10)
                  .fontColor(palette(this.isDark).text2)
                  .width('100%')

                // 关联材料：默认折叠，可选；与标签一样可不填
                Text(this.showRelPicker
                  ? `关联材料（可选）已选 ${this.noteEvidence.length} 条　收起`
                  : (this.noteEvidence.length > 0
                    ? `关联材料（可选）已选 ${this.noteEvidence.length} 条　展开`
                    : '关联材料（可选）　展开'))
                  .fontSize(10)
                  .fontColor(palette(this.isDark).primaryDeep)
                  .width('100%')
                  .margin({ top: 4 })
                  .onClick(() => {
                    this.showRelPicker = !this.showRelPicker;
                  })
                if (this.showRelPicker) {
                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(this.evidenceOptions(), (opt: ContentRef) => {
                    Text(opt.title)
                      .fontSize(10)
                      .fontColor(this.noteEvidence.indexOf(contentKey(opt)) >= 0 ? '#FFFFFF' : palette(this.isDark).primaryDeep)
                      .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                      .margin({ right: 6, bottom: 6 })
                      .borderRadius(10)
                      .backgroundColor(this.noteEvidence.indexOf(contentKey(opt)) >= 0 ? palette(this.isDark).primary : palette(isDark()).primarySoft)
                      .onClick(() => {
                        this.toggleEvidence(contentKey(opt));
                      })
                  }, (opt: ContentRef) => contentKey(opt))
                }
                .width('100%')
                }

                TextArea({ text: this.noteText, placeholder: '写下研究心得、探访计划、待考证问题…' })
                  .height(80)
                  .borderRadius(RADIUS_MD)
                  .fontSize(13)
                  .fontColor(palette(this.isDark).text)
                  .placeholderColor(palette(this.isDark).text3)
                  .backgroundColor(palette(this.isDark).inputBg)
                  .border({ width: 1, color: palette(this.isDark).glassBorder })
                  .onChange((v: string) => {
                    this.noteText = v;
                  })

                Text('保存笔记')
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#FFFFFF')
                  .textAlign(TextAlign.Center)
                  .width('100%')
                  .padding(10)
                  .borderRadius(RADIUS_MD)
                  .backgroundColor(this.noteText.trim().length > 0 ? palette(this.isDark).primary : palette(this.isDark).text3)
                  .onClick(() => {
                    this.saveNote();
                  })
                }

                // 本遗址笔记列表
                if (this.myNotes.length > 0) {
                  Text(`本遗址 ${this.myNotes.length} 条笔记 · 跨设备同步`)
                    .fontSize(11)
                    .fontColor(palette(this.isDark).text2)
                    .width('100%')
                    .margin({ top: 2 })
                  ForEach(this.myNotes, (n: NoteEntry) => {
                    Column({ space: 4 }) {
                      Row({ space: 6 }) {
                        Text(n.tag.length > 0 ? n.tag : '无标签')
                          .fontSize(10)
                          .fontColor(n.tag.length > 0 ? '#FFFFFF' : palette(this.isDark).text2)
                          .padding({ left: 7, right: 7, top: 2, bottom: 2 })
                          .backgroundColor(n.tag.length > 0 ? palette(this.isDark).primary : palette(isDark()).primarySoft)
                          .borderRadius(8)
                        Blank()
                        Text('删除')
                          .fontSize(10)
                          .fontColor(palette(this.isDark).text2)
                          .onClick(() => {
                            this.removeNote(n.id);
                          })
                      }
                      .width('100%')
                      Text(n.text)
                        .fontSize(12)
                        .fontColor(palette(this.isDark).text)
                        .width('100%')
                        .lineHeight(19)
                      Text(new Date(n.ts).toLocaleString())
                        .fontSize(10)
                        .fontColor(palette(this.isDark).text2)
                        .width('100%')
                    }
                    .alignItems(HorizontalAlign.Start)
                    .width('100%')
                    .padding(10)
                    .borderRadius(RADIUS_MD)
                    .backgroundColor(palette(this.isDark).cardFill)
                  }, (n: NoteEntry) => n.id)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
              .padding({ left: 14, right: 14, top: 12, bottom: 14 })
              .borderRadius(RADIUS_LG)
              .backgroundColor(palette(this.isDark).glassColor)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
              .border({ width: 1, color: palette(this.isDark).glassBorder })
              .shadow(glassShadow(this.isDark))

              // 图文介绍（每处遗址唯一插画 + 正文；插画按 site id 在 rawfile 懒加载）
              Column({ space: 10 }) {
                this.sectionTitle('图文介绍')
                Image($rawfile(`site_${this.siteId}.jpg`))
                  .width('100%')
                  .height(190)
                  .borderRadius(RADIUS_MD)
                  .objectFit(ImageFit.Cover)
                  .border({ width: 1, color: palette(this.isDark).glassBorder })
                  .shadow({ radius: 10, color: 'rgba(120, 80, 20, 0.16)', offsetX: 0, offsetY: 3 })
                Text(this.site.description)
                  .fontSize(13)
                  .fontColor(palette(this.isDark).text)
                  .lineHeight(24)
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
              .padding(14)
              .borderRadius(RADIUS_LG)
              .backgroundColor(palette(this.isDark).glassColor)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
              .border({ width: 1, color: palette(this.isDark).glassBorder })
              .shadow(glassShadow(this.isDark))

              // 考古发现
              if (this.site.discovery.length > 0) {
                Column({ space: 6 }) {
                  this.sectionTitle('考古发现')
                  ForEach(this.site.discovery, (d: string, idx: number) => {
                    Row({ space: 8 }) {
                      Text('●')
                        .fontSize(5)
                        .fontColor(palette(this.isDark).primary)
                        .margin({ top: 7 })
                      Text(d)
                        .fontSize(12)
                        .fontColor(palette(this.isDark).text)
                        .lineHeight(20)
                        .layoutWeight(1)
                      this.itemActions(discoveryRef(this.site as Site, idx))
                    }
                    .alignItems(VerticalAlign.Top)
                    .width('100%')
                  }, (d: string, idx: number) => `d${idx}_${d}`)
                }
                .id('sec_discovery')
                .alignItems(HorizontalAlign.Start)
                .width('100%')
              }

              // 文物条目（赛题必做 2：可收藏文物）
              if (this.site.relics && this.site.relics.length > 0) {
                Column({ space: 8 }) {
                  this.sectionTitle('文物条目')
                  ForEach(this.site.relics, (r: SiteRelic) => {
                    Column({ space: 4 }) {
                      Row({ space: 8 }) {
                        Text(r.name)
                          .fontSize(13)
                          .fontWeight(FontWeight.Bold)
                          .fontColor(palette(this.isDark).text)
                          .layoutWeight(1)
                        this.itemActions(relicRef(this.site as Site, r))
                      }
                      .width('100%')
                      Text(r.summary)
                        .fontSize(12)
                        .fontColor(palette(this.isDark).text2)
                        .lineHeight(18)
                    }
                    .alignItems(HorizontalAlign.Start)
                    .width('100%')
                    .padding(10)
                    .borderRadius(RADIUS_MD)
                    .backgroundColor(palette(isDark()).primarySoft)
                  }, (r: SiteRelic) => r.id)
                }
                .id('sec_relic')
                .alignItems(HorizontalAlign.Start)
                .width('100%')
              }

              // 历史事件
              if (this.site.events.length > 0) {
                Column({ space: 8 }) {
                  this.sectionTitle('历史事件')
                  ForEach(this.site.events, (ev: SiteEvent, idx: number) => {
                    Column({ space: 3 }) {
                      Row({ space: 8 }) {
                        Text(ev.year)
                          .fontSize(11)
                          .fontColor('#FFFFFF')
                          .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                          .backgroundColor(palette(this.isDark).primary)
                          .borderRadius(8)
                        Text(ev.title)
                          .fontSize(13)
                          .fontWeight(FontWeight.Bold)
                          .fontColor(palette(this.isDark).text)
                          .layoutWeight(1)
                        this.itemActions(eventRef(this.site as Site, idx))
                      }
                      .width('100%')
                      Text(ev.desc)
                        .fontSize(12)
                        .fontColor(palette(this.isDark).text2)
                        .lineHeight(20)
                    }
                    .alignItems(HorizontalAlign.Start)
                    .width('100%')
                    .padding(10)
                    .borderRadius(RADIUS_MD)
                    .backgroundColor(palette(isDark()).primarySoft)
                  }, (ev: SiteEvent, idx: number) => `e${idx}_${ev.year}${ev.title}`)
                }
                .id('sec_event')
                .alignItems(HorizontalAlign.Start)
                .width('100%')
              }

              // 相关诗词
              if (this.site.poems.length > 0) {
                Column({ space: 8 }) {
                  this.sectionTitle('相关诗词')
                  ForEach(this.site.poems, (p: SitePoem, idx: number) => {
                    Column({ space: 6 }) {
                      Row() {
                        Text(p.content)
                          .fontSize(14)
                          .fontColor(palette(this.isDark).text)
                          .lineHeight(26)
                          .layoutWeight(1)
                        this.itemActions(poemRef(this.site as Site, idx))
                      }
                      .width('100%')
                      .alignItems(VerticalAlign.Top)
                      Row() {
                        Text(`— ${p.author}《${p.title}》`)
                          .fontSize(11)
                          .fontColor(palette(this.isDark).primaryDeep)
                      }
                      .width('100%')
                      .justifyContent(FlexAlign.End)
                      if (p.note.length > 0) {
                        Text(p.note)
                          .fontSize(11)
                          .fontColor(palette(this.isDark).text2)
                          .lineHeight(18)
                      }
                    }
                    .alignItems(HorizontalAlign.Start)
                    .width('100%')
                    .padding(14)
                    .borderRadius(RADIUS_LG)
                    .backgroundColor(palette(this.isDark).glassColor)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
                    .border({ width: 1, color: palette(this.isDark).glassBorder })
                  }, (p: SitePoem, idx: number) => `p${idx}_${p.title}`)
                }
                .id('sec_poem')
                .alignItems(HorizontalAlign.Start)
                .width('100%')
              }

              // 现代文旅
              Column({ space: 6 }) {
                this.sectionTitle('现代文旅信息')
                Text(`地址：${this.site.tourism.address}`)
                  .infoStyle()
                Text(`开放：${this.site.tourism.openTime}`)
                  .infoStyle()
                Text(`门票：${this.site.tourism.ticket}`)
                  .infoStyle()
                Text(`等级：${this.site.tourism.level}`)
                  .infoStyle()
                Text(`贴士：${this.site.tourism.tips}`)
                  .infoStyle()
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')

              // 学习进度完成哨兵：滚到「现代文旅」即视为读完全档案
              Text('✓ 已读完全档案 · 学习进度已同步')
                .fontSize(11)
                .fontColor(palette(this.isDark).primaryDeep)
                .width('100%')
                .textAlign(TextAlign.Center)
                .padding({ top: 6, bottom: 2 })
                .onAppear(() => {
                  this.markLearnedDone();
                })

              // 相关推荐（赛题 F5：智能关联推荐 + 关联原因标注）
              if (this.relatedRelics.length > 0) {
                Column({ space: 8 }) {
                  Text('相关文物')
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(palette(this.isDark).text)
                    .width('100%')
                  ForEach(this.relatedRelics, (r: SiteRelic) => {
                    Row({ space: 8 }) {
                      Text(r.name)
                        .fontSize(13)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(palette(this.isDark).text)
                      Text(r.summary)
                        .fontSize(11)
                        .fontColor(palette(this.isDark).text2)
                        .layoutWeight(1)
                        .maxLines(2)
                      Text('进遗址 ›')
                        .fontSize(10)
                        .fontColor(palette(this.isDark).primary)
                    }
                    .width('100%')
                    .padding(8)
                    .borderRadius(RADIUS_MD)
                    .backgroundColor(palette(isDark()).primarySoft)
                    .onClick(() => {
                      const sid = r.siteId.length > 0 ? r.siteId : (this.site ? this.site.id : '');
                      if (sid.length > 0) {
                        this.openDetail(sid);
                      }
                    })
                  }, (r: SiteRelic) => r.id)
                }
                .alignItems(HorizontalAlign.Start)
                .width('100%')
              }

              // ===== 协同共建词条（创新拓展 3：多端协同编辑，记录来源设备）=====
              Column({ space: 8 }) {
                Row() {
                  Text('🤝 协同共建词条')
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(palette(this.isDark).text)
                  Blank()
                  if (this.coeditEditor.length > 0) {
                    Text(`来自 ${this.coeditEditor}`)
                      .fontSize(10)
                      .fontColor('#FFFFFF')
                      .padding({ left: 7, right: 7, top: 2, bottom: 2 })
                      .backgroundColor(palette(this.isDark).primary)
                      .borderRadius(8)
                  }
                }
                .width('100%')

                if (!this.showCoEditInput) {
                  Text(this.coeditText.length > 0 ? this.coeditText
                    : '暂无共建内容。多台设备可共同补充本词条，内容随分布式数据库自动同步。')
                    .fontSize(12)
                    .fontColor(this.coeditText.length > 0 ? palette(this.isDark).text : palette(this.isDark).text2)
                    .width('100%')
                  Text(this.coeditText.length > 0 ? '编辑共建' : '＋ 写共建')
                    .fontSize(12)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(palette(this.isDark).primary)
                    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                    .borderRadius(14)
                    .backgroundColor(palette(this.isDark).primarySoft)
                    .onClick(() => {
                      this.showCoEditInput = true;
                    })
                } else {
                  TextArea({ text: this.coeditText, placeholder: '补充本遗址的档案内容（保存后同步到同账号设备）…' })
                    .height(90)
                    .fontSize(12)
                    .borderRadius(RADIUS_MD)
                    .backgroundColor(palette(this.isDark).inputBg)
                    .onChange((v: string) => {
                      this.coeditText = v;
                    })
                  Row({ space: 8 }) {
                    Text('保存并同步')
                      .fontSize(12)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#FFFFFF')
                      .textAlign(TextAlign.Center)
                      .layoutWeight(1)
                      .padding(8)
                      .borderRadius(RADIUS_MD)
                      .linearGradient({ angle: 135, colors: [['#F59E0B', 0], ['#D97706', 1]] })
                      .onClick(() => {
                        this.saveCoEditAction();
                      })
                    Text('取消')
                      .fontSize(12)
                      .fontColor(palette(this.isDark).text2)
                      .textAlign(TextAlign.Center)
                      .padding(8)
                      .borderRadius(RADIUS_MD)
                      .backgroundColor(palette(this.isDark).primarySoft)
                      .onClick(() => {
                        this.showCoEditInput = false;
                        this.loadCoEdit();
                      })
                  }
                  .width('100%')
                }
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
              .padding(12)
              .borderRadius(RADIUS_LG)
              .backgroundColor(palette(this.isDark).glassColor)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
              .border({ width: 1, color: palette(this.isDark).glassBorder })

              // 知识节点网络（创新拓展 1：知识结构可视化，节点可跳转即拓展内容推荐）
              if (this.graphGroups.length > 0) {
                Column({ space: 8 }) {
                  Row() {
                    Text('知识节点网络')
                      .fontSize(15)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(palette(this.isDark).text)
                    Blank()
                    Text('同脉络 · 点节点跳转')
                      .fontSize(11)
                      .fontColor(palette(this.isDark).text2)
                  }
                  .width('100%')

                  // 中心节点 = 当前遗址
                  Row({ space: 6 }) {
                    Text('◎')
                      .fontSize(14)
                      .fontColor(palette(this.isDark).primary)
                    Text(this.site !== null ? this.site.name : '')
                      .fontSize(13)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(palette(this.isDark).text)
                    Text(this.site !== null ? `${this.site.era} · ${this.site.city}` : '')
                      .fontSize(10)
                      .fontColor(palette(this.isDark).text2)
                  }
                  .width('100%')
                  .padding({ left: 12, right: 12, top: 7, bottom: 7 })
                  .borderRadius(14)
                  .backgroundColor(palette(this.isDark).primarySoft)
                  .border({ width: 1, color: palette(this.isDark).primary })

                  ForEach(this.graphGroups, (g: GraphGroup) => {
                    Column({ space: 6 }) {
                      Row({ space: 4 }) {
                        Text('└─')
                          .fontSize(10)
                          .fontColor(palette(this.isDark).primaryDeep)
                        Text(g.relation)
                          .fontSize(11)
                          .fontColor(palette(this.isDark).primaryDeep)
                      }
                      .width('100%')
                      Flex({ wrap: FlexWrap.Wrap }) {
                        ForEach(g.sites, (s: Site) => {
                          Text(s.name)
                            .fontSize(11)
                            .fontColor(palette(this.isDark).text)
                            .maxLines(1)
                            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                            .borderRadius(12)
                            .margin({ right: 6, bottom: 4 })
                            .backgroundColor(palette(this.isDark).inputBg)
                            .border({ width: 1, color: palette(this.isDark).glassBorder })
                            .onClick(() => {
                              this.openDetail(s.id);
                            })
                        }, (s: Site) => s.id)
                      }
                      .width('100%')
                    }
                    .width('100%')
                  }, (g: GraphGroup) => g.relation)
                }
                .alignItems(HorizontalAlign.Start)
                .width('100%')
              }

              if (this.recommendations.length > 0) {
                Column({ space: 8 }) {
                  Row() {
                    Text('相关推荐')
                      .fontSize(15)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(palette(this.isDark).text)
                    Blank()
                    Text('按相似度 · 可结合浏览习惯')
                      .fontSize(11)
                      .fontColor(palette(this.isDark).text2)
                  }
                  .width('100%')

                  ForEach(this.recommendations, (r: Site) => {
                    Row({ space: 10 }) {
                      Stack({ alignContent: Alignment.Center }) {
                        Text(siteIcon(r.id)).fontSize(20)
                      }
                      .width(48)
                      .height(48)
                      .borderRadius(14)
                      .backgroundColor(palette(this.isDark).iconPlate)

                      Column({ space: 3 }) {
                        Text(r.name)
                          .fontSize(14)
                          .fontWeight(FontWeight.Bold)
                          .fontColor(palette(this.isDark).text)
                          .maxLines(1)
                        Row({ space: 4 }) {
                          Text(`${r.era} · ${r.city} · ${r.type}`)
                            .fontSize(11)
                            .fontColor(palette(this.isDark).text2)
                            .layoutWeight(1)
                          if (this.site && r.era === this.site.era) {
                            Text('同年代')
                              .fontSize(9)
                              .fontColor('#FFFFFF')
                              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                              .borderRadius(6)
                              .backgroundColor('#D97706')
                          }
                          if (this.site && r.city === this.site.city) {
                            Text('同城市')
                              .fontSize(9)
                              .fontColor('#FFFFFF')
                              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                              .borderRadius(6)
                              .backgroundColor('#3A93A8')
                          }
                          if (this.site && r.type === this.site.type) {
                            Text('同类型')
                              .fontSize(9)
                              .fontColor('#FFFFFF')
                              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                              .borderRadius(6)
                              .backgroundColor('#7E643C')
                          }
                        }
                        .width('100%')
                      }
                      .alignItems(HorizontalAlign.Start)
                      .layoutWeight(1)
                    }
                    .alignItems(VerticalAlign.Center)
                    .width('100%')
                    .padding(10)
                    .borderRadius(RADIUS_MD)
                    .backgroundColor(palette(this.isDark).glassColor)
                    .backgroundEffect({
                      radius: palette(this.isDark).blurRadius,
                      color: palette(this.isDark).glassColor,
                      saturation: palette(this.isDark).saturation
                    })
                    .border({ width: 1, color: palette(this.isDark).glassBorder })
                    .onClick(() => {
                      AppStorage.setOrCreate('navOverlaySite', r.id);
                    })
                  }, (r: Site) => r.id)
                }
                .alignItems(HorizontalAlign.Start)
                .width('100%')
                .margin({ bottom: 24 })
              }
            } else {
              Text('内容不存在')
                .fontSize(14)
                .fontColor(palette(this.isDark).text2)
                .margin({ top: 60 })
            }
          }
          .padding({ left: 16, right: 16, bottom: NAV_SAFE_BOTTOM })
          .constraintSize({ maxWidth: CONTENT_MAX_WIDTH })
          .width('100%')
        }
        .id('detailScroll')
        .layoutWeight(1)
        .align(Alignment.Top)
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }
}

@Extend(Text)
function badgeStyle() {
  .fontSize(11)
  .fontColor(palette(isDark()).primaryDeep)
  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
  .backgroundColor(palette(isDark()).primarySoft)
  .borderRadius(12)
}

@Extend(Text)
function infoStyle() {
  .fontSize(12)
  .fontColor(palette(isDark()).text)
  .lineHeight(20)
}
