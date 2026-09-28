import { Site, ERAS, TYPES, CITIES } from '../model/Site';
import { SiteRepository } from '../data/SiteRepository';
import { siteIcon, typeFill } from '../data/SiteIcon';
import { componentUtils } from '@kit.ArkUI';
import {
  Theme, isDark, RADIUS_MD, RADIUS_LG, AppBackground, NAV_SAFE_BOTTOM, CONTENT_MAX_WIDTH, palette, glassShadow } from '../theme/Theme';
import { Motion } from '../theme/Motion';
import { SharedNav } from '../utils/SharedNav';

/**
 * 探索页：三维度筛选（年代/类型/城市）+ 关键词检索（赛题必做功能 1）
 * 筛选器为自绘玻璃下拉（此前横滑 chips 被用户否掉——视觉像进度条；
 * 系统 Select 弹层不支持毛玻璃背景，故自绘：触发器 + 根 Stack 挂玻璃面板，
 * 面板位置用 componentUtils 取触发器窗口坐标换算，保证贴着按钮下方弹出）
 */
@Component
export struct ExploreTab {
  @StorageLink('isDark') isDark: boolean = false;
  @State keyword: string = '';
  @State selEra: string = '';
  @State selType: string = '';
  @State selCity: string = '';
  @State results: Site[] = [];
  /** 当前展开的下拉：0 年代 / 1 类型 / 2 城市 / -1 全收起 */
  @State openMenu: number = -1;
  /** 玻璃面板位置与宽度（vp，由触发器实测坐标换算） */
  @State popupX: number = 0;
  @State popupY: number = 0;
  @State popupW: number = 0;
  /** 澎湃风格展开：高度从 0 长到满 + 渐显 + 触发器箭头旋转 */
  @State menuH: number = 0;
  @State menuOpacity: number = 0;
  @State menuOpenAnim: boolean = false;
  private closeTimer: number = -1;

  aboutToAppear(): void {
    this.doFilter();
  }

  aboutToDisappear(): void {
    if (this.closeTimer >= 0) {
      clearTimeout(this.closeTimer);
      this.closeTimer = -1;
    }
  }

  doFilter(): void {
    this.results = SiteRepository.filter(this.selEra, this.selType, this.selCity, this.keyword);
  }

  openDetail(id: string): void {
    // 下拉若还开着，先收起再飞，避免两套动画叠
    if (this.openMenu >= 0) {
      this.closeMenu();
    }
    const s = SiteRepository.getById(id);
    SharedNav.openSite(
      this.getUIContext(),
      `explore_${id}`,
      id,
      s ? s.name : id,
      siteIcon(id)
    );
  }

  /** 下拉完全展开高度：行高 36 + 上下 padding 6，上限 266 */
  private fullMenuHeight(): number {
    const n: number = this.menuOptions().length;
    return Math.min(266, n * 36 + 12);
  }

  /**
   * 展开第 id 个下拉：贴触发器下方，高度从 0 弹性长到满（贴近澎湃 OS 下拉手感）。
   * 面板顶边锚在点击处，clip 裁切，看起来像从按钮「长出来」。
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
      const root = componentUtils.getRectangleById('exploreRoot');
      const trig = componentUtils.getRectangleById(`dd${id}`);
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
    const panelH = this.fullMenuHeight();
    if (y + panelH > rootHVp - 12) {
      y = Math.max(12, rootHVp - panelH - 12);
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
    if (this.closeTimer >= 0) {
      clearTimeout(this.closeTimer);
    }
    this.closeTimer = setTimeout(() => {
      if (!this.menuOpenAnim) {
        this.openMenu = -1;
      }
      this.closeTimer = -1;
    }, Motion.POP_EXIT);
  }

  /** 当前展开下拉的选项列表（首位固定「全部」） */
  private menuOptions(): string[] {
    const opts: string[] = ['全部'];
    const src: string[] = this.openMenu === 0 ? ERAS : this.openMenu === 1 ? TYPES : CITIES;
    src.forEach((v: string) => {
      opts.push(v);
    });
    return opts;
  }

  /** 某菜单当前选中项下标（0 = 全部） */
  private selIndexOf(m: number): number {
    if (m === 0) {
      return this.selEra.length === 0 ? 0 : ERAS.indexOf(this.selEra) + 1;
    }
    if (m === 1) {
      return this.selType.length === 0 ? 0 : TYPES.indexOf(this.selType) + 1;
    }
    return this.selCity.length === 0 ? 0 : CITIES.indexOf(this.selCity) + 1;
  }

  private pickOption(idx: number): void {
    const m: number = this.openMenu;
    if (m === 0) {
      this.selEra = idx === 0 ? '' : ERAS[idx - 1];
    } else if (m === 1) {
      this.selType = idx === 0 ? '' : TYPES[idx - 1];
    } else if (m === 2) {
      this.selCity = idx === 0 ? '' : CITIES[idx - 1];
    }
    this.doFilter();
    this.closeMenu();
  }

