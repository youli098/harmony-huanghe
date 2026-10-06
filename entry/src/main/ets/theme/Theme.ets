/**
 * 黄河记忆 · 全局设计规范
 * 浅色 / 深夜，色板与 campus-assistant-kali 对齐。
 *
 * 毛玻璃配方（关键）：
 *   1) 背景必须「有东西可糊」——渐变 + 光斑，不能纯色
 *   2) 卡片底色半透明 + backgroundEffect（= CSS backdrop-filter）
 *   3) 深夜玻璃更透（0.42~0.5），配琥珀 inset 高光描边
 */

interface Palette {
  bg: string;
  bg2: string;
  bg3: string;
  text: string;
  text2: string;
  text3: string;
  primary: string;
  primaryDeep: string;
  primarySoft: string;
  divider: string;
  muted: string;
  iconPlate: string;
  iconInk: string;
  /** 卡片玻璃底（半透明，必须透） */
  glassColor: string;
  /** 导航胶囊玻璃底（比卡片更透） */
  navGlass: string;
  glassBorder: string;
  /** 玻璃上沿高光（浅色白 / 夜间琥珀） */
  glassHighlight: string;
  /** 卡片偏实底（暖棕，不是纯黑）——与 backgroundEffect 叠用 */
  cardFill: string;
  /** 底部弹层面板底色 */
  sheetBg: string;
  shadow: string;
  inputBg: string;
  scrim: string;
  navLine: string;
  ring: string;
  blurRadius: number;
  saturation: number;
}

const LIGHT: Palette = {
  bg: '#FFFBF5',
  bg2: '#FFF6E9',
  bg3: '#FFEFDB',
  text: '#3E3832',
  text2: '#7C7367',
  text3: '#B8AC9A',
  primary: '#D97706',
  primaryDeep: '#B45309',
  primarySoft: 'rgba(217, 119, 6, 0.12)',
  divider: '#EDE4D5',
  muted: '#F5EFE6',
  iconPlate: '#FFE3B3',
  iconInk: '#5B4222',
  // 参考 .glass --glass-bg
  glassColor: 'rgba(255, 255, 255, 0.60)',
  navGlass: 'rgba(255, 255, 255, 0.45)',
  glassBorder: 'rgba(178, 118, 56, 0.78)',
  glassHighlight: 'rgba(255, 255, 255, 0.85)',
  cardFill: 'rgba(255, 255, 255, 0.58)',
  sheetBg: 'rgba(255, 252, 246, 0.97)',
  shadow: 'rgba(217, 119, 6, 0.30)',
  inputBg: 'rgba(255, 255, 255, 0.55)',
  scrim: 'rgba(60, 40, 10, 0.35)',
  navLine: 'rgba(255, 255, 255, 0.45)',
  ring: 'rgba(255, 255, 255, 0.8)',
  blurRadius: 24,
  saturation: 2.2,
};

const DARK: Palette = {
  // 「墨金」深夜主题：深暖石色打底（低饱和，去泥棕），金色只做点睛
  bg: '#2B2420',
  bg2: '#352D26',
  bg3: '#3E352B',
  text: '#F4EEE3',
  text2: '#C2B6A4',
  text3: '#8E8272',
  primary: '#F5B942',
  primaryDeep: '#FFD97A',
  primarySoft: 'rgba(245, 185, 66, 0.16)',
  divider: '#3C342B',
  muted: '#2B251F',
  iconPlate: '#3A3128',
  iconInk: '#FFE7B3',
  // 液态烟熏玻璃：中性霜白 tint（脏棕玻璃的根源就是棕 tint）
  glassColor: 'rgba(255, 248, 235, 0.10)',
  navGlass: 'rgba(255, 248, 235, 0.08)',
  glassBorder: 'rgba(255, 235, 200, 0.20)',
  glassHighlight: 'rgba(255, 222, 155, 0.34)',
  cardFill: 'rgba(255, 248, 235, 0.07)',
  sheetBg: 'rgba(40, 34, 28, 0.82)',
  shadow: 'rgba(0, 0, 0, 0.5)',
  // 搜索框/输入框：霜白玻璃（旧版深棕实底=「太黑」的根源）
  inputBg: 'rgba(255, 248, 235, 0.12)',
  scrim: 'rgba(12, 9, 7, 0.5)',
  navLine: 'rgba(255, 214, 140, 0.6)',
  ring: 'rgba(255, 235, 200, 0.2)',
  blurRadius: 28,
  saturation: 2.2,
};

/** 组件内请用 palette(this.isDark)，保证 ArkUI 追踪 isDark 依赖并在切换时重算颜色 */
export function palette(dark: boolean): Palette {
  return dark ? DARK : LIGHT;
}

