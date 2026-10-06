import { common } from '@kit.AbilityKit';
import { SiteRepository } from '../data/SiteRepository';
import { userStore } from '../data/UserStore';
import { HomeTab } from './HomeTab';
import { VecIcon } from '../components/VecIcons';
import { ExploreTab } from './ExploreTab';
import { NotesTab } from './NotesTab';
import { MineTab } from './MineTab';
import { SiteDetail } from './SiteDetail';
import { CityPage } from './CityPage';
import {
  Theme, initTheme, STATUS_BAR_PAD, palette, isDark, glassSheenColors, glassSweepColors} from '../theme/Theme';
import { Motion } from '../theme/Motion';

/**
 * 主容器：悬浮玻璃胶囊导航（首页 / 探索 / 笔记 / 我的）
 * 跳转：详情/城市为同页 Overlay（无 router scale 残留）。
 */
@Entry
@Component
struct Index {
  @State loaded: boolean = false;
  @StorageLink('mainTab') tab: number = 0;
  @State pressTab: number = -1;
  /** 液态流光条 x 位置（切 Tab 一次性扫过导航胶囊） */
  @State sweepX: number = -220;
  @StorageLink('navOverlaySite') overlaySite: string = '';
  @StorageLink('navOverlayCity') overlayCity: string = '';
  @StorageLink('isDark') @Watch('onThemeTick') isDark: boolean = false;
  /** 主题切换时 +1，强制整树重绘 */
  @StorageProp('themeTick') @Watch('onThemeTick') themeTick: number = 0;
  @State themeRev: number = 0;

  aboutToAppear(): void {
    initTheme();
    this.bootstrap();
  }

  onThemeTick(): void {
    this.themeRev += 1;
  }

  /**
   * 主题切换时用 .id 强制重建 Tab 树。
   * 只改 AppStorage 时，子组件未必立刻用新 Theme 重算 backgroundEffect。
   */
  @Builder
  themedTabContent() {
    this.tabContent()
  }

  /**
   * 系统返回键：先关 Overlay，再允许退出。
   * Overlay 不在 router 栈里，默认 Back 会直接退 App。
   */
  onBackPress(): boolean {
    if (this.overlaySite.length > 0) {
      AppStorage.setOrCreate('navOverlaySite', '');
      return true;
    }
    if (this.overlayCity.length > 0) {
      AppStorage.setOrCreate('navOverlayCity', '');
      return true;
    }
    return false;
  }

  async bootstrap(): Promise<void> {
    const ctx = getContext(this) as common.UIAbilityContext;
    try {
      await SiteRepository.load(ctx);
    } catch (e) {
      // 加载失败也结束引导，避免永久停在同色空壳
      this.loaded = true;
      return;
    }
    try {
      const msg = await userStore.init(ctx,
        () => {
          AppStorage.setOrCreate('remoteDataChanged', Date.now());
        },
        (result: Array<[string, number]>) => {
          AppStorage.setOrCreate('lastSyncResult', JSON.stringify(result));
          AppStorage.setOrCreate('lastSyncTs', Date.now());
        });
      console.info(msg);
    } catch (e) {
      console.error('UserStore init failed: ' + JSON.stringify(e));
    }
    this.loaded = true;
  }

  /** 一次性流光扫过：animateTo 平移出去，结束后 1ms 无声复位（裁切区内不可见） */
  fireSweep(): void {
    animateTo({ duration: Motion.SWEEP, curve: Motion.CURVE_SWEEP }, () => {
      this.sweepX = 560;
    });
    setTimeout(() => {
      animateTo({ duration: 1 }, () => {
        this.sweepX = -220;
      });
    }, Motion.SWEEP + 30);
  }

  @Builder
  navItem(icon: string, label: string, idx: number) {
    Column({ space: 1 }) {
      VecIcon({
        name: icon,
        iconSize: 24,
        color: this.tab === idx ? palette(this.isDark).primary : palette(this.isDark).text2
      })
      Text(label)
        .fontSize(10)
        .fontWeight(this.tab === idx ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.tab === idx ? palette(this.isDark).primary : palette(this.isDark).text2)
    }
    .justifyContent(FlexAlign.Center)
    .width('25%')
    .height('100%')
    .borderRadius(16)
    .backgroundColor(this.tab === idx ? palette(this.isDark).primarySoft : 'rgba(255, 255, 255, 0)')
    .scale({
      x: this.pressTab === idx ? Motion.PRESS_SCALE_NAV : 1,
      y: this.pressTab === idx ? Motion.PRESS_SCALE_NAV : 1
    })
    .animation({
      duration: this.pressTab === idx ? Motion.DUR_SMALL : Motion.TAP_OUT,
      curve: Motion.EASE_OUT
    })
    .onClick(() => {
      this.pressTab = idx;
      this.tab = idx;
      this.fireSweep();
      setTimeout(() => {
        this.pressTab = -1;
      }, Motion.PRESS);
    })
  }

