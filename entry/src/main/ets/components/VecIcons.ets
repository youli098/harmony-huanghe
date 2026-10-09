/**
 * 矢量自绘图标（零字体依赖）。
 * 2026-10 四次重绘：圆头线条精致风（Feather/Phosphor 系）——
 *   LineCap/LineJoin 全 Round、笔画 2.2/1.8、外框统一 17(3.5-20.5)、
 *   几何饱满圆润（平头尖角=呆板，圆头=精致，这是前三版丑的根源）。
 */
@Component
export struct VecIcon {
  /** home | compass | book | person | doc | building | flame */
  name: string = 'home';
  iconSize: number = 20;
  color: string = '#000000';

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Stack({ alignContent: Alignment.Center }) {
        if (this.name === 'home') {
          // 圆屋顶 + 圆门
          Path().commands('M4.2 11.1 L12 4.6 L19.8 11.1 V19.6 H4.2 Z')
            .stroke(this.color).strokeWidth(1.45 / vp2px(1)).strokeLineCap(LineCapStyle.Round).strokeLineJoin(LineJoinStyle.Round).fill('rgba(0,0,0,0)')
          Path().commands('M9.7 19.6 V14.9 H14.3 V19.6')
            .stroke(this.color).strokeWidth(1.1 / vp2px(1)).strokeLineCap(LineCapStyle.Round).strokeLineJoin(LineJoinStyle.Round).fill('rgba(0,0,0,0)')
        } else if (this.name === 'compass') {
          // 圆环 + 菱形指针（圆头）
          Path().commands('M12 2.8 C17.05 2.8 21.2 6.95 21.2 12 C21.2 17.05 17.05 21.2 12 21.2 C6.95 21.2 2.8 17.05 2.8 12 C2.8 6.95 6.95 2.8 12 2.8 Z')
            .stroke(this.color).strokeWidth(1.45 / vp2px(1)).strokeLineJoin(LineJoinStyle.Round).fill('rgba(0,0,0,0)')
          Path().commands('M15.6 8.4 C15.9 8.1 16.3 8.5 16 8.8 L13.2 13.2 C12.9 13.5 12.5 13.5 12.2 13.2 L8.4 10.4 C8.1 10.1 8.5 9.7 8.8 10 Z')
            .stroke(this.color).strokeWidth(1.1 / vp2px(1)).strokeLineJoin(LineJoinStyle.Round).fill('rgba(0,0,0,0)')
          Circle({ width: 1.7, height: 1.7 }).fill(this.color)
        } else if (this.name === 'book') {
          // 圆角笔记本 + 两横线
          Path().commands('M4.6 5.2 H19.4 V18.8 H4.6 Z')
            .stroke(this.color).strokeWidth(1.45 / vp2px(1)).strokeLineJoin(LineJoinStyle.Round).fill('rgba(0,0,0,0)')
          Path().commands('M8.2 5.2 V18.8')
            .stroke(this.color).strokeWidth(1.1 / vp2px(1)).strokeLineCap(LineCapStyle.Round).fill('rgba(0,0,0,0)')
          Path().commands('M11.2 9.4 H16.4 M11.2 13.4 H16.4')
            .stroke(this.color).strokeWidth(1.1 / vp2px(1)).strokeLineCap(LineCapStyle.Round).fill('rgba(0,0,0,0)')
        } else if (this.name === 'person') {
          // 圆头 + 圆肩（严格对称）
          Path().commands('M12 3.9 C14.05 3.9 15.7 5.55 15.7 7.6 C15.7 9.65 14.05 11.3 12 11.3 C9.95 11.3 8.3 9.65 8.3 7.6 C8.3 5.55 9.95 3.9 12 3.9 Z')
            .stroke(this.color).strokeWidth(1.45 / vp2px(1)).strokeLineJoin(LineJoinStyle.Round).fill('rgba(0,0,0,0)')
          Path().commands('M5.4 20.2 C5.4 16.5 8.35 14.1 12 14.1 C15.65 14.1 18.6 16.5 18.6 20.2')
            .stroke(this.color).strokeWidth(1.45 / vp2px(1)).strokeLineCap(LineCapStyle.Round).fill('rgba(0,0,0,0)')
        } else if (this.name === 'doc') {
          // 圆角文档 + 折角 + 一横线
          Path().commands('M6.2 3.8 H14 L18.6 8.4 V20.2 H6.2 Z')
            .stroke(this.color).strokeWidth(1.45 / vp2px(1)).strokeLineJoin(LineJoinStyle.Round).fill('rgba(0,0,0,0)')
          Path().commands('M13.8 4 V8.4 H18.4')
            .stroke(this.color).strokeWidth(1.1 / vp2px(1)).strokeLineCap(LineCapStyle.Round).strokeLineJoin(LineJoinStyle.Round).fill('rgba(0,0,0,0)')
          Path().commands('M9.2 13.4 H15.6')
            .stroke(this.color).strokeWidth(1.1 / vp2px(1)).strokeLineCap(LineCapStyle.Round).fill('rgba(0,0,0,0)')
        } else if (this.name === 'building') {
          // 圆头飞檐 + 两柱
          Path().commands('M3.8 9.8 L12 4.4 L20.2 9.8')
            .stroke(this.color).strokeWidth(1.45 / vp2px(1)).strokeLineCap(LineCapStyle.Round).strokeLineJoin(LineJoinStyle.Round).fill('rgba(0,0,0,0)')
          Path().commands('M5.6 9.8 V19.6 M18.4 9.8 V19.6')
            .stroke(this.color).strokeWidth(1.45 / vp2px(1)).strokeLineCap(LineCapStyle.Round).fill('rgba(0,0,0,0)')
          Path().commands('M9.8 13 V19.6 M14.2 13 V19.6')
            .stroke(this.color).strokeWidth(1.1 / vp2px(1)).strokeLineCap(LineCapStyle.Round).fill('rgba(0,0,0,0)')
        } else if (this.name === 'flame') {
          // 圆头火焰 + 内焰
          Path().commands('M12 3.6 C12 3.6 6.8 8.2 6.8 13.2 C6.8 16.7 9.1 20.4 12 20.4 C14.9 20.4 17.2 16.7 17.2 13.2 C17.2 8.2 12 3.6 12 3.6 Z')
            .stroke(this.color).strokeWidth(1.45 / vp2px(1)).strokeLineJoin(LineJoinStyle.Round).fill('rgba(0,0,0,0)')
          Path().commands('M12 11.6 C12 11.6 10 13.4 10 15.2 C10 16.8 10.9 18.1 12 18.1 C13.1 18.1 14 16.8 14 15.2 C14 13.4 12 11.6 12 11.6 Z')
            .stroke(this.color).strokeWidth(1.1 / vp2px(1)).strokeLineJoin(LineJoinStyle.Round).fill('rgba(0,0,0,0)')
        }
      }
      .width(24)
      .height(24)
      .scale({ x: vp2px(this.iconSize) / 24, y: vp2px(this.iconSize) / 24 })
    }
    .width(this.iconSize)
    .height(this.iconSize)
  }
}
