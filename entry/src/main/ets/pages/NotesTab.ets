import { Site, ContentRef, ContentKind, SiteRelic, SiteEvent, SitePoem,
  eraOrder, CITIES, ERAS,
  discoveryRef, eventRef, poemRef, relicRef, contentKey } from '../model/Site';
import { SiteRepository } from '../data/SiteRepository';
import { userStore, NoteEntry, DocEntry } from '../data/UserStore';
import { buildTrailReport, trailResolver } from '../data/TrailReport';
import { siteIcon, typeFill } from '../data/SiteIcon';
import { componentUtils } from '@kit.ArkUI';
import { parseContentKey, discoveryItemKey, eventItemKey, poemItemKey, shortTitle } from '../utils/ContentKey';
import {
  Theme, RADIUS_MD, RADIUS_LG, AppBackground, NAV_SAFE_BOTTOM, NAV_SHEET_GAP, CONTENT_MAX_WIDTH, palette, glassShadow, glassSheenColors, isDark} from '../theme/Theme';
import { Motion } from '../theme/Motion';
import { SharedNav } from '../utils/SharedNav';
import { VecIcon } from '../components/VecIcons';

/** 按遗址分组的列表项（ArkTS 禁止对象字面量当类型，显式声明） */
interface NoteGroup {
  siteId: string;
  siteName: string;
  notes: NoteEntry[];
}

/** 常用笔记标签 */
const NOTE_TAG_OPTIONS: string[] = ['研学心得', '待考证', '随记'];

/**
 * 笔记页（导航第 3 个 Tab）：全量研学笔记的统一管理入口
 *
 * 功能：统计卡（总数/涉及遗址/本周新增）· 关键词搜索 · 标签筛选 ·
 *       时间流 / 按遗址两种视图 · 卡片直达遗址详情 · 编辑 / 删除 / 新建
 * 数据源：分布式 KVStore 的 note: 前缀，远端设备写入后经 dataChange 事件
 *       写 AppStorage(remoteDataChanged)，本页 @Watch 自动重载 —— 跨设备改动即时可见。
 */
@Component
export struct NotesTab {
  @StorageLink('isDark') isDark: boolean = false;
  @State allNotes: NoteEntry[] = [];
  @State allDocs: DocEntry[] = [];
  @State keyword: string = '';
  @State selTag: string = '';
  @State viewMode: string = 'time'; // 'time' | 'site' | 'era' | 'city' | 'doc'
  @State sortDesc: boolean = true; // true=新→旧，false=旧→新
  @State editOpen: boolean = false;
  @State sheetIn: number = 0;
  @State isNew: boolean = false;
  @State editId: string = '';
  @State editSiteId: string = '';
  @State editKind: string = 'site';
  @State editItemKey: string = '';
  @State editTitle: string = '';
  @State editEvidence: string[] = [];
  @State editText: string = '';
  @State editTag: string = '研学心得';
  // 自定义标签输入（笔记弹层）
  @State showEditTagInput: boolean = false;
  @State customTagInput: string = '';
  // 知识文档查看弹层
  @State docViewOpen: boolean = false;
  @State docContent: string = '';
  @State docSiteName: string = '';
  @State mergeMsg: string = '';
  @StorageProp('remoteDataChanged') @Watch('onRemoteChanged') remoteFlag: number = 0;
  @StorageProp('notesTick') @Watch('onRemoteChanged') notesTick: number = 0;
  // ===== 玻璃下拉（自绘：系统 Select 弹层不支持毛玻璃，与探索页同一套）=====
  /** 当前展开的下拉：0 标签筛选 / 1 编辑弹层遗址选择 / -1 全收起 */
  @State openMenu: number = -1;
  /** 玻璃面板位置与宽度（vp，由触发器实测坐标换算） */
  @State popupX: number = 0;
  @State popupY: number = 0;
  @State popupW: number = 0;
  /** 澎湃风格展开：高度从 0 长到满 + 渐显 + 触发器箭头旋转 */
  @State menuH: number = 0;
  @State menuOpacity: number = 0;
  @State menuOpenAnim: boolean = false;

  private pollTimer: number = -1;
  private mergeTimer: number = -1;
  private sheetTimer: number = -1;
  private menuCloseTimer: number = -1;

  aboutToAppear(): void {
    // UserStore 可能稍晚 ready，轮询几次直到拿到数据
    this.reload();
    let tries = 0;
    this.pollTimer = setInterval(() => {
      tries++;
      if (userStore.isReady || tries >= 8) {
        if (this.pollTimer >= 0) {
          clearInterval(this.pollTimer);
          this.pollTimer = -1;
        }
        this.reload();
      }
    }, 200);
  }

  aboutToDisappear(): void {
    if (this.pollTimer >= 0) {
      clearInterval(this.pollTimer);
      this.pollTimer = -1;
    }
    if (this.mergeTimer >= 0) {
      clearTimeout(this.mergeTimer);
      this.mergeTimer = -1;
    }
    if (this.sheetTimer >= 0) {
      clearTimeout(this.sheetTimer);
      this.sheetTimer = -1;
    }
    if (this.menuCloseTimer >= 0) {
      clearTimeout(this.menuCloseTimer);
      this.menuCloseTimer = -1;
    }
  }

  /** 远端设备写入笔记后自动刷新（分布式同步可视化的一部分） */
  onRemoteChanged(): void {
    this.reload();
  }

  async reload(): Promise<void> {
    if (!userStore.isReady) {
      return;
    }
    this.allNotes = await userStore.getAllNotes();
    this.allDocs = await userStore.getAllDocs();
  }

  /** 筛选后的笔记列表（可切换新→旧 / 旧→新，赛题加分项「排序」） */
  filteredNotes(): NoteEntry[] {
    const kw = this.keyword.trim();
    return this.allNotes
      .filter((n: NoteEntry) => {
        if (this.selTag.length > 0 && n.tag !== this.selTag) {
          return false;
        }
        if (kw.length === 0) {
          return true;
        }
        const site: Site | undefined = SiteRepository.getById(n.siteId);
        const siteName: string = site ? site.name : '';
        const target: string = n.title !== undefined ? n.title : '';
        return n.text.indexOf(kw) >= 0 || siteName.indexOf(kw) >= 0 || n.tag.indexOf(kw) >= 0
          || target.indexOf(kw) >= 0;
      })
      .sort((a: NoteEntry, b: NoteEntry) => this.sortDesc ? b.ts - a.ts : a.ts - b.ts);
  }

