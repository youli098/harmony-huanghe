import { Theme, RADIUS_LG, palette, isDark} from '../theme/Theme';
import { SharedNav } from '../utils/SharedNav';

/** 地图容器圆角：更大半径 + 容器 clip，保证四角连续圆滑 */
const MAP_RADIUS: number = 28;

/**
 * 城市节点（百分比坐标，随地图自适应缩放）
 * 底图为 AI 手绘插画 1:1，徽章叠在图上。
 */
interface CityPoint {
  name: string;
  /** 0~100，相对地图左上角 */
  x: number;
  y: number;
  labelX: number;
  labelY: number;
  icon: string;
}

// 真实西→东：三门峡 → 洛阳 → 郑州 → 开封 → 濮阳（濮阳偏东北）
// 百分比坐标贴合当前 map_bg 的 S 形河道（左下入图 → 右上出图）
// 图标用单字，避免 emoji 在部分机型上发糊/缺字
const CITY_POINTS: CityPoint[] = [
  // 标签统一贴节点右侧垂直居中（濮阳靠右缘改左贴）；简称统一取首字
  { name: '三门峡', x: 16, y: 77.1, labelX: 21.5, labelY: 74.5, icon: '三' },
  { name: '洛阳', x: 36, y: 74.3, labelX: 41.5, labelY: 71.7, icon: '洛' },
  { name: '郑州', x: 56, y: 54.7, labelX: 61.5, labelY: 52.1, icon: '郑' },
  { name: '开封', x: 72, y: 35.2, labelX: 77.5, labelY: 32.6, icon: '开' },
  { name: '濮阳', x: 88, y: 12.8, labelX: 76.5, labelY: 10.2, icon: '濮' }
];

@Component
export struct MapWidget {
  @StorageLink('isDark') isDark: boolean = false;
  @State pulse: number = 1.0;

  aboutToAppear(): void {
    this.getUIContext().animateTo({
      duration: 1400,
      iterations: -1,
      playMode: PlayMode.Alternate,
      curve: Curve.EaseInOut
    }, () => {
      this.pulse = 1.55;
    });
  }

  aboutToDisappear(): void {
    this.pulse = 1.0;
  }

  private openCity(c: CityPoint): void {
    SharedNav.openCity(
      this.getUIContext(),
      `map_city_${c.name}`,
      c.name,
      c.icon
    );
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 底图：png 自带上下缘 alpha 渐隐（闹钟式模糊渐变，硬切线零容忍）
      Image(this.isDark ? $r('app.media.map_bg_dark_v11') : $r('app.media.map_bg_v14'))
        .width('100%')
        .aspectRatio(1.34)
        .borderRadius(MAP_RADIUS)
        .objectFit(ImageFit.Cover)
        .shadow({ radius: 14, color: 'rgba(140, 90, 20, 0.18)', offsetX: 0, offsetY: 4 })

      // 割裂线雾：外部渐变层（图内容完整，雾叠在图下缘之上）
      Column()
        .width('100%')
        .height(90)
        .linearGradient({
          angle: 180,
          colors: this.isDark
            ? [['rgba(43,36,32,0)', 0], ['rgba(43,36,32,0.75)', 0.6], ['rgba(43,36,32,1)', 1]]
            : [['rgba(252,243,227,0)', 0], ['rgba(252,243,227,0.75)', 0.6], ['rgba(252,243,227,1)', 1]]
        })
        .position({ x: 0, y: '92%' })
      // 深夜已用深金 duotone 专用图，压暗罩移除

      ForEach(CITY_POINTS, (c: CityPoint) => {
        Stack({ alignContent: Alignment.Center }) {
          Circle({ width: 24, height: 24 })
            .fill('rgba(217, 119, 6, 0.20)')
            .scale({ x: this.pulse, y: this.pulse })
          Circle({ width: 20, height: 20 })
            .fill(this.isDark ? 'rgba(52, 42, 34, 0.94)' : 'rgba(255, 255, 255, 0.94)')
            .stroke('rgba(185, 109, 12, 0.55)')
            .strokeWidth(1.5)
            .shadow({ radius: 5, color: this.isDark ? 'rgba(0, 0, 0, 0.45)' : 'rgba(90, 60, 10, 0.30)', offsetX: 0, offsetY: 2 })
          Text(c.icon)
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.isDark ? '#F0D9A8' : '#5B4222')
        }
        .width(44)
        .height(44)
        .position({
          x: `${c.x}%`,
          y: `${c.y}%`
        })
        .translate({ x: -22, y: -22 })
        .id(`map_city_${c.name}`)
        .onClick(() => {
          this.openCity(c);
        })

        Text(c.name)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.isDark ? '#F0D9A8' : '#5B4222')
          .maxLines(1)
          .padding({ left: 4, right: 4, top: 2, bottom: 2 })
          .backgroundColor(this.isDark ? 'rgba(52, 42, 34, 0.85)' : 'rgba(255, 250, 240, 0.85)')
          .borderRadius(6)
          .position({
            x: `${c.labelX}%`,
            y: `${c.labelY}%`
          })
          // 名称标签必须自己也能点：它在节点之后绘制，会压住节点的一部分热区
          // （例如郑州的标签正压着节点上半部），不给它回调就等于"点了没反应"
          .onClick(() => {
            this.openCity(c);
          })
      }, (c: CityPoint) => c.name)

      Text('沿黄五市 · 点击城市看遗产')
        .fontSize(10)
        .fontColor(this.isDark ? '#F0D9A8' : '#6B4E26')
        .padding({ left: 6, right: 6, top: 3, bottom: 3 })
        .backgroundColor(this.isDark ? 'rgba(52, 42, 34, 0.65)' : 'rgba(255, 250, 240, 0.65)')
        .borderRadius(8)
        .position({ x: 10, y: 10 })
    }
    .width('100%')
    .aspectRatio(1.34)
    .constraintSize({ maxWidth: 380 })
    .borderRadius(MAP_RADIUS)
    .clip(true)
    .border({ width: 1, color: 'rgba(255,255,255,0)' })
  }
}
