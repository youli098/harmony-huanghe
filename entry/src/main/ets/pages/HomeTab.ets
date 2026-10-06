import { Site, eraOrder } from '../model/Site';
import { SiteRepository } from '../data/SiteRepository';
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

  onThemeTick(): void {
    this.themeRev += 1;
  }

  aboutToAppear(): void {
    this.sites = SiteRepository.getAll().slice().sort((a: Site, b: Site) => eraOrder(a.era) - eraOrder(b.era));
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
      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 6 }) {
            Text('申忆')
              .fontSize(32)
              .fontWeight(FontWeight.Bold)
              .fontColor(palette(this.isDark).text)
              .margin({ top: 16 })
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

          ForEach(this.sites, (s: Site) => {
            Stack() {
              Column({ space: 8 }) {
                Row({ space: 12 }) {
                  Stack({ alignContent: Alignment.Center }) {
                    Text(siteIcon(s.id))
                      .fontSize(24)
                      .fontColor(palette(this.isDark).iconInk)
                  }
                  .width(50)
                  .height(50)
                  .borderRadius(RADIUS_MD)
                  .backgroundColor(palette(this.isDark).iconPlate)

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

              // 上沿反光线（玻璃受光面）
              Column()
                .width('70%')
                .height(1.2)
                .linearGradient({
                  angle: 90,
                  colors: [
                    ['rgba(255,255,255,0)', 0],
                    [palette(this.isDark).glassHighlight, 0.5],
                    ['rgba(255,255,255,0)', 1]
                  ]
                })
                .position({ x: '15%', y: 0.5 })
            }
            .width('100%')
            .borderRadius(RADIUS_LG)
            .backgroundEffect({
              radius: palette(this.isDark).blurRadius,
              color: this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor,
              saturation: palette(this.isDark).saturation
            })
            .border({ width: 1, color: palette(this.isDark).glassHighlight })
            .shadow(glassShadow(this.isDark))
            .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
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
          }, (s: Site) => s.id)
        }
        .padding({ left: 16, right: 16, bottom: NAV_SAFE_BOTTOM })
        .constraintSize({ maxWidth: CONTENT_MAX_WIDTH })
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
  }
}
