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
import { curves } from '@kit.ArkUI';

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

  @Builder
  navItem(icon: string, label: string, idx: number) {
    Column({ space: 1 }) {
      VecIcon({
        name: icon,
        iconSize: 24,
        color: this.isDark ? '#E89A4E' : palette(this.isDark).primary
      })
      Text(label)
        .fontSize(10)
        .fontWeight(this.tab === idx ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.tab === idx ? (this.isDark ? '#E89A4E' : palette(this.isDark).primary) : (this.isDark ? palette(this.isDark).text2 : palette(this.isDark).primary))
    }
    .justifyContent(FlexAlign.Center)
    .width('25%')
    .height('100%')
    .borderRadius(16)
    .backgroundColor(this.tab === idx ? (this.isDark ? 'rgba(240,215,175,0.14)' : palette(this.isDark).primarySoft) : 'rgba(255, 255, 255, 0)')
    .scale({
      x: this.pressTab === idx ? 0.86 : 1,
      y: this.pressTab === idx ? 0.86 : 1
    })
    .animation({
      duration: this.pressTab === idx ? 90 : 320,
      curve: this.pressTab === idx ? Curve.EaseIn : curves.cubicBezierCurve(0.34, 1.56, 0.64, 1)
    })
    .onClick(() => {
      this.pressTab = idx;
      this.tab = idx;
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

      Row() {
        this.navItem('home', '首页', 0)
        this.navItem('compass', '探索', 1)
        this.navItem('book', '笔记', 2)
        this.navItem('person', '我的', 3)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.SpaceEvenly)

    }
    .width('62%')
    .height(44)
    .borderRadius(22)
    .clip(true)
    // 只用 backgroundEffect，不要再叠 backgroundColor——会把磨砂压成实色
    // 泛白修复：tint 更透，底下背景/字体透出=边缘折射感；
    // blur 不超过 28：过大在部分机型/模拟器会退化为纯色平涂（tint 色块）
    .backgroundEffect({
      radius: 10,
      color: this.isDark ? 'rgba(230, 178, 116, 0.16)' : 'rgba(255, 255, 255, 0.24)',
      saturation: 1.6
    })
    .linearGradient({
      angle: 180,
      colors: this.isDark
        ? [['rgba(255,218,172,0.38)', 0], ['rgba(255,218,172,0)', 0.035],
           ['rgba(255,218,172,0)', 0.92], ['rgba(0,0,0,0.18)', 1]]
        : [['rgba(255,255,255,0.72)', 0], ['rgba(255,255,255,0)', 0.035],
           ['rgba(255,255,255,0)', 0.92], ['rgba(120,90,50,0.20)', 1]]
    })

    // 液态玻璃竖截面（上沿镜面 + 底缘折射亮线），44vp 小高度长渐变防 banding
        .border({ width: 1, color: palette(this.isDark).glassBorder })
    .shadow({
      radius: 16,
      color: this.isDark ? 'rgba(0, 0, 0, 0.5)' : 'rgba(90, 70, 45, 0.16)',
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



        // 闹钟式渐变雾（常驻 100px，内容滚入渐隐；标题 zIndex 压其上）
        Column()
          .width('100%')
          .height(31)
          .linearGradient({
            angle: 180,
            colors: this.isDark
              ? [['rgba(42,34,27,1)', 0], ['rgba(42,34,27,0.9)', 0.4], ['rgba(42,34,27,0.62)', 0.68], ['rgba(42,34,27,0.28)', 0.87], ['rgba(42,34,27,0)', 1]]
              : [['rgba(248,242,231,1)', 0], ['rgba(248,242,231,0.9)', 0.4], ['rgba(248,242,231,0.62)', 0.68], ['rgba(248,242,231,0.28)', 0.87], ['rgba(248,242,231,0)', 1]]
          })
          .position({ x: 0, y: 0 })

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