export function glassShadow(dark: boolean): ShadowOptions {
  // 紧实接触影（SDK shadow 不支持数组）：小半径 + 高浓度 = 浅底上也能读出「浮起」
  return dark
    ? { radius: 16, color: 'rgba(0, 0, 0, 0.46)', offsetX: 0, offsetY: 7 }
    : { radius: 16, color: 'rgba(140, 88, 30, 0.32)', offsetX: 0, offsetY: 7 };
}

/**
 * 液态玻璃竖截面（iOS 26 Liquid Glass 仿形）：一条 180° 渐变同时表达
 *   上沿镜面高光 → 柔和衰减 → 中段纯净 → 下沿内辉光 → 底缘折射亮线
 * 底缘亮线是「透镜感」的关键（光在玻璃下沿弯折），全站玻璃面统一走这里。
 * ⚠️ banding 约束：相邻停点落差≤0.25，小高度面（44vp 导航）禁陡过渡。
 */
export function glassSheenColors(dark: boolean): Array<[ResourceColor, number]> {
  return dark
    ? [['rgba(255, 222, 155, 0.30)', 0.0],
       ['rgba(255, 222, 155, 0.09)', 0.20],
       ['rgba(0, 0, 0, 0)', 0.50],
       ['rgba(0, 0, 0, 0)', 0.66],
       ['rgba(255, 214, 140, 0.13)', 0.87],
       ['rgba(255, 230, 175, 0.32)', 1.0]]
    : [['rgba(255, 255, 255, 0.62)', 0.0],
       ['rgba(255, 255, 255, 0.18)', 0.20],
       ['rgba(255, 255, 255, 0)', 0.50],
       ['rgba(255, 255, 255, 0)', 0.66],
       ['rgba(222, 158, 82, 0.26)', 0.87],
       ['rgba(255, 255, 255, 0.55)', 1.0]];
}

/** 无 sheen 的玻璃面（输入框/下拉面板）补液态截面时用同一配方 */
export function glassLiquidColors(dark: boolean): Array<[ResourceColor, number]> {
  return glassSheenColors(dark);
}

/** 高光扫过条（液态流光）：窄白渐变条，translate 平移即「光在玻璃上流过」 */
export function glassSweepColors(dark: boolean): Array<[ResourceColor, number]> {
  return dark
    ? [['rgba(253, 230, 138, 0)', 0.0], ['rgba(253, 230, 138, 0.16)', 0.5], ['rgba(253, 230, 138, 0)', 1.0]]
    : [['rgba(255, 255, 255, 0)', 0.0], ['rgba(255, 255, 255, 0.30)', 0.5], ['rgba(255, 255, 255, 0)', 1.0]];
}

export function isDark(): boolean {
  return AppStorage.get<boolean>('isDark') === true;
}

function P(): Palette {
  return isDark() ? DARK : LIGHT;
}

export class Theme {
  static get bg(): string { return P().bg; }
  static get bg2(): string { return P().bg2; }
  static get bg3(): string { return P().bg3; }
  static get text(): string { return P().text; }
  static get text2(): string { return P().text2; }
  static get text3(): string { return P().text3; }
  static get primary(): string { return P().primary; }
  static get primaryDeep(): string { return P().primaryDeep; }
  static get primarySoft(): string { return P().primarySoft; }
  static get divider(): string { return P().divider; }
  static get muted(): string { return P().muted; }
  static get iconPlate(): string { return P().iconPlate; }
  static get iconInk(): string { return P().iconInk; }
  static get glassColor(): string { return P().glassColor; }
  static get navGlass(): string { return P().navGlass; }
  static get glassBorder(): string { return P().glassBorder; }
  static get glassHighlight(): string { return P().glassHighlight; }
  static get cardFill(): string { return P().cardFill; }
  static get sheetBg(): string { return P().sheetBg; }
  static get shadowColor(): string { return P().shadow; }
  static get inputBg(): string { return P().inputBg; }
  static get scrim(): string { return P().scrim; }
  static get navLine(): string { return P().navLine; }
  static get ring(): string { return P().ring; }

  /** backdrop-filter blur：液态玻璃 24px / 暗色 28（>28 部分机型退化平涂，勿超） */
  static get blurRadius(): number {
    return isDark() ? 28 : 24;
  }
  /** saturate：液态玻璃 220%（色彩鲜活度是 iOS 26 玻璃的识别点） */
  static get saturation(): number {
    return 2.2;
  }
  static get glassShadow(): ShadowOptions {
    return glassShadow(isDark());
  }
}

