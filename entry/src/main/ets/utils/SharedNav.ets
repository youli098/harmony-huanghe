/**
 * 详情/城市导航：写 AppStorage，由 Index 同页 Overlay 展示。
 * 不走 router.pushUrl —— 页栈转场会残留 scale（返回首页被放大）。
 */
export class SharedNav {
  static openSite(_ui: UIContext, _sourceViewId: string, siteId: string, _name: string, _icon: string): void {
    AppStorage.setOrCreate('navOverlaySite', siteId);
  }

  static openCity(_ui: UIContext, _sourceViewId: string, cityName: string, _icon: string): void {
    AppStorage.setOrCreate('navOverlayCity', cityName);
  }
}
