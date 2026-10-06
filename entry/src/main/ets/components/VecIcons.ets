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

  /**
   * 光学尺寸补偿：仅人形保留小幅放大（头部+肩线天然偏轻），
   * 其余图形已统一为实心块风格（墨量相当），无需补偿。
   */
  private optScale(): number {
    // 光学归一（2026-10 二次校准）：四个导航图标视觉外框统一到 ~18-19。
    // home 19x19 实心为基准；圆盘（compass）同尺寸看起来更大故 -6%；
    // 实心方块（book）-3%；人形轮廓按身高对齐 home。
    if (this.name === 'person') {
      return 0.97;
    }
    if (this.name === 'book') {
      return 0.97;
    }
    if (this.name === 'compass') {
      return 0.94;
    }
    return 1.0;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Stack({ alignContent: Alignment.Center }) {
        if (this.name === 'home') {
          Path().commands('M12 2.5 L21.5 11.2 L18.6 11.2 L18.6 21.5 L14.6 21.5 L14.6 15 L9.4 15 L9.4 21.5 L5.4 21.5 L5.4 11.2 L2.5 11.2 Z')
            .fill(this.color)
        } else if (this.name === 'compass') {
          // 实心圆盘 + 白色指针（线框圆环墨量太轻，与实心图标不齐）
          Circle({ width: 18.5, height: 18.5 })
            .fill(this.color)
          Path().commands('M12 5.8 L15.2 12 L12 18.2 L8.8 12 Z')
            .fill('#FFFFFF')
          Path().commands('M12 5.8 L12 12 L8.8 12 Z')
            .fill(this.color)
            .opacity(0.5)
        } else if (this.name === 'book') {
          // 整块书形（双页+缝的分体画法视觉碎、显窄）
          Path().commands('M3.5 3.2 L20.5 3.2 L20.5 20.8 L3.5 20.8 Z')
            .fill(this.color)
          Path().commands('M12 3.2 L12 20.8')
            .stroke('#FFFFFF')
            .strokeWidth(1.8)
            .fill('rgba(0,0,0,0)')
          Path().commands('M15 7.5 L18 7.5 M15 10.5 L18 10.5')
            .stroke('#FFFFFF')
            .strokeWidth(1.4)
            .fill('rgba(0,0,0,0)')
            .opacity(0.7)
        } else if (this.name === 'person') {
          Circle({ width: 10, height: 10 })
            .fill(this.color)
            .translate({ y: -5.5 })
          Path().commands('M3.2 21.5 C3.2 14.3 20.8 14.3 20.8 21.5 Z')
            .fill(this.color)
        } else if (this.name === 'doc') {
          Path().commands('M3.5 2.5 L14.8 2.5 L20.5 8.2 L20.5 21.5 L3.5 21.5 Z')
            .fill(this.color)
          Path().commands('M7.2 9.5 L16.8 9.5 M7.2 13.5 L16.8 13.5 M7.2 17.5 L13.8 17.5')
            .stroke('#FFFFFF')
            .strokeWidth(1.6)
            .fill('rgba(0,0,0,0)')
        } else if (this.name === 'building') {
          Path().commands('M4 8 L4 21.5 L20 21.5 L20 8 Z')
            .fill(this.color)
          Path().commands('M2.5 8 L12 2.5 L21.5 8 Z')
            .fill(this.color)
          Path().commands('M8 11.5 L8 18.5 M12 11.5 L12 18.5 M16 11.5 L16 18.5')
            .stroke('#FFFFFF')
            .strokeWidth(1.6)
            .fill('rgba(0,0,0,0)')
        } else if (this.name === 'flame') {
          Path().commands('M12 2.5 C12 2.5 3.4 10.5 3.4 15.6 C3.4 19.5 7.2 21.5 12 21.5 C16.8 21.5 20.6 19.5 20.6 15.6 C20.6 10.5 12 2.5 12 2.5 Z')
            .fill(this.color)
          Path().commands('M12 12.2 C12 12.2 8.5 15.6 8.5 17.7 C8.5 19.5 10 20.7 12 20.7 C14 20.7 15.5 19.5 15.5 17.7 C15.5 15.6 12 12.2 12 12.2 Z')
            .fill('#FFFFFF')
            .opacity(0.85)
        }
      }
      .width(24)
      .height(24)
      .scale({ x: this.iconSize / 24 * this.optScale(), y: this.iconSize / 24 * this.optScale() })
    }
    .width(this.iconSize)
    .height(this.iconSize)
  }
}