  /** 筛选后的按遗址分组 */
  groupedNotes(): NoteGroup[] {
    const notes: NoteEntry[] = this.filteredNotes();
    const groups: NoteGroup[] = [];
    notes.forEach((n: NoteEntry) => {
      let idx: number = -1;
      groups.forEach((x: NoteGroup, i: number) => {
        if (x.siteId === n.siteId) {
          idx = i;
        }
      });
      if (idx < 0) {
        const site: Site | undefined = SiteRepository.getById(n.siteId);
        const ng: NoteGroup = {
          siteId: n.siteId,
          siteName: site ? site.name : n.siteId,
          notes: [n]
        };
        groups.push(ng);
      } else {
        groups[idx].notes.push(n);
      }
    });
    return groups;
  }

  /** 编辑弹层标签选项：固定三档 + 库里已有标签（含自定义）+ 当前标签，避免旧标签丢失 */
  editTagOptions(): string[] {
    const out: string[] = NOTE_TAG_OPTIONS.slice();
    this.allTags().forEach((t: string) => {
      if (t.length > 0 && out.indexOf(t) < 0) {
        out.push(t);
      }
    });
    if (this.editTag.length > 0 && out.indexOf(this.editTag) < 0) {
      out.push(this.editTag);
    }
    return out;
  }

  /** 出现过的全部标签（筛选 chips 动态生成） */
  allTags(): string[] {
    const tags: string[] = [''];
    this.allNotes.forEach((n: NoteEntry) => {
      if (n.tag.length > 0 && tags.indexOf(n.tag) < 0) {
        tags.push(n.tag);
      }
    });
    return tags;
  }