// ===== 兼容旧 import =====
export const COLOR_TEXT: string = LIGHT.text;
export const COLOR_TEXT_SECOND: string = LIGHT.text2;
export const COLOR_TEXT_THIRD: string = LIGHT.text3;
export const COLOR_PRIMARY: string = LIGHT.primary;
export const COLOR_PRIMARY_LIGHT: string = '#F59E0B';
export const COLOR_PRIMARY_DEEP: string = LIGHT.primaryDeep;
export const COLOR_PRIMARY_SOFT: string = LIGHT.primarySoft;
export const COLOR_SUCCESS: string = '#16A34A';
export const COLOR_WARNING: string = '#EAB308';
export const COLOR_ERROR: string = '#DC2626';
export const COLOR_INFO: string = '#0EA5E9';
export const COLOR_DIVIDER: string = LIGHT.divider;
export const COLOR_MUTED_BG: string = LIGHT.muted;
export const COLOR_BG: string = LIGHT.bg;
export const GLASS_BG: string = LIGHT.glassColor;
export const GLASS_BORDER_COLOR: string = LIGHT.glassBorder;
export const GLASS_BG_STRONG: string = 'rgba(255, 255, 255, 0.78)';
export const GLASS_BLUR_RADIUS: number = 20;
export const GLASS_SATURATION: number = 1.8;
export const GLASS_SHADOW: ShadowOptions = {
  radius: 32, color: LIGHT.shadow, offsetX: 0, offsetY: 8
};
export const RADIUS_SM: number = 8;
export const RADIUS_MD: number = 14;
export const RADIUS_LG: number = 20;
export const RADIUS_XL: number = 28;
export const STATUS_BAR_PAD: number = 36;
/** 悬浮导航占位：胶囊 44 + bottom margin 14 + 呼吸 0 ≈ 72，滚动区统一避让 */
export const NAV_SAFE_BOTTOM: number = 100;
/** 弹层相对底部的避让（与 floatingNav.marginBottom 78 对齐，勿手写魔数） */
export const NAV_SHEET_GAP: number = 78;
/** 平板/宽屏正文最大宽度，居中阅读 */
export const CONTENT_MAX_WIDTH: number = 680;
export const BLOB_BLUR: number = 60;

/**
 * 页面背景：必须「有内容可糊」。
 * 用 @StorageLink('isDark') 做成组件，主题切换时立刻重绘，
 * 不再依赖页面切换才刷新（旧 @Builder 拿不到 isDark 依赖）。
 */
@Component
export struct AppBackground {
  @StorageLink('isDark') dark: boolean = false;

  build() {
    Stack() {
      // 基底：夕照渐变（上浅下暖，155° 斜向流动，告别三段式平板）
      Column()
        .width('100%').height('100%')
        .linearGradient({
          angle: 155,
          colors: this.dark
            ? [['#2B2420', 0], ['#352D26', 0.45], ['#3E352B', 0.8], ['#463A2E', 1]]
            : [['#FFFCF7', 0], ['#FFF6EA', 0.45], ['#FDEBD3', 0.8], ['#F7DFBE', 1]]
        })
      // 极光暖斑：radialGradient 渐隐（零模糊开销；旧版三颗 blur(70) 大圆有 banding 风险）
      Column()
        .width(560).height(560)
        .radialGradient({
          center: ['50%', '50%'],
          radius: '50%',
          colors: this.dark
            ? [['rgba(245, 185, 66, 0.18)', 0], ['rgba(245, 185, 66, 0)', 1]]
            : [['rgba(245, 165, 74, 0.20)', 0], ['rgba(245, 165, 74, 0)', 1]]
        })
        .position({ x: 150, y: -230 })
      Column()
        .width(480).height(480)
        .radialGradient({
          center: ['50%', '50%'],
          radius: '50%',
          colors: this.dark
            ? [['rgba(212, 120, 40, 0.20)', 0], ['rgba(212, 120, 40, 0)', 1]]
            : [['rgba(248, 200, 154, 0.22)', 0], ['rgba(248, 200, 154, 0)', 1]]
        })
        .position({ x: -170, y: 60 })
      Column()
        .width(540).height(540)
        .radialGradient({
          center: ['50%', '50%'],
          radius: '50%',
          colors: this.dark
            ? [['rgba(255, 217, 122, 0.14)', 0], ['rgba(255, 217, 122, 0)', 1]]
            : [['rgba(251, 217, 138, 0.20)', 0], ['rgba(251, 217, 138, 0)', 1]]
        })
        .position({ x: 70, y: 430 })
    }
    .width('100%').height('100%')
    .clip(true)
    .position({ x: 0, y: 0 })
  }
}

export function initTheme(): void {
  if (AppStorage.get<boolean>('isDark') === undefined) {
    AppStorage.setOrCreate('isDark', false);
  }
  if (AppStorage.get<number>('themeTick') === undefined) {
    AppStorage.setOrCreate('themeTick', 0);
  }
}

export function setDarkMode(on: boolean): void {
  AppStorage.setOrCreate('isDark', on);
  const t = AppStorage.get<number>('themeTick');
  AppStorage.setOrCreate('themeTick', (t === undefined ? 0 : t) + 1);
}