  @Builder
  tabContent() {
    Column() {
      if (this.tab === 0) {
        HomeTab()
          .transition(TransitionEffect.asymmetric(
            TransitionEffect.opacity(0.9).combine(TransitionEffect.translate({ y: 16 }))
              .animation({ duration: Motion.PAGE, curve: Motion.CURVE_ENTER }),
            TransitionEffect.opacity(1)
              .animation({ duration: Motion.PAGE, curve: Motion.CURVE_EXIT })
          ))
      } else if (this.tab === 1) {
        ExploreTab()
          .transition(TransitionEffect.asymmetric(
            TransitionEffect.opacity(0.9).combine(TransitionEffect.translate({ y: 16 }))
              .animation({ duration: Motion.PAGE, curve: Motion.CURVE_ENTER }),
            TransitionEffect.opacity(1)
              .animation({ duration: Motion.PAGE, curve: Motion.CURVE_EXIT })
          ))
      } else if (this.tab === 2) {
        NotesTab()
          .transition(TransitionEffect.asymmetric(
            TransitionEffect.opacity(0.9).combine(TransitionEffect.translate({ y: 16 }))
              .animation({ duration: Motion.PAGE, curve: Motion.CURVE_ENTER }),
            TransitionEffect.opacity(1)
              .animation({ duration: Motion.PAGE, curve: Motion.CURVE_EXIT })
          ))
      } else {
        MineTab()
          .transition(TransitionEffect.asymmetric(
            TransitionEffect.opacity(0.9).combine(TransitionEffect.translate({ y: 16 }))
              .animation({ duration: Motion.PAGE, curve: Motion.CURVE_ENTER }),
            TransitionEffect.opacity(1)
              .animation({ duration: Motion.PAGE, curve: Motion.CURVE_EXIT })
          ))
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  floatingNav() {
    Stack() {
      Column()
        .width('62%')
        .height(1.5)
        .linearGradient({
          angle: 90,
          colors: [
            ['rgba(255, 255, 255, 0)', 0.0],
            [palette(this.isDark).navLine, 0.5],
            ['rgba(255, 255, 255, 0)', 1.0]
          ]
        })
        .position({ x: '19%', y: 1 })

      Row() {
        this.navItem('home', '首页', 0)
        this.navItem('compass', '探索', 1)
        this.navItem('book', '笔记', 2)
        this.navItem('person', '我的', 3)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.SpaceEvenly)

      // 液态流光：切 Tab 时高光扫过胶囊（translate 走 GPU 合成层，零重绘）
      Column()
        .width(90)
        .height('140%')
        .rotate({ angle: 18 })
        .linearGradient({ angle: 90, colors: glassSweepColors(this.isDark) })
        .translate({ x: this.sweepX })
        .position({ x: -40, y: '-20%' })
    }
    .width('62%')
    .height(44)
    .borderRadius(22)
    .clip(true)
    // 只用 backgroundEffect，不要再叠 backgroundColor——会把磨砂压成实色
    // 泛白修复：tint 更透，底下背景/字体透出=边缘折射感；
    // blur 不超过 28：过大在部分机型/模拟器会退化为纯色平涂（tint 色块）
    .backgroundEffect({
      radius: 28,
      color: this.isDark ? 'rgba(255, 248, 235, 0.14)' : 'rgba(255, 255, 255, 0.14)',
      saturation: 2.2
    })
    // 液态玻璃竖截面（上沿镜面 + 底缘折射亮线），44vp 小高度长渐变防 banding
    .linearGradient({ angle: 180, colors: glassSheenColors(this.isDark) })
    .border({ width: 1, color: palette(this.isDark).glassBorder })
    .shadow({
      radius: 16,
      color: this.isDark ? 'rgba(0, 0, 0, 0.5)' : 'rgba(217, 119, 6, 0.16)',
      offsetX: 0,
      offsetY: 5
    })
    .margin({ bottom: 14 })
  }

  build() {
    if (!this.loaded) {
      // 无应用内启动屏：与系统 startWindow 同色底，内容就绪后直接进主界面
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(palette(this.isDark).bg)
      .id(`app_loading_${this.themeRev}_${this.isDark ? 1 : 0}`)
    } else {
      Stack({ alignContent: Alignment.Bottom }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(palette(this.isDark).bg)

        Column() {
          this.themedTabContent()
        }
        .width('100%')
        .height('100%')
        .padding({ top: STATUS_BAR_PAD })
        .id(`tabroot_${this.themeRev}_${this.isDark ? 1 : 0}`)

        if (this.overlayCity.length === 0 && this.overlaySite.length === 0) {
          this.floatingNav()
        }

        // 进：只淡入（不上移，避免顶部「跳一下」）；退：立刻消失
        if (this.overlayCity.length > 0) {
          CityPage()
            .width('100%')
            .height('100%')
            .transition(TransitionEffect.asymmetric(
              TransitionEffect.opacity(1)
                .animation({ duration: 450, curve: Curve.FastOutSlowIn }),
              TransitionEffect.opacity(1)
                .animation({ duration: 0, curve: Curve.Linear })
            ))
        }
        if (this.overlaySite.length > 0) {
          SiteDetail()
            .width('100%')
            .height('100%')
            .transition(TransitionEffect.asymmetric(
              TransitionEffect.opacity(1)
                .animation({ duration: 450, curve: Curve.FastOutSlowIn }),
              TransitionEffect.opacity(1)
                .animation({ duration: 0, curve: Curve.Linear })
            ))
        }
      }
      .width('100%')
      .height('100%')
      .id(`app_theme_${this.themeRev}_${this.isDark ? 1 : 0}`)
    }
  }
}