  /** 玻璃筛选触发器（胶囊，展开时琥珀描边高亮） */
  @Builder
  filterTrigger(id: number, placeholder: string) {
    Row({ space: 4 }) {
      Text(this.menuLabel(id, placeholder))
        .fontSize(12)
        .fontWeight(this.menuLabel(id, placeholder) === placeholder ? FontWeight.Normal : FontWeight.Medium)
        .fontColor(this.openMenu === id ? palette(this.isDark).primary : palette(this.isDark).text)
        .maxLines(1)
      Text('▾')
        .fontSize(10)
        .fontColor(this.openMenu === id ? palette(this.isDark).primary : palette(this.isDark).text2)
        .rotate({ angle: this.openMenu === id ? 180 : 0 })
    }
    .justifyContent(FlexAlign.Center)
    .id(`dd${id}`)
    .layoutWeight(1)
    .height(34)
    .borderRadius(RADIUS_MD)
    .backgroundEffect({
      radius: palette(this.isDark).blurRadius,
      color: this.openMenu === id
        ? (this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor)
        : palette(this.isDark).inputBg,
      saturation: palette(this.isDark).saturation
    })
    .border({ width: 1, color: this.openMenu === id ? 'rgba(217, 119, 6, 0.45)' : palette(this.isDark).glassBorder })
    .shadow(glassShadow(this.isDark))
    .onClick(() => {
      this.openMenuAt(id);
    })
  }

  /** 筛选下拉选项：首位「全部」+ 维度值 */
  private buildFilterOptions(src: string[], placeholder: string): SelectOption[] {
    const opts: SelectOption[] = [{ value: `全部${placeholder}` }];
    src.forEach((v: string) => {
      opts.push({ value: v });
    });
    return opts;
  }

