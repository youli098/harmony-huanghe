import { Site, eraOrder } from '../model/Site';
import { SiteRepository } from '../data/SiteRepository';
import { SiteDataSource } from '../data/SiteDataSource';
import { siteIcon } from '../data/SiteIcon';
import { MapWidget } from './MapWidget';
import { Theme, AppBackground, RADIUS_MD, RADIUS_LG, NAV_SAFE_BOTTOM, CONTENT_MAX_WIDTH, palette, glassShadow, glassSheenColors, isDark} from '../theme/Theme';
import { Motion } from '../theme/Motion';
import { SharedNav } from '../utils/SharedNav';

/** 首页：hero + 黄河文化地图 + 全部遗址卡片流（毛玻璃） */
@Component
export struct HomeTab {
  @StorageLink('isDark') isDark: boolean = false;
  @StorageProp('themeTick') @Watch('onThemeTick') themeTick: number = 0;
  @State themeRev: number = 0;
  @State sites: Site[] = [];
  /** 卡片懒加载数据源（List 虚拟化，见 SiteDataSource 注释） */
  private cardDs: SiteDataSource = new SiteDataSource([]);

  onThemeTick(): void {
    this.themeRev += 1;
  }

  aboutToAppear(): void {
    this.sites = SiteRepository.getAll().slice().sort((a: Site, b: Site) => eraOrder(a.era) - eraOrder(b.era));
    this.cardDs.update(this.sites);
  }

  openDetail(id: string): void {
    const s = SiteRepository.getById(id);
    SharedNav.openSite(
      this.getUIContext(),
      `home_${id}`,
      id,
      s ? s.name : id,
      siteIcon(id)
    );
  }

  build() {
    Stack() {
      AppBackground()
      // List+LazyForEach 虚拟化：57 张毛玻璃卡片只构建可视区±缓存，滚动不再掉帧
      List({ space: 3 }) {
        ListItem() {
        Column({ space: 3 }) {
          Column().width('100%').height(20)
          Column({ space: 6 }) {
            Text('申忆')
              .fontSize(32)
              .fontWeight(FontWeight.Bold)
              .fontColor(palette(this.isDark).text)
              .margin({ top: 16 })
          .zIndex(10)
            Text(`沿黄河河南段 · ${this.sites.length} 处文化遗产 · 你的专属文化记忆库`)
              .fontSize(12)
              .fontColor(palette(this.isDark).text2)
          }
          .width('100%')

          MapWidget()

          Text('沿黄遗产 · 按年代脉络')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(palette(this.isDark).text)
            .margin({ top: 2 })

          }
          .width('100%')
          .padding({ left: 16, right: 16 })
          .constraintSize({ maxWidth: CONTENT_MAX_WIDTH })
        }
        .width('100%')

        LazyForEach(this.cardDs, (s: Site) => {
          ListItem() {
          Column() {
            Stack() {
              Column({ space: 8 }) {
                Row({ space: 12 }) {
                  Stack({ alignContent: Alignment.Center }) {
                    Text(siteIcon(s.id))
                      .fontSize(26)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(this.isDark ? '#FFE7B3' : '#8A5A1D')
                  }
                  .width(50)
                  .height(50)
                  .borderRadius(RADIUS_MD)
                  .linearGradient({
                    angle: 135,
                    colors: this.isDark
                      ? [['#5A462E', 0], ['#3E3022', 1]]
                      : [['#FFE8BE', 0], ['#F0BC72', 1]]
                  })
                  .border({ width: 1.5, color: this.isDark ? 'rgba(255, 231, 179, 0.45)' : 'rgba(255, 255, 255, 0.85)' })
                  .shadow({ radius: 6, color: this.isDark ? 'rgba(0, 0, 0, 0.35)' : 'rgba(150, 95, 30, 0.25)', offsetX: 0, offsetY: 2 })

                  Column({ space: 4 }) {
                    Row({ space: 6 }) {
                      Text(s.name)
                        .fontSize(16)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(palette(this.isDark).text)
                        .layoutWeight(1)
                      Text(`${s.era} · ${s.city}`)
                        .fontSize(11)
                        .fontColor(palette(this.isDark).primaryDeep)
                        .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                        .backgroundColor(palette(this.isDark).primarySoft)
                        .borderRadius(10)
                    }
                    .width('100%')

                    Text(s.type)
                      .fontSize(10)
                      .fontColor(palette(this.isDark).text2)
                      .width('100%')
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                }
                .width('100%')

                Text(s.summary)
                  .fontSize(12)
                  .fontColor(palette(this.isDark).text2)
                  .lineHeight(18)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
              .padding(14)
            }
            .width('100%')
            .borderRadius(RADIUS_LG)
            .backgroundEffect({
              radius: palette(this.isDark).blurRadius,
              color: this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor,
              saturation: palette(this.isDark).saturation
            })
            .border({ width: 1, color: 'rgba(255,255,255,0)' })
            .shadow(glassShadow(this.isDark))
                        .id(`home_${s.id}`)
            // 液态触感：按压回缩（只动 scale，GPU 合成层零重绘）
            .stateStyles({
              normal: {
                .scale({ x: 1, y: 1 })
              },
              pressed: {
                .scale({ x: Motion.PRESS_SCALE, y: Motion.PRESS_SCALE })
              }
            })
            // 入场：淡入 + 上浮（iOS 式内容显影）
            .transition(TransitionEffect.opacity(0.01).combine(TransitionEffect.translate({ y: 14 }))
              .animation({ duration: Motion.DUR_SMALL, curve: Motion.CURVE_ENTER }))
            .onClick(() => {
              this.openDetail(s.id);
            })
          }
          .width('100%')
          .padding({ left: 16, right: 16 })
          .constraintSize({ maxWidth: CONTENT_MAX_WIDTH })
          }
          .width('100%')
          }, (s: Site) => s.id)

        // 底部安全区（List 无 padding 属性，用占位项收尾）
        ListItem() {
          Column().width('100%').height(NAV_SAFE_BOTTOM)
        }
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .fadingEdge(true)
    }
    .width('100%')
    .height('100%')
  }
}
