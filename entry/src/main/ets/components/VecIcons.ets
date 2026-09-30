/**
 * 矢量自绘图标（零字体依赖）。
 * 替代 emoji：真机/投影/评委设备上渲染完全一致，不赌 sys.symbol 命名。
 * 全部图形在 24×24 坐标系内用 Path/Circle 绘制，整体等比缩放到 size。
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
          Path().commands('M12 2 L22 11 L19 11 L19 22 L14.5 22 L14.5 15 L9.5 15 L9.5 22 L5 22 L5 11 L2 11 Z')
            .fill(this.color)
        } else if (this.name === 'compass') {
          Circle({ width: 18, height: 18 })
            .stroke(this.color)
            .strokeWidth(2)
            .fill('rgba(0,0,0,0)')
          Path().commands('M12 5 L14.6 12 L12 19 L9.4 12 Z')
            .fill(this.color)
        } else if (this.name === 'book') {
          Path().commands('M4 3 L11 3 L11 21 L4 21 Z')
            .fill(this.color)
          Path().commands('M13 3 L20 3 L20 21 L13 21 Z')
            .fill(this.color)
            .opacity(0.62)
          Path().commands('M12 3 L12 21')
            .stroke('#FFFFFF')
            .strokeWidth(1.5)
            .fill('rgba(0,0,0,0)')
        } else if (this.name === 'person') {
          Circle({ width: 9, height: 9 })
            .fill(this.color)
            .translate({ y: -6 })
          Path().commands('M4.5 22 C4.5 15.5 19.5 15.5 19.5 22 Z')
            .fill(this.color)
        } else if (this.name === 'doc') {
          Path().commands('M5 2 L14.5 2 L19 6.5 L19 22 L5 22 Z')
            .fill(this.color)
          Path().commands('M8 9 L16 9 M8 13 L16 13 M8 17 L13 17')
            .stroke('#FFFFFF')
            .strokeWidth(1.6)
            .fill('rgba(0,0,0,0)')
        } else if (this.name === 'building') {
          Path().commands('M3 22 L3 8 L21 8 L21 22 Z')
            .fill(this.color)
          Path().commands('M2 8 L12 2 L22 8 Z')
            .fill(this.color)
          Path().commands('M7 11 L7 19 M12 11 L12 19 M17 11 L17 19')
            .stroke('#FFFFFF')
            .strokeWidth(1.6)
            .fill('rgba(0,0,0,0)')
        } else if (this.name === 'flame') {
          Path().commands('M12 2 C12 2 5 10.5 5 15.5 C5 19.2 8.1 22 12 22 C15.9 22 19 19.2 19 15.5 C19 10.5 12 2 12 2 Z')
            .fill(this.color)
          Path().commands('M12 12 C12 12 8.6 15.5 8.6 17.6 C8.6 19.4 10.1 20.6 12 20.6 C13.9 20.6 15.4 19.4 15.4 17.6 C15.4 15.5 12 12 12 12 Z')
            .fill('#FFFFFF')
            .opacity(0.85)
        }
      }
      .width(24)
      .height(24)
      .scale({ x: this.iconSize / 24, y: this.iconSize / 24 })
    }
    .width(this.iconSize)
    .height(this.iconSize)
  }
}