  private menuLabel(id: number, placeholder: string): string {
    if (id === 0) {
      return this.selEra.length === 0 ? placeholder : this.selEra;
    }
    if (id === 1) {
      return this.selType.length === 0 ? placeholder : this.selType;
    }
    return this.selCity.length === 0 ? placeholder : this.selCity;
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
                .fontColor(this.selIndexOf(this.openMenu) === idx ? palette(this.isDark).primary : palette(this.isDark).text)
                .fontWeight(this.selIndexOf(this.openMenu) === idx ? FontWeight.Bold : FontWeight.Normal)
                .layoutWeight(1)
              if (this.selIndexOf(this.openMenu) === idx) {
                Text('✓')
                  .fontSize(13)
                  .fontColor(palette(this.isDark).primary)
              }
            }
            .width('100%')
            .height(36)
            .padding({ left: 12, right: 12 })
            .borderRadius(10)
            .backgroundColor(this.selIndexOf(this.openMenu) === idx ? palette(this.isDark).primarySoft : 'rgba(0, 0, 0, 0)')
            .onClick(() => {
              this.pickOption(idx);
            })
          }, (opt: string) => `${this.openMenu}_${opt}`)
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
    // 更透的毛玻璃：tint 压到 0.55，模糊半径加大，下层内容隐约可见
    .backgroundEffect({ radius: 36, color: palette(this.isDark).glassColor, saturation: 1.9 })
    .border({ width: 1, color: palette(this.isDark).glassColor })
    .shadow({ radius: 28, color: 'rgba(120, 80, 20, 0.20)', offsetX: 0, offsetY: 10 })
    .opacity(this.menuOpacity)
    .position({ x: this.popupX, y: this.popupY })
  }

  build() {
    Stack() {
      AppBackground()
      Column({ space: 10 }) {
        Text('探索文化遗产')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(palette(this.isDark).text)
          .margin({ top: 16 })

        // 关键词检索
        TextInput({ placeholder: '搜索遗址 / 文物 / 关键词…' })
          .height(42)
          .borderRadius(RADIUS_MD)
          .fontColor(palette(this.isDark).text)
          .placeholderColor(palette(this.isDark).text3)
          .backgroundColor(palette(this.isDark).inputBg)
          .backgroundEffect({
            radius: palette(this.isDark).blurRadius,
            color: palette(this.isDark).inputBg,
            saturation: palette(this.isDark).saturation
          })
          .border({ width: 1, color: palette(this.isDark).glassBorder })
          .onChange((v: string) => {
            this.keyword = v;
            this.doFilter();
          })

        // 三维度筛选：与笔记页 Select 同一系统弹出动画 + 玻璃样式
        Row({ space: 8 }) {
          Select(this.buildFilterOptions(ERAS, '年代'))
            .selected(this.selEra.length === 0 ? 0 : ERAS.indexOf(this.selEra) + 1)
            .value(this.selEra.length === 0 ? '年代' : this.selEra)
            .font({ size: 11 })
            .fontColor(palette(this.isDark).text)
            .backgroundColor(this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor)
            .backgroundEffect({
              radius: palette(this.isDark).blurRadius,
              color: palette(this.isDark).glassColor,
              saturation: palette(this.isDark).saturation
            })
            .border({ width: 1, color: palette(this.isDark).glassBorder })
            .borderRadius(RADIUS_MD)
            .height(34)
            .layoutWeight(1)
            .onSelect((index: number) => {
              this.selEra = index === 0 ? '' : ERAS[index - 1];
              this.doFilter();
            })
          Select(this.buildFilterOptions(TYPES, '类型'))
            .selected(this.selType.length === 0 ? 0 : TYPES.indexOf(this.selType) + 1)
            .value(this.selType.length === 0 ? '类型' : this.selType)
            .font({ size: 11 })
            .fontColor(palette(this.isDark).text)
            .backgroundColor(this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor)
            .backgroundEffect({
              radius: palette(this.isDark).blurRadius,
              color: palette(this.isDark).glassColor,
              saturation: palette(this.isDark).saturation
            })
            .border({ width: 1, color: palette(this.isDark).glassBorder })
            .borderRadius(RADIUS_MD)
            .height(34)
            .layoutWeight(1)
            .onSelect((index: number) => {
              this.selType = index === 0 ? '' : TYPES[index - 1];
              this.doFilter();
            })
          Select(this.buildFilterOptions(CITIES, '城市'))
            .selected(this.selCity.length === 0 ? 0 : CITIES.indexOf(this.selCity) + 1)
            .value(this.selCity.length === 0 ? '城市' : this.selCity)
            .font({ size: 11 })
            .fontColor(palette(this.isDark).text)
            .backgroundColor(this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor)
            .backgroundEffect({
              radius: palette(this.isDark).blurRadius,
              color: palette(this.isDark).glassColor,
              saturation: palette(this.isDark).saturation
            })
            .border({ width: 1, color: palette(this.isDark).glassBorder })
            .borderRadius(RADIUS_MD)
            .height(34)
            .layoutWeight(1)
            .onSelect((index: number) => {
              this.selCity = index === 0 ? '' : CITIES[index - 1];
              this.doFilter();
            })
        }
        .width('100%')

        Text(`共 ${this.results.length} 处`)
          .fontSize(11)
          .fontColor(palette(this.isDark).text2)

        // 结果列表
        Scroll() {
          Column({ space: 10 }) {
            if (this.results.length === 0) {
              Text('没有匹配的遗址，换个筛选条件试试')
                .fontSize(13)
                .fontColor(palette(this.isDark).text2)
                .margin({ top: 40 })
            }
            ForEach(this.results, (s: Site) => {
              Row({ space: 12 }) {
                // 专属图标：实心渐变填充（配色按遗址类型）+ Q 版标志物
                Stack({ alignContent: Alignment.Center }) {
                  // 顶部内高光，制造填充块的立体感
                  Column()
                    .width('70%')
                    .height(2)
                    .borderRadius(1)
                    .linearGradient({
                      angle: 90,
                      colors: [
                        ['rgba(255, 255, 255, 0)', 0.0],
                        [palette(this.isDark).inputBg, 0.5],
                        ['rgba(255, 255, 255, 0)', 1.0]
                      ]
                    })
                    .position({ x: '15%', y: 6 })
                  Text(siteIcon(s.id))
                    .fontSize(26)
                }
                .width(58)
                .height(58)
                .borderRadius(RADIUS_MD)
                .linearGradient({
                  angle: 135,
                  colors: [[typeFill(s.type).from, 0], [typeFill(s.type).to, 1]]
                })
                .shadow({ radius: 8, color: 'rgba(120, 80, 20, 0.22)', offsetX: 0, offsetY: 3 })

                Column({ space: 4 }) {
                  Row({ space: 6 }) {
                    Text(s.name)
                      .fontSize(15)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(palette(this.isDark).text)
                      .layoutWeight(1)
                    Text(s.era)
                      .fontSize(10)
                      .fontColor(palette(this.isDark).primaryDeep)
                      .padding({ left: 7, right: 7, top: 2, bottom: 2 })
                      .backgroundColor(palette(this.isDark).primarySoft)
                      .borderRadius(8)
                  }
                  .width('100%')

                  Text(s.summary)
                    .fontSize(11)
                    .fontColor(palette(this.isDark).text2)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width('100%')
                  Text(`${s.type} · ${s.city}`)
                    .fontSize(10)
                    .fontColor(palette(this.isDark).primaryDeep)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
              }
              .width('100%')
              .padding(10)
              .borderRadius(RADIUS_LG)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
              .border({ width: 1, color: palette(this.isDark).glassHighlight })
              .shadow(glassShadow(this.isDark))
              .id(`explore_${s.id}`)
              .onClick(() => {
                this.openDetail(s.id);
              })
            }, (s: Site) => s.id)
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
    }
    .id('exploreRoot')
    .width('100%')
    .height('100%')
  }
}