  /** 毫秒时间戳 → 'yyyy-MM-dd HH:mm' */
  fmtTime(ts: number): string {
    const d = new Date(ts);
    const p = (v: number): string => v < 10 ? '0' + v : '' + v;
    return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}`;
  }

  // buildTagOptions / buildSiteOptions 已移除：下拉改用自绘玻璃面板 menuOptions()

  /** 本周（近 7 天）新增数 */
  weekCount(): number {
    const week = Date.now() - 7 * 24 * 3600 * 1000;
    let n = 0;
    this.allNotes.forEach((x: NoteEntry) => {
      if (x.ts >= week) {
        n++;
      }
    });
    return n;
  }

  openDetail(siteId: string, viewId?: string): void {
    const s = SiteRepository.getById(siteId);
    SharedNav.openSite(
      this.getUIContext(),
      viewId !== undefined && viewId.length > 0 ? viewId : `note_${siteId}`,
      siteId,
      s ? s.name : siteId,
      siteIcon(siteId)
    );
  }

  /** 图标底板按遗址类型取渐变（typeFill 入参是类型，不是 id） */
  private siteType(siteId: string): string {
    const s = SiteRepository.getById(siteId);
    return s ? s.type : '';
  }

  private siteLabel(siteId: string): string {
    const s = SiteRepository.getById(siteId);
    return s ? s.name : siteId;
  }

  /**
   * contentKey -> 短标题（用于证据芯片）。
   * 现行键（discovery=d{hash}/event=e{id}/poem=p{id}）按生成器逐条反查；
   * 旧键 d0/e0/p0 仅当后缀纯数字时按下标回退；其余原样返回，杜绝错位显示。
   */
  evidenceLabel(key: string): string {
    const parsed = parseContentKey(key);
    if (parsed === null) {
      return key;
    }
    const site = SiteRepository.getById(parsed.siteId);
    if (!site) {
      return key;
    }
    const itemKey = parsed.itemKey;
    const legacyIdx = (k: string): number => {
      const tail = k.substring(1);
      if (!/^[0-9]+$/.test(tail)) {
        return -1;
      }
      return parseInt(tail, 10);
    };
    if (parsed.kind === 'relic') {
      for (let i = 0; i < site.relics.length; i++) {
        if (site.relics[i].id === itemKey) {
          return site.relics[i].name;
        }
      }
    }
    if (parsed.kind === 'discovery') {
      for (let i = 0; i < site.discovery.length; i++) {
        if (itemKey === discoveryItemKey(site.discovery[i])) {
          return shortTitle(site.discovery[i], 12);
        }
      }
      const idx = itemKey.indexOf('d') === 0 ? legacyIdx(itemKey) : -1;
      if (idx >= 0 && idx < site.discovery.length) {
        return shortTitle(site.discovery[idx], 12);
      }
    }
    if (parsed.kind === 'event') {
      for (let i = 0; i < site.events.length; i++) {
        const ev = site.events[i];
        if (itemKey === eventItemKey(ev.id)) {
          return `${ev.year} ${ev.title}`;
        }
      }
      const idx = itemKey.indexOf('e') === 0 ? legacyIdx(itemKey) : -1;
      if (idx >= 0 && idx < site.events.length) {
        return `${site.events[idx].year} ${site.events[idx].title}`;
      }
    }
    if (parsed.kind === 'poem') {
      for (let i = 0; i < site.poems.length; i++) {
        const p = site.poems[i];
        if (itemKey === poemItemKey(p.id)) {
          return p.title;
        }
      }
      const idx = itemKey.indexOf('p') === 0 ? legacyIdx(itemKey) : -1;
      if (idx >= 0 && idx < site.poems.length) {
        return site.poems[idx].title;
      }
    }
    return key;
  }

  /** 编辑弹层可选证据 */
  editEvidenceOptions(): ContentRef[] {
    const out: ContentRef[] = [];
    const site = SiteRepository.getById(this.editSiteId);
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

  toggleEditEvidence(key: string): void {
    const idx = this.editEvidence.indexOf(key);
    if (idx >= 0) {
      const next = this.editEvidence.slice();
      next.splice(idx, 1);
      this.editEvidence = next;
    } else {
      this.editEvidence = this.editEvidence.concat([key]);
    }
  }

  openNew(): void {
    this.isNew = true;
    this.editId = `n${Date.now()}`;
    this.editSiteId = '';
    this.editKind = 'site';
    this.editItemKey = '';
    this.editTitle = '';
    this.editText = '';
    this.editTag = NOTE_TAG_OPTIONS[0];
    this.openSheet();
  }

  openEdit(n: NoteEntry): void {
    this.isNew = false;
    this.editId = n.id;
    this.editSiteId = n.siteId;
    this.editKind = n.kind !== undefined ? n.kind : 'site';
    this.editItemKey = n.itemKey !== undefined ? n.itemKey : n.siteId;
    this.editTitle = n.title !== undefined ? n.title : '';
    this.editText = n.text;
    this.editTag = n.tag;
    const ev = n.evidence !== undefined ? n.evidence : [];
    this.editEvidence = ev.slice();
    this.openSheet();
  }

  private openSheet(): void {
    this.editOpen = true;
    this.sheetIn = 0;
    this.getUIContext().animateTo({
      duration: Motion.POP_ENTER,
      curve: Motion.EASE_OUT
    }, () => {
      this.sheetIn = 1;
    });
  }

  private closeSheet(): void {
    // 弹层关闭时把玻璃下拉也收掉，避免遮罩滞留
    if (this.openMenu >= 0) {
      this.closeMenu();
    }
    this.showEditTagInput = false;
    this.getUIContext().animateTo({
      duration: Motion.POP_EXIT,
      curve: Motion.EASE_IN
    }, () => {
      this.sheetIn = 0;
    });
    if (this.sheetTimer >= 0) {
      clearTimeout(this.sheetTimer);
    }
    this.sheetTimer = setTimeout(() => {
      this.editOpen = false;
      this.sheetTimer = -1;
    }, Motion.POP_EXIT);
  }

  async saveEdit(): Promise<void> {
    if (this.editSiteId.length === 0 || this.editText.trim().length === 0) {
      return;
    }
    const site: Site | undefined = SiteRepository.getById(this.editSiteId);
    let kind: ContentKind = 'site';
    if (this.editKind === 'relic') {
      kind = 'relic';
    } else if (this.editKind === 'discovery') {
      kind = 'discovery';
    } else if (this.editKind === 'event') {
      kind = 'event';
    } else if (this.editKind === 'poem') {
      kind = 'poem';
    }
    const itemKey: string = this.editItemKey.length > 0 ? this.editItemKey : this.editSiteId;
    const title: string = this.editTitle.length > 0 ? this.editTitle : (site ? site.name : this.editSiteId);
    const ref: ContentRef = {
      kind: kind,
      siteId: this.editSiteId,
      itemKey: itemKey,
      title: title
    };
    await userStore.saveNote(ref, this.editId, this.editText.trim(), this.editTag, this.editEvidence.slice());
    this.closeSheet();
    await this.reload();
  }

  async removeNote(id: string): Promise<void> {
    await userStore.deleteNote(id);
    await this.reload();
  }

  /** 按遗址的 siteId 取显示名 */
  private siteOf(siteId: string): Site | undefined {
    return SiteRepository.getById(siteId);
  }

  /** era / city 分组结果 */
  private groupedByField(field: string): NoteGroup[] {
    const notes: NoteEntry[] = this.filteredNotes();
    const groups: NoteGroup[] = [];
    const orderKeys: string[] = field === 'era' ? ERAS.slice() : CITIES.slice();
    orderKeys.forEach((k: string) => {
      groups.push({ siteId: k, siteName: k, notes: [] });
    });
    notes.forEach((n: NoteEntry) => {
      const s = this.siteOf(n.siteId);
      const key = field === 'era' ? (s ? s.era : '') : (s ? s.city : '');
      groups.forEach((g: NoteGroup) => {
        if (g.siteId === key) {
          g.notes.push(n);
        }
      });
    });
    const out: NoteGroup[] = [];
    groups.forEach((g: NoteGroup) => {
      if (g.notes.length > 0) {
        g.notes.sort((a: NoteEntry, b: NoteEntry) => {
          const sa = this.siteOf(a.siteId);
          const sb = this.siteOf(b.siteId);
          const ea = sa ? eraOrder(sa.era) : 99;
          const eb = sb ? eraOrder(sb.era) : 99;
          if (ea !== eb) {
            return ea - eb;
          }
          return a.ts - b.ts;
        });
        out.push(g);
      }
    });
    return out;
  }

  /**
   * 研学足迹报告：按沿黄五城顺序 + 年代序汇总全部笔记，
   * 写入 doc:trail，随分布式库同步。
   */
  async generateTrailReport(): Promise<void> {
    if (this.allNotes.length === 0) {
      this.mergeMsg = '还没有笔记，无法生成研学足迹';
      return;
    }
    const report = buildTrailReport(this.allNotes, (siteId: string) => {
      return trailResolver(this.siteOf(siteId));
    });
    await userStore.saveDoc({
      siteId: 'trail',
      siteName: '黄河研学足迹',
      content: report.content,
      ts: Date.now()
    });
    this.mergeMsg = `已生成研学足迹（${report.noteCount} 条笔记 / ${report.cityCount} 城）`;
    await this.reload();
    if (this.mergeTimer >= 0) {
      clearTimeout(this.mergeTimer);
    }
    this.mergeTimer = setTimeout(() => {
      this.mergeMsg = '';
      this.mergeTimer = -1;
    }, 3000);
  }

  /**
   * 合并某遗址的全部笔记为一篇结构化知识文档（加分项 3：多端协同编辑「合并」能力）。
   * 按时间升序拼接，逐条带标签与时间戳，写入 doc:{siteId} 后随分布式库跨设备同步。
   */
  async mergeToDoc(siteId: string): Promise<void> {
    const site: Site | undefined = SiteRepository.getById(siteId);
    const siteName: string = site ? site.name : siteId;
    const notes: NoteEntry[] = this.allNotes
      .filter((n: NoteEntry) => n.siteId === siteId)
      .sort((a: NoteEntry, b: NoteEntry) => a.ts - b.ts);
    if (notes.length === 0) {
      return;
    }
    const p = (v: number): string => v < 10 ? '0' + v : '' + v;
    const now = new Date();
    let content = `《${siteName}》研学知识文档\n`;
    content += `合并 ${notes.length} 条笔记 · 生成于 ${now.getFullYear()}-${p(now.getMonth() + 1)}-${p(now.getDate())} ${p(now.getHours())}:${p(now.getMinutes())}\n`;
    content += '━━━━━━━━━━━━━━━━\n\n';
    notes.forEach((n: NoteEntry, i: number) => {
      const target = n.title !== undefined && n.title.length > 0 ? ` → ${n.title}` : '';
      content += `${i + 1}. 【${n.tag}】${target} ${n.text}\n   —— ${this.fmtTime(n.ts)}\n\n`;
    });
    await userStore.saveDoc({ siteId: siteId, siteName: siteName, content: content, ts: Date.now() });
    this.mergeMsg = `已把 ${siteName} 的 ${notes.length} 条笔记合并为知识文档`;
    await this.reload();
    if (this.mergeTimer >= 0) {
      clearTimeout(this.mergeTimer);
    }
    this.mergeTimer = setTimeout(() => {
      this.mergeMsg = '';
      this.mergeTimer = -1;
    }, 3000);
  }

  async removeDoc(siteId: string): Promise<void> {
    await userStore.deleteDoc(siteId);
    await this.reload();
  }

  @Builder
  statCard(icon: string, num: string, label: string) {
    Column({ space: 2 }) {
      VecIcon({ name: icon, iconSize: 20, color: palette(this.isDark).primaryDeep })
      Text(num)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(palette(this.isDark).primaryDeep)
      Text(label)
        .fontSize(10)
        .fontColor(palette(this.isDark).text2)
    }
    .layoutWeight(1)
    .padding({ top: 10, bottom: 10 })
    .borderRadius(RADIUS_MD)
    .backgroundColor(palette(this.isDark).glassColor)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
    .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
    .border({ width: 1, color: palette(this.isDark).glassBorder })
  }

  @Builder
  noteCard(n: NoteEntry, showSite: boolean) {
    Column({ space: 6 }) {
      if (showSite) {
        // 遗址行：点击直达详情
        Row({ space: 8 }) {
          Stack({ alignContent: Alignment.Center }) {
            Text(siteIcon(n.siteId)).fontSize(14)
          }
          .width(30)
          .height(30)
          .borderRadius(8)
          .linearGradient({
            angle: 135,
            colors: [[typeFill(this.siteType(n.siteId)).from, 0], [typeFill(this.siteType(n.siteId)).to, 1]]
          })
          .border({ width: 1, color: palette(this.isDark).glassBorder })

          Text(this.siteLabel(n.siteId))
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(palette(this.isDark).text)
            .layoutWeight(1)
          Text('查看 ›')
            .fontSize(11)
            .fontColor(palette(this.isDark).primary)
        }
        .width('100%')
        .id(`note_${n.siteId}`)
        .onClick(() => {
          this.openDetail(n.siteId, `note_${n.siteId}`);
        })
      }

      Row({ space: 6 }) {
        Text(`# ${n.tag}`)
          .fontSize(10)
          .fontColor(palette(this.isDark).primaryDeep)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .backgroundColor(palette(this.isDark).primarySoft)
          .borderRadius(8)
        Text(this.fmtTime(n.ts))
          .fontSize(10)
          .fontColor(palette(this.isDark).text2)
          .layoutWeight(1)
        // 编辑 / 删除
        Text('✎')
          .fontSize(14)
          .fontColor(palette(this.isDark).primary)
          .padding(4)
          .onClick(() => {
            this.openEdit(n);
          })
        Text('🗑')
          .fontSize(13)
          .padding(4)
          .onClick(() => {
            this.removeNote(n.id);
          })
      }
      .width('100%')

      Row({ space: 6 }) {
        Text(n.kind !== undefined && n.kind !== 'site'
          ? (n.kind === 'relic' ? '文物' : n.kind === 'discovery' ? '发现'
            : n.kind === 'event' ? '事件' : '诗词')
          : '遗址')
          .fontSize(9)
          .fontColor('#FFFFFF')
          .padding({ left: 5, right: 5, top: 1, bottom: 1 })
          .borderRadius(4)
          .backgroundColor(palette(this.isDark).primary)
        Text(n.title !== undefined && n.title.length > 0 ? n.title : this.siteLabel(n.siteId))
          .fontSize(11)
          .fontColor(palette(this.isDark).primaryDeep)
          .layoutWeight(1)
          .maxLines(1)
      }
      .width('100%')

      Text(n.text)
        .fontSize(13)
        .fontColor(palette(this.isDark).text)
        .maxLines(4)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

      if (n.evidence !== undefined && n.evidence.length > 0) {
        Flex({ wrap: FlexWrap.Wrap }) {
          Text('关联')
            .fontSize(9)
            .fontColor(palette(this.isDark).primaryDeep)
            .margin({ right: 4 })
          ForEach(n.evidence, (k: string) => {
            Text(this.evidenceLabel(k))
              .fontSize(9)
              .fontColor(palette(this.isDark).primaryDeep)
              .padding({ left: 5, right: 5, top: 2, bottom: 2 })
              .margin({ right: 4, bottom: 3 })
              .borderRadius(6)
              .backgroundColor(palette(this.isDark).primarySoft)
          }, (k: string) => k)
        }
        .width('100%')
      }
    }
    .alignItems(HorizontalAlign.Start)
    .padding(12)
    .borderRadius(RADIUS_LG)
    .backgroundColor(palette(this.isDark).glassColor)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
    .border({ width: 1, color: palette(this.isDark).glassBorder })
    .shadow(glassShadow(this.isDark))
    .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
    .stateStyles({
      normal: {
        .scale({ x: 1, y: 1 })
      },
      pressed: {
        .scale({ x: Motion.PRESS_SCALE, y: Motion.PRESS_SCALE })
      }
    })
    .transition(TransitionEffect.opacity(0.01).combine(TransitionEffect.translate({ y: 14 }))
      .animation({ duration: Motion.DUR_SMALL, curve: Motion.CURVE_ENTER }))
  }

  // ===== 玻璃下拉面板（与 ExploreTab 同一套：触发器实测坐标 + 根 Stack 顶层挂面板）=====

  /** 下拉完全展开高度：行高 36 + 上下 padding 6，上限 266 */
  private fullMenuHeight(): number {
    return Math.min(266, this.menuOptions().length * 36 + 12);
  }

  /** 当前展开下拉的选项列表（标签菜单首位固定「全部标签」） */
  private menuOptions(): string[] {
    const opts: string[] = [];
    if (this.openMenu === 0) {
      opts.push('全部标签');
      this.allTags().forEach((t: string) => {
        if (t.length > 0) {
          opts.push(t);
        }
      });
    } else {
      SiteRepository.getAll().forEach((s: Site) => {
        opts.push(`${s.name}（${s.city}）`);
      });
    }
    return opts;
  }

  /** 当前选中项下标（-1 = 未选中） */
  private menuSelIndex(): number {
    if (this.openMenu === 0) {
      return this.selTag.length === 0 ? 0 : this.allTags().indexOf(this.selTag);
    }
    const all: Site[] = SiteRepository.getAll();
    for (let i = 0; i < all.length; i++) {
      if (all[i].id === this.editSiteId) {
        return i;
      }
    }
    return -1;
  }

  private pickOption(idx: number): void {
    if (this.openMenu === 0) {
      this.selTag = idx === 0 ? '' : this.allTags()[idx];
    } else {
      const all: Site[] = SiteRepository.getAll();
      if (idx >= 0 && idx < all.length) {
        this.editSiteId = all[idx].id;
      }
    }
    this.closeMenu();
  }

  /**
   * 展开第 id 个下拉：贴触发器下方，放不下翻到触发器上方（避开悬浮导航胶囊），
   * 高度从 0 弹性长到满。
   */
  private openMenuAt(id: number): void {
    if (this.openMenu === id) {
      this.closeMenu();
      return;
    }
    let rootOffsetX = 0;
    let rootOffsetY = 0;
    let rootW = 0;
    let rootH = 0;
    let trigX = 0;
    let trigY = 0;
    let trigH = 0;
    let trigW = 0;
    try {
      const root = componentUtils.getRectangleById('notesRoot');
      const trig = componentUtils.getRectangleById(`ntdd${id}`);
      rootOffsetX = root.windowOffset.x;
      rootOffsetY = root.windowOffset.y;
      rootW = root.size.width;
      rootH = root.size.height;
      trigX = trig.windowOffset.x;
      trigY = trig.windowOffset.y;
      trigH = trig.size.height;
      trigW = trig.size.width;
    } catch (e) {
      this.closeMenu();
      return;
    }
    const ui = this.getUIContext();
    let x = ui.px2vp(trigX - rootOffsetX);
    let y = ui.px2vp(trigY + trigH - rootOffsetY) + 4;
    const w = ui.px2vp(trigW);
    // 夹紧到根容器内，避免右/下出界
    const rootWVp = ui.px2vp(rootW);
    const rootHVp = ui.px2vp(rootH);
    if (x + w > rootWVp - 8) {
      x = Math.max(8, rootWVp - w - 8);
    }
    if (x < 8) {
      x = 8;
    }
    // 悬浮导航胶囊占底部约 58vp，面板不压它；放不下则翻到触发器上方
    const bottomLimit = rootHVp - 70;
    const panelH = this.fullMenuHeight();
    if (y + panelH > bottomLimit) {
      const above: number = ui.px2vp(trigY - rootOffsetY) - panelH - 4;
      y = above >= 8 ? above : Math.max(8, bottomLimit - panelH);
    }
    if (y < 8) {
      y = 8;
    }
    this.popupX = x;
    this.popupY = y;
    this.popupW = w;
    // 先置零再开启动画，保证「从 0 长出」
    this.menuH = 0;
    this.menuOpacity = 0;
    this.openMenu = id;
    this.menuOpenAnim = true;
    ui.animateTo({
      duration: Motion.POP_ENTER,
      curve: Motion.EASE_OUT
    }, () => {
      this.menuH = this.fullMenuHeight();
      this.menuOpacity = 1;
    });
  }

  private closeMenu(): void {
    const ui = this.getUIContext();
    this.menuOpenAnim = false;
    ui.animateTo({
      duration: Motion.POP_EXIT,
      curve: Motion.EASE_IN
    }, () => {
      this.menuH = 0;
      this.menuOpacity = 0;
    });
    if (this.menuCloseTimer >= 0) {
      clearTimeout(this.menuCloseTimer);
    }
    this.menuCloseTimer = setTimeout(() => {
      if (!this.menuOpenAnim) {
        this.openMenu = -1;
      }
      this.menuCloseTimer = -1;
    }, Motion.POP_EXIT);
  }

  /** 毛玻璃下拉面板：从触发器下方弹性长出，选中项琥珀高亮 */
  @Builder
  menuPanel() {
    Column() {
      Scroll() {
        Column({ space: 2 }) {
          ForEach(this.menuOptions(), (opt: string, idx: number) => {
            Row({ space: 6 }) {
              Text(opt)
                .fontSize(13)
                .fontColor(this.menuSelIndex() === idx ? palette(this.isDark).primary : palette(this.isDark).text)
                .fontWeight(this.menuSelIndex() === idx ? FontWeight.Bold : FontWeight.Normal)
                .maxLines(1)
                .layoutWeight(1)
              if (this.menuSelIndex() === idx) {
                Text('✓')
                  .fontSize(13)
                  .fontColor(palette(this.isDark).primary)
              }
            }
            .width('100%')
            .height(36)
            .padding({ left: 12, right: 12 })
            .borderRadius(10)
            .backgroundColor(this.menuSelIndex() === idx ? palette(this.isDark).primarySoft : 'rgba(0, 0, 0, 0)')
            .onClick(() => {
              this.pickOption(idx);
            })
          }, (opt: string, idx: number) => `${this.openMenu}_${idx}`)
        }
        .width('100%')
        .padding({ top: 6, bottom: 6 })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width(this.popupW)
    .height(this.menuH)
    .clip(true)
    .borderRadius(RADIUS_MD)
    // 更透的液态玻璃：大模糊半径，下层内容隐约可见
    .backgroundEffect({ radius: 36, color: palette(this.isDark).glassColor, saturation: 2.2 })
    .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
    .border({ width: 1, color: palette(this.isDark).glassColor })
    .shadow({ radius: 28, color: 'rgba(120, 80, 20, 0.20)', offsetX: 0, offsetY: 10 })
    .opacity(this.menuOpacity)
    .position({ x: this.popupX, y: this.popupY })
  }

  build() {
    Stack() {
      AppBackground()
      Column({ space: 10 }) {
        Row() {
          Text('研学笔记')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(palette(this.isDark).text)
          Blank()
          // 新建笔记
          Text('＋ 写笔记')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .linearGradient({ angle: 135, colors: [['#F59E0B', 0], ['#D97706', 1]] })
            .borderRadius(18)
            .shadow({ radius: 8, color: 'rgba(217, 119, 6, 0.35)', offsetX: 0, offsetY: 3 })
            .onClick(() => {
              this.openNew();
            })
        }
        .width('100%')
        .margin({ top: 16 })

        // 统计卡
        Row({ space: 8 }) {
          this.statCard('doc', `${this.allNotes.length}`, '笔记总数')
          this.statCard('building', `${this.groupedNotes().length}`, '涉及遗址')
          this.statCard('flame', `${this.weekCount()}`, '本周新增')
        }
        .width('100%')

        // 搜索
        TextInput({ placeholder: '搜索笔记内容 / 遗址名 / 标签…' })
          .height(40)
          .borderRadius(RADIUS_MD)
          .backgroundColor(palette(this.isDark).inputBg)
          .backgroundEffect({
            radius: palette(this.isDark).blurRadius,
            color: palette(this.isDark).inputBg,
            saturation: palette(this.isDark).saturation
          })
          .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
          .border({ width: 1, color: palette(this.isDark).glassBorder })
          .onChange((v: string) => {
            this.keyword = v;
          })

        // 视图切换 + 标签筛选（Flex 换行，避免小屏溢出）
        Flex({ wrap: FlexWrap.Wrap }) {
          Text('时间流')
            .fontSize(12)
            .fontWeight(this.viewMode === 'time' ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.viewMode === 'time' ? '#FFFFFF' : palette(this.isDark).text2)
            .padding({ left: 11, right: 11, top: 6, bottom: 6 })
            .margin({ right: 6, bottom: 6 })
            .borderRadius(14)
            .backgroundColor(this.viewMode === 'time' ? palette(this.isDark).primary : palette(this.isDark).primarySoft)
            .onClick(() => {
              this.viewMode = 'time';
            })
          Text('按遗址')
            .fontSize(12)
            .fontWeight(this.viewMode === 'site' ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.viewMode === 'site' ? '#FFFFFF' : palette(this.isDark).text2)
            .padding({ left: 11, right: 11, top: 6, bottom: 6 })
            .margin({ right: 6, bottom: 6 })
            .borderRadius(14)
            .backgroundColor(this.viewMode === 'site' ? palette(this.isDark).primary : palette(this.isDark).primarySoft)
            .onClick(() => {
              this.viewMode = 'site';
            })
          Text('年代')
            .fontSize(12)
            .fontWeight(this.viewMode === 'era' ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.viewMode === 'era' ? '#FFFFFF' : palette(this.isDark).text2)
            .padding({ left: 11, right: 11, top: 6, bottom: 6 })
            .margin({ right: 6, bottom: 6 })
            .borderRadius(14)
            .backgroundColor(this.viewMode === 'era' ? palette(this.isDark).primary : palette(this.isDark).primarySoft)
            .onClick(() => {
              this.viewMode = 'era';
            })
          Text('城市')
            .fontSize(12)
            .fontWeight(this.viewMode === 'city' ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.viewMode === 'city' ? '#FFFFFF' : palette(this.isDark).text2)
            .padding({ left: 11, right: 11, top: 6, bottom: 6 })
            .margin({ right: 6, bottom: 6 })
            .borderRadius(14)
            .backgroundColor(this.viewMode === 'city' ? palette(this.isDark).primary : palette(this.isDark).primarySoft)
            .onClick(() => {
              this.viewMode = 'city';
            })
          Text(`文档 ${this.allDocs.length}`)
            .fontSize(12)
            .fontWeight(this.viewMode === 'doc' ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.viewMode === 'doc' ? '#FFFFFF' : palette(this.isDark).text2)
            .padding({ left: 11, right: 11, top: 6, bottom: 6 })
            .margin({ right: 6, bottom: 6 })
            .borderRadius(14)
            .backgroundColor(this.viewMode === 'doc' ? 'rgba(58, 147, 168, 0.9)' : 'rgba(58, 147, 168, 0.12)')
            .onClick(() => {
              this.viewMode = 'doc';
            })
          if (this.viewMode !== 'doc') {
            Text(this.sortDesc ? '新→旧' : '旧→新')
              .fontSize(11)
              .fontColor(palette(this.isDark).primaryDeep)
              .padding({ left: 8, right: 8, top: 5, bottom: 5 })
              .margin({ right: 6, bottom: 6 })
              .borderRadius(10)
              .backgroundColor(palette(this.isDark).primarySoft)
              .onClick(() => {
                this.sortDesc = !this.sortDesc;
              })
          }
          if (this.allTags().length > 0 && this.viewMode !== 'doc') {
            Row() {
              Text(this.selTag.length === 0 ? '全部标签' : this.selTag)
                .fontSize(11)
                .fontWeight(this.selTag.length === 0 ? FontWeight.Normal : FontWeight.Medium)
                .fontColor(this.openMenu === 0 ? palette(this.isDark).primary : palette(this.isDark).text)
                .maxLines(1)
                .layoutWeight(1)
              Text('▾')
                .fontSize(9)
                .fontColor(this.openMenu === 0 ? palette(this.isDark).primary : palette(this.isDark).text2)
                .rotate({ angle: this.openMenu === 0 ? 180 : 0 })
            }
            .id('ntdd0')
            .onClick(() => {
              this.openMenuAt(0);
            })
            .height(32)
            .width('100%')
            .padding({ left: 10, right: 10 })
            .backgroundColor(this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor)
            .backgroundEffect({
              radius: palette(this.isDark).blurRadius,
              color: palette(this.isDark).glassColor,
              saturation: palette(this.isDark).saturation
            })
            .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
            .border({ width: 1, color: palette(this.isDark).glassBorder })
            .borderRadius(14)
            .margin({ bottom: 6 })
          }
        }
        .width('100%')

        // 合并结果提示
        if (this.mergeMsg.length > 0) {
          Text(this.mergeMsg)
            .fontSize(12)
            .fontColor(palette(this.isDark).primaryDeep)
            .width('100%')
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .borderRadius(RADIUS_MD)
            .backgroundColor('rgba(58, 147, 168, 0.10)')
        }

        // 列表区
        Scroll() {
          Column({ space: 10 }) {
            if (this.allNotes.length === 0) {
              Column({ space: 10 }) {
                VecIcon({ name: 'book', iconSize: 48, color: palette(this.isDark).primaryDeep })
                Text('还没有笔记')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(palette(this.isDark).text)
                Text('在遗址详情页或点右上角「写笔记」，\n记录你的研学足迹')
                  .fontSize(12)
                  .fontColor(palette(this.isDark).text2)
                  .textAlign(TextAlign.Center)
                Text('去探索文化遗产 →')
                  .fontSize(13)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(palette(this.isDark).primary)
                  .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                  .backgroundColor(palette(this.isDark).primarySoft)
                  .borderRadius(16)
                  .onClick(() => {
                    // 切到主容器「探索」Tab（不跳死某个城市的列表）
                    AppStorage.setOrCreate('mainTab', 1);
                  })
              }
              .width('100%')
              .padding({ top: 50 })
            } else if (this.filteredNotes().length === 0 && this.viewMode !== 'doc') {
              Text('没有匹配的笔记，换个关键词或标签')
                .fontSize(13)
                .fontColor(palette(this.isDark).text2)
                .margin({ top: 40 })
            } else if (this.viewMode === 'time') {
              // 时间流
              ForEach(this.filteredNotes(), (n: NoteEntry) => {
                this.noteCard(n, true)
              }, (n: NoteEntry) => n.id + n.ts)
            } else if (this.viewMode === 'site') {
              // 按遗址分组
              ForEach(this.groupedNotes(), (g: NoteGroup) => {
                Column({ space: 8 }) {
                  Row({ space: 8 }) {
                    Text(siteIcon(g.siteId)).fontSize(16)
                    Text(g.siteName)
                      .fontSize(14)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(palette(this.isDark).text)
                    Text(`${g.notes.length} 条`)
                      .fontSize(11)
                      .fontColor(palette(this.isDark).text2)
                    Blank()
                    // 合并（加分项 3：多端协同编辑「合并」能力）
                    Text('合并为文档')
                      .fontSize(11)
                      .fontColor('#FFFFFF')
                      .padding({ left: 9, right: 9, top: 4, bottom: 4 })
                      .borderRadius(10)
                      .backgroundColor('rgba(58, 147, 168, 0.9)')
                      .onClick(() => {
                        this.mergeToDoc(g.siteId);
                      })
                    Text('详情 ›')
                      .fontSize(11)
                      .fontColor(palette(this.isDark).primary)
                      .id(`note_${g.siteId}`)
                      .onClick(() => {
                        this.openDetail(g.siteId, `note_${g.siteId}`);
                      })
                  }
                  .width('100%')

                  ForEach(g.notes, (n: NoteEntry) => {
                    this.noteCard(n, false)
                  }, (n: NoteEntry) => n.id + n.ts)
                }
                .width('100%')
              }, (g: NoteGroup) => g.siteId)
            } else if (this.viewMode === 'era' || this.viewMode === 'city') {
              // 时空双轴投影：年代 / 城市
              ForEach(this.groupedByField(this.viewMode), (g: NoteGroup) => {
                Column({ space: 8 }) {
                  Row({ space: 8 }) {
                    Text(this.viewMode === 'era' ? '⏳' : '📍')
                      .fontSize(14)
                    Text(g.siteName)
                      .fontSize(14)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(palette(this.isDark).text)
                    Text(`${g.notes.length} 条`)
                      .fontSize(11)
                      .fontColor(palette(this.isDark).text2)
                  }
                  .width('100%')

                  ForEach(g.notes, (n: NoteEntry) => {
                    this.noteCard(n, true)
                  }, (n: NoteEntry) => n.id + n.ts)
                }
                .width('100%')
              }, (g: NoteGroup) => `${this.viewMode}_${g.siteId}`)
            } else {
              // 知识文档视图
              Text('生成研学足迹')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
                .textAlign(TextAlign.Center)
                .width('100%')
                .padding(10)
                .borderRadius(RADIUS_MD)
                .backgroundColor('rgba(58, 147, 168, 0.9)')
                .onClick(() => {
                  this.generateTrailReport();
                })
              if (this.allDocs.length === 0) {
                Text('还没有知识文档。\n可点上方「生成研学足迹」，或在「按遗址」视图合并单站笔记。')
                  .fontSize(12)
                  .fontColor(palette(this.isDark).text2)
                  .width('100%')
                  .padding(16)
                  .borderRadius(RADIUS_MD)
                  .backgroundColor('rgba(58, 147, 168, 0.06)')
              }
              ForEach(this.allDocs, (d: DocEntry) => {
                Column({ space: 6 }) {
                  Row({ space: 8 }) {
                    Text(siteIcon(d.siteId)).fontSize(16)
                    Text(d.siteName)
                      .fontSize(14)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(palette(this.isDark).text)
                      .layoutWeight(1)
                    Text('删除')
                      .fontSize(10)
                      .fontColor(palette(this.isDark).text2)
                      .onClick(() => {
                        this.removeDoc(d.siteId);
                      })
                  }
                  .width('100%')

                  Text(d.content)
                    .fontSize(12)
                    .fontColor(palette(this.isDark).text)
                    .lineHeight(19)
                    .maxLines(5)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width('100%')

                  Row() {
                    Text(new Date(d.ts).toLocaleString())
                      .fontSize(10)
                      .fontColor(palette(this.isDark).text2)
                      .layoutWeight(1)
                    Text('查看全文 ›')
                      .fontSize(11)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(palette(this.isDark).primary)
                      .onClick(() => {
                        this.docContent = d.content;
                        this.docSiteName = d.siteName;
                        this.docViewOpen = true;
                      })
                  }
                  .width('100%')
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
                .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
                .stateStyles({
                  normal: {
                    .scale({ x: 1, y: 1 })
                  },
                  pressed: {
                    .scale({ x: Motion.PRESS_SCALE, y: Motion.PRESS_SCALE })
                  }
                })
                .transition(TransitionEffect.opacity(0.01).combine(TransitionEffect.translate({ y: 14 }))
                  .animation({ duration: Motion.DUR_SMALL, curve: Motion.CURVE_ENTER }))
                .border({ width: 1, color: palette(this.isDark).glassBorder })
              }, (d: DocEntry) => `${d.siteId}_${d.ts}`)
            }
          }
          .padding({ bottom: NAV_SAFE_BOTTOM })
          .constraintSize({ maxWidth: CONTENT_MAX_WIDTH })
          .width('100%')
        }
        .layoutWeight(1)
        .align(Alignment.Top)
        .scrollBar(BarState.Off)
      }
      .padding({ left: 16, right: 16 })
      .width('100%')
      .height('100%')

      // ===== 编辑 / 新建弹层（澎湃：底部上浮 + 缩放展开）=====
      if (this.editOpen) {
        Column() {
          Blank()
          Column({ space: 10 }) {
            Row() {
              Text(this.isNew ? '写笔记' : '编辑笔记')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(palette(this.isDark).text)
              Blank()
              Text('✕')
                .fontSize(16)
                .fontColor(palette(this.isDark).text2)
                .onClick(() => {
                  this.closeSheet();
                })
            }
            .width('100%')

            // 遗址选择（新建时必选；编辑时只读展示）
            if (this.isNew) {
              Row() {
                Text(this.editSiteId.length === 0 ? '选择遗址' : this.siteLabel(this.editSiteId))
                  .fontSize(12)
                  .fontColor(this.editSiteId.length === 0 ? palette(this.isDark).text3 : palette(this.isDark).text)
                  .maxLines(1)
                  .layoutWeight(1)
                Text('▾')
                  .fontSize(10)
                  .fontColor(this.openMenu === 1 ? palette(this.isDark).primary : palette(this.isDark).text2)
                  .rotate({ angle: this.openMenu === 1 ? 180 : 0 })
              }
              .id('ntdd1')
              .onClick(() => {
                this.openMenuAt(1);
              })
              .height(36)
              .width('100%')
              .padding({ left: 10, right: 10 })
              .backgroundColor(this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
              .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
              .border({ width: 1, color: palette(this.isDark).glassBorder })
              .borderRadius(RADIUS_MD)
              .width('100%')
            } else {
              Row({ space: 8 }) {
                Text(siteIcon(this.editSiteId)).fontSize(14)
                Text(this.siteLabel(this.editSiteId))
                  .fontSize(13)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(palette(this.isDark).text)
              }
              .width('100%')
            }

            // 正文
            TextArea({ text: this.editText, placeholder: '记录你的所见所想…' })
              .height(100)
              .borderRadius(RADIUS_MD)
              .backgroundColor(palette(this.isDark).inputBg)
              .onChange((v: string) => {
                this.editText = v;
              })

            // 标签（固定三档 + 已有标签，可换行）
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.editTagOptions(), (t: string) => {
                Text(t)
                  .fontSize(12)
                  .fontWeight(this.editTag === t ? FontWeight.Bold : FontWeight.Normal)
                  .fontColor(this.editTag === t ? '#FFFFFF' : palette(this.isDark).text2)
                  .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                  .margin({ right: 6, bottom: 6 })
                  .borderRadius(14)
                  .backgroundColor(this.editTag === t ? palette(this.isDark).primary : palette(this.isDark).primarySoft)
                  .onClick(() => {
                    this.editTag = t;
                  })
              }, (t: string) => t)
              Text('＋ 自定义')
                .fontSize(12)
                .fontColor(palette(this.isDark).primaryDeep)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .margin({ right: 6, bottom: 6 })
                .borderRadius(14)
                .backgroundColor('transparent')
                .border({ width: 1, color: palette(this.isDark).primaryDeep, style: BorderStyle.Dashed })
                .onClick(() => {
                  this.showEditTagInput = !this.showEditTagInput;
                })
            }
            .width('100%')
            if (this.showEditTagInput) {
              Row({ space: 8 }) {
                TextInput({ placeholder: '自定义标签（≤8字）', text: this.customTagInput })
                  .height(40)
                  .layoutWeight(1)
                  .fontSize(14)
                  .fontColor(palette(this.isDark).text)
                  .placeholderColor(palette(this.isDark).text3)
                  .backgroundColor(palette(this.isDark).inputBg)
                  .onChange((v: string) => {
                    this.customTagInput = v;
                  })
                Text('确定')
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                  .padding({ left: 16, right: 16, top: 9, bottom: 9 })
                  .borderRadius(18)
                  .backgroundColor(palette(this.isDark).primary)
                  .onClick(() => {
                    const t = this.customTagInput.trim();
                    if (t.length > 0) {
                      this.editTag = t.substring(0, 8);
                    }
                    this.showEditTagInput = false;
                  })
              }
              .width('100%')
            }

            // 证据锚（可增删）
            Text(`关联材料（可选）已选 ${this.editEvidence.length} 条`)
              .fontSize(10)
              .fontColor(palette(this.isDark).text2)
              .width('100%')
              .margin({ top: 6 })
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.editEvidenceOptions(), (opt: ContentRef) => {
                Text(opt.title)
                  .fontSize(10)
                  .fontColor(this.editEvidence.indexOf(contentKey(opt)) >= 0 ? '#FFFFFF' : palette(this.isDark).primaryDeep)
                  .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                  .margin({ right: 6, bottom: 6 })
                  .borderRadius(10)
                  .backgroundColor(this.editEvidence.indexOf(contentKey(opt)) >= 0 ? palette(this.isDark).primary : palette(this.isDark).primarySoft)
                  .onClick(() => {
                    this.toggleEditEvidence(contentKey(opt));
                  })
              }, (opt: ContentRef) => contentKey(opt))
            }
            .width('100%')

            // 保存
            Text('保存（自动同步到其他设备）')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .textAlign(TextAlign.Center)
              .width('100%')
              .padding(12)
              .borderRadius(RADIUS_MD)
              .linearGradient({ angle: 135, colors: [['#F59E0B', 0], ['#D97706', 1]] })
              .opacity(this.editSiteId.length > 0 && this.editText.trim().length > 0 ? 1.0 : 0.45)
              .onClick(() => {
                this.saveEdit();
              })
          }
          .padding(16)
          .borderRadius({ topLeft: 20, topRight: 20 })
          .backgroundColor(palette(this.isDark).sheetBg)
          .backgroundEffect({
            radius: palette(this.isDark).blurRadius,
            color: palette(this.isDark).glassColor,
            saturation: palette(this.isDark).saturation
          })
          .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
          .border({ width: 1, color: palette(this.isDark).glassBorder })
          // 避让悬浮导航胶囊（胶囊高 44 + bottom margin 14），不再与导航重合
          .margin({ bottom: NAV_SHEET_GAP })
          // 澎湃弹层：从底部上浮 + 轻缩放展开
          .opacity(this.sheetIn)
          .scale({ x: 0.94 + 0.06 * this.sheetIn, y: 0.94 + 0.06 * this.sheetIn })
          .translate({ y: (1 - this.sheetIn) * 40 })
        }
        .width('100%')
        .height('100%')
        .backgroundColor(palette(this.isDark).scrim)
        .onClick(() => {
          // 点遮罩不关闭，避免误触丢内容；右上角 ✕ 关闭
        })
      }

      // ===== 知识文档全文查看弹层 =====
      if (this.docViewOpen) {
        Column() {
          Blank()
          Column({ space: 10 }) {
            Row() {
              Text(`📄 ${this.docSiteName} · 知识文档`)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(palette(this.isDark).text)
                .layoutWeight(1)
              Text('✕')
                .fontSize(16)
                .fontColor(palette(this.isDark).text2)
                .onClick(() => {
                  this.docViewOpen = false;
                })
            }
            .width('100%')

            Scroll() {
              Text(this.docContent)
                .fontSize(13)
                .fontColor(palette(this.isDark).text)
                .lineHeight(22)
                .width('100%')
            }
            .align(Alignment.Top)
            .scrollBar(BarState.Off)
            .height(320)
          }
          .padding(16)
          .borderRadius(20)
          .backgroundColor(palette(this.isDark).sheetBg)
          .backgroundEffect({
            radius: palette(this.isDark).blurRadius,
            color: palette(this.isDark).glassColor,
            saturation: palette(this.isDark).saturation
          })
          .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
          .border({ width: 1, color: palette(this.isDark).glassBorder })
          .margin({ left: 16, right: 16, bottom: 78 })
        }
        .width('100%')
        .height('100%')
        .backgroundColor(palette(this.isDark).scrim)
        .onClick(() => {
          this.docViewOpen = false;
        })
      }

      // ===== 玻璃下拉：透明遮罩（点空白收起）+ 毛玻璃面板（根 Stack 顶层，盖住列表与弹层）=====
      if (this.openMenu >= 0) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.isDark ? 'rgba(0,0,0,0.25)' : 'rgba(60,40,10,0.05)')
          .onClick(() => {
            this.closeMenu();
          })
        this.menuPanel()
      }
    }
    .id('notesRoot')
    .width('100%')
    .height('100%')
  }
}
