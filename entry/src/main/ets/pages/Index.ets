import { common } from '@kit.AbilityKit';
import { SiteRepository } from '../data/SiteRepository';
import { userStore } from '../data/UserStore';
import { HomeTab } from './HomeTab';
import { ExploreTab } from './ExploreTab';
import { NotesTab } from './NotesTab';
import { MineTab } from './MineTab';
import { SiteDetail } from './SiteDetail';
import { CityPage } from './CityPage';
import {
  Theme, initTheme, STATUS_BAR_PAD
} from '../theme/Theme';
import { Motion } from '../theme/Motion';

/**
 * 主容器：悬浮玻璃胶囊导航（首页 / 探索 / 笔记 / 我的）
 * 跳转：详情/城市为同页 Overlay（无 router scale 残留）。
 */
@Entry
@Component
struct Index {
  @State loadMsg: string = '加载中...';
  @State loaded: boolean = false;
  /** 启动幕布透明度：1=全显；加载完成后淡出，避免「白屏→字→首页」硬切 */
  @State splashOpacity: number = 1;
  @State splashDone: boolean = false;
  @StorageLink('mainTab') tab: number = 0;
  @State pressTab: number = -1;
  @StorageLink('navOverlaySite') overlaySite: string = '';
  @StorageLink('navOverlayCity') overlayCity: string = '';
  @StorageLink('isDark') isDark: boolean = false;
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
   * 主题切换时强制销毁/重建 Tab 树。
   * 只改 AppStorage 时，子组件未必立刻用新 Theme 重算 backgroundEffect。
   */
  @Builder
  themedTabContent() {
    if (this.isDark) {
      this.tabContent()
    } else {
      this.tabContent()
    }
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
      this.loadMsg = '内容就绪';
    } catch (e) {
      this.loadMsg = '内容加载失败';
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
    // 与系统 start window 同底同图，这里只做幕布交叉淡出，避免中段跳变
    this.getUIContext().animateTo({
      duration: Motion.DUR_MEDIUM,
      curve: Motion.CURVE_ENTER
    }, () => {
      this.splashOpacity = 0;
    });
    setTimeout(() => {
      this.splashDone = true;
    }, Motion.DUR_MEDIUM + 30);
  }

  @Builder
  navItem(icon: string, label: string, idx: number) {
    Column({ space: 1 }) {
      Text(icon)
        .fontSize(13)
      Text(label)
        .fontSize(10)
        .fontWeight(this.tab === idx ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.tab === idx ? Theme.primary : Theme.text2)
    }
    .justifyContent(FlexAlign.Center)
    .width('25%')
    .height('100%')
    .borderRadius(16)
    .backgroundColor(this.tab === idx ? Theme.primarySoft : 'rgba(255, 255, 255, 0)')
    .scale({
      x: this.pressTab === idx ? 0.90 : 1,
      y: this.pressTab === idx ? 0.90 : 1
    })
    .animation({
      duration: this.pressTab === idx ? Motion.PRESS : Motion.POP_ENTER,
      curve: Motion.EASE_OUT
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
      Column()
        .width('62%')
        .height(1.5)
        .linearGradient({
          angle: 90,
          colors: [
            ['rgba(255, 255, 255, 0)', 0.0],
            [Theme.navLine, 0.5],
            ['rgba(255, 255, 255, 0)', 1.0]
          ]
        })
        .position({ x: '19%', y: 1 })

      Row() {
        this.navItem('🏠', '首页', 0)
        this.navItem('🧭', '探索', 1)
        this.navItem('📖', '笔记', 2)
        this.navItem('👤', '我的', 3)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.SpaceEvenly)
    }
    .width('62%')
    .height(44)
    .borderRadius(22)
    // 只用 backgroundEffect，不要再叠 backgroundColor——会把磨砂压成实色
    // 浅色参考原版：rgba(255,253,248,0.34) + blur 26 + sat 2.2
    .backgroundEffect({
      radius: 26,
      color: this.isDark ? 'rgba(52, 42, 34, 0.40)' : 'rgba(255, 253, 248, 0.34)',
      saturation: 2.2
    })
    .border({ width: 1, color: Theme.glassBorder })
    .shadow({
      radius: 16,
      color: this.isDark ? 'rgba(0, 0, 0, 0.5)' : 'rgba(217, 119, 6, 0.16)',
      offsetX: 0,
      offsetY: 5
    })
    .margin({ bottom: 14 })
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      if (this.loaded) {
        // 主界面整体一个透明度，与启动幕布交叉过渡，避免局部提前露出
        Stack({ alignContent: Alignment.Bottom }) {
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor(Theme.bg)

          Column() {
            this.themedTabContent()
          }
          .width('100%')
          .height('100%')
          .padding({ top: STATUS_BAR_PAD })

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
        .opacity(this.splashOpacity > 0 ? 1 - this.splashOpacity : 1)
      }

      // 启动幕布：与系统 startWindow 同底色 + 同图标，加载完交叉淡出
      if (!this.splashDone) {
        Column({ space: 14 }) {
          Image($r('app.media.startIcon'))
            .width(120)
            .height(120)
            .borderRadius(28)
            .objectFit(ImageFit.Cover)
          Text('黄河记忆')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.primary)
          if (!this.loaded) {
            Text(this.loadMsg)
              .fontSize(12)
              .fontColor(Theme.text2)
          }
        }
        .justifyContent(FlexAlign.Center)
        .width('100%')
        .height('100%')
        .backgroundColor(Theme.bg)
        .opacity(this.splashOpacity)
        .zIndex(99)
      }
    }
    .width('100%')
    .height('100%')
  }
}
