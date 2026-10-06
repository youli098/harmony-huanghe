import { Site } from '../model/Site';
import { SiteRepository } from '../data/SiteRepository';
import { siteIcon, typeFill } from '../data/SiteIcon';
import { Motion } from '../theme/Motion';
import {
  Theme, RADIUS_MD, RADIUS_LG, AppBackground, STATUS_BAR_PAD, NAV_SAFE_BOTTOM, CONTENT_MAX_WIDTH, palette, glassShadow, glassSheenColors, isDark} from '../theme/Theme';

/**
 * 城市遗产页（Index 内 Overlay，不走 router，避免页转场 scale 残留）。
 */
@Component
export struct CityPage {
  @StorageLink('isDark') isDark: boolean = false;
  @StorageLink('navOverlayCity') @Watch('onCityChange') city: string = '';
  @State sites: Site[] = [];

  onCityChange(): void {
    this.reload();
  }

  aboutToAppear(): void {
    this.reload();
  }

  private reload(): void {
    this.sites = this.city.length > 0 ? SiteRepository.filter('', '', this.city, '') : [];
  }

  private closeOverlay(): void {
    AppStorage.setOrCreate('navOverlayCity', '');
  }

  openDetail(id: string): void {
    AppStorage.setOrCreate('navOverlaySite', id);
  }

  build() {
    Stack() {
      AppBackground()
      Column({ space: 10 }) {
        Row({ space: 10 }) {
          Text('←')
            .fontSize(20)
            .fontColor(palette(this.isDark).text)
            .onClick(() => {
              this.closeOverlay();
            })
          Column({ space: 1 }) {
            Text(`${this.city}`)
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(palette(this.isDark).text)
            Text(`沿黄文化遗产 · ${this.sites.length} 处`)
              .fontSize(11)
              .fontColor(palette(this.isDark).text2)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: STATUS_BAR_PAD + 10, bottom: 4 })

        Scroll() {
          Column({ space: 10 }) {
            ForEach(this.sites, (s: Site) => {
              Row({ space: 10 }) {
                Stack({ alignContent: Alignment.Center }) {
                  Text(siteIcon(s.id))
                    .fontSize(24)
                    .fontColor('#5B4222')
                }
                .width(52)
                .height(52)
                .borderRadius(RADIUS_MD)
                .backgroundColor(palette(this.isDark).iconPlate)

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
                  Text(s.type)
                    .fontSize(10)
                    .fontColor(palette(this.isDark).primaryDeep)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
              }
              .width('100%')
              .padding(10)
              .borderRadius(RADIUS_LG)
              .backgroundColor(palette(this.isDark).cardFill)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
              .border({ width: 1, color: palette(this.isDark).glassBorder })
              .shadow(glassShadow(this.isDark))
              .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
              // 液态触感：按压回缩（只动 scale，GPU 合成层零重绘）
            .stateStyles({
              normal: {
                .scale({ x: 1, y: 1 })
              },
              pressed: {
                .scale({ x: Motion.PRESS_SCALE, y: Motion.PRESS_SCALE })
              }
            })
            // 入场：淡入 + 上浮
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
