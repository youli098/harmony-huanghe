/**
 * 知识节点网络画布（创新拓展 1 的可视化核心）——星链风格重绘版。
 * 结构：Canvas 只画连线（中心→节点 / 枢纽→节点），节点圆点与标签是 DOM 覆盖层，
 * 天然可点击（onNodeTap），比 Canvas 命中测试稳。
 *
 * 视觉（2026-10 液态玻璃改版）：
 *   · 连线：贝塞尔微弧 + 枢纽→节点渐变淡出 + 外发光
 *   · 节点：辉光环 + 白描边玻璃心圆点，枢纽双环
 *   · 标签：玻璃薄片（霜面 + 亮描边），深浅色两套
 *   · 背景：极淡渐变雾面，不抢节点
 * 性能：全部静态绘制（仅 onReady / 尺寸变化时重绘），零动画零定时器。
 *
 * 布局：
 *   mode='radial'  —— 中心节点 + 各分组扇区环绕（SiteDetail 的个人知识网络）
 *   mode='cluster' —— 每组一个枢纽，组内节点绕枢纽小圆环绕（我的页图谱总览）
 */
import { palette } from '../theme/Theme';

/** 图谱节点 */
export interface GNode {
  id: string;
  label: string;
  group: string;
  isHub?: boolean;
}

/** 布局后的节点位置 */
interface GPos {
  id: string;
  label: string;
  color: string;
  x: number;
  y: number;
  isHub: boolean;
  hx: number;
  hy: number;
}

/** 分组配色轮换（琥珀/青/紫/绿/红/蓝） */
const GROUP_COLORS: string[] = ['#D97706', '#0E7490', '#7C3AED', '#16A34A', '#DC2626', '#2563EB'];

@Component
export struct GraphCanvas {
  nodes: GNode[] = [];
  /** 'radial' | 'cluster' */
  mode: string = 'radial';
  graphH: number = 300;
  labelSize: number = 9;
  /** 是否显示节点标签（总览模式关闭：仅枢纽与选中节点显示） */
  showLabels: boolean = true;
  /** 两次点击才打开（第一次点选显示名称），用于密集总览 */
  tapTwiceToOpen: boolean = false;
  /** 深夜模式（标签玻璃片与雾面背景配色） */
  dark: boolean = false;
  onNodeTap: (id: string) => void = (id: string) => {};
  @State private w: number = 0;
  @State private pos: GPos[] = [];
  @State private selId: string = '';
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  aboutToAppear(): void {
    this.pos = this.compute(320);
    this.w = 320;
  }

  /** 纯布局算法：无副作用，可单测 */
  private compute(w: number): GPos[] {
    const out: GPos[] = [];
    const h: number = this.graphH;
    const groups: string[] = [];
    this.nodes.forEach((n: GNode) => {
      if (!n.isHub && groups.indexOf(n.group) < 0 && this.mode === 'radial' && n.group.length > 0) {
        groups.push(n.group);
      }
      if (this.mode === 'cluster' && groups.indexOf(n.group) < 0) {
        groups.push(n.group);
      }
    });
    if (this.mode === 'radial') {
      // 中心节点
      let cx = w / 2;
      let cy = h / 2;
      this.nodes.forEach((n: GNode) => {
        if (n.isHub) {
          out.push({
            id: n.id, label: n.label, color: '#D97706',
            x: cx, y: cy, isHub: true, hx: cx, hy: cy
          });
        }
      });
      // 卫星按分组占扇区
      const sat = this.nodes.filter((n: GNode) => !n.isHub);
      const total = sat.length > 0 ? sat.length : 1;
      const r = Math.min(w, h) * 0.34;
      let angle = -Math.PI / 2;
      groups.forEach((g: string) => {
        const inGroup = sat.filter((n: GNode) => n.group === g);
        const span = (inGroup.length / total) * Math.PI * 2;
        const color = GROUP_COLORS[groups.indexOf(g) % GROUP_COLORS.length];
        inGroup.forEach((n: GNode, i: number) => {
          const a = angle + ((i + 0.5) / inGroup.length) * span;
          out.push({
            id: n.id, label: n.label, color: color,
            x: cx + r * Math.cos(a), y: cy + r * Math.sin(a),
            isHub: false, hx: cx, hy: cy
          });
        });
        angle += span;
      });
      return out;
    }
    // cluster：组枢纽 2 列网格 + 组内小圆环绕（无标签时光点间距足够）
    const cols = 2;
    const rows = Math.ceil(groups.length / cols);
    const cellW = w / cols;
    const cellH = h / Math.max(1, rows);
    groups.forEach((g: string, gi: number) => {
      const gx = (gi % cols + 0.5) * cellW;
      const gy = (Math.floor(gi / cols) + 0.5) * cellH;
      const color = GROUP_COLORS[gi % GROUP_COLORS.length];
      // 枢纽 = 组名（虚拟节点，不响应点击）
      out.push({
        id: `hub_${g}`, label: g, color: color,
        x: gx, y: gy, isHub: true, hx: gx, hy: gy
      });
      const inGroup = this.nodes.filter((n: GNode) => n.group === g && !n.isHub);
      const r = Math.min(cellW, cellH) * 0.36;
      inGroup.forEach((n: GNode, i: number) => {
        const a = (i / Math.max(1, inGroup.length)) * Math.PI * 2 - Math.PI / 2;
        out.push({
          id: n.id, label: n.label, color: color,
          x: gx + r * Math.cos(a), y: gy + r * Math.sin(a),
          isHub: false, hx: gx, hy: gy
        });
      });
    });
    return out;
  }

  /** #RRGGBB → rgba(..., a) */
  private withAlpha(hex: string, a: number): string {
    const r: number = parseInt(hex.substring(1, 3), 16);
    const g: number = parseInt(hex.substring(3, 5), 16);
    const b: number = parseInt(hex.substring(5, 7), 16);
    return `rgba(${r}, ${g}, ${b}, ${a})`;
  }

  /**
   * 星链连线：微弧贝塞尔 + 枢纽→节点渐变淡出 + 外发光。
   * 控制点取弦中点外法线偏移 12%——曲线让图谱「活」起来但不喧宾夺主。
   */
  private drawLines(): void {
    const ctx = this.ctx;
    ctx.clearRect(0, 0, this.w, this.graphH);
    this.pos.forEach((p: GPos) => {
      if (p.isHub) {
        return;
      }
      const dx: number = p.x - p.hx;
      const dy: number = p.y - p.hy;
      const mx: number = (p.hx + p.x) / 2 - dy * 0.12;
      const my: number = (p.hy + p.y) / 2 + dx * 0.12;
      const grad = ctx.createLinearGradient(p.hx, p.hy, p.x, p.y);
      grad.addColorStop(0, this.withAlpha(p.color, 0.55));
      grad.addColorStop(1, this.withAlpha(p.color, 0.10));
      // 外发光底层
      ctx.save();
      ctx.globalAlpha = 0.16;
      ctx.lineWidth = 3.2;
      ctx.strokeStyle = p.color;
      ctx.beginPath();
      ctx.moveTo(p.hx, p.hy);
      ctx.quadraticCurveTo(mx, my, p.x, p.y);
      ctx.stroke();
      // 主线（渐变淡出）
      ctx.restore();
      ctx.save();
      ctx.lineWidth = 1.4;
      ctx.strokeStyle = grad;
      ctx.beginPath();
      ctx.moveTo(p.hx, p.hy);
      ctx.quadraticCurveTo(mx, my, p.x, p.y);
      ctx.stroke();
      ctx.restore();
    });
    ctx.globalAlpha = 1;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Canvas(this.ctx)
        .width('100%')
        .height(this.graphH)
        .onReady(() => {
          this.drawLines();
        })
      ForEach(this.pos, (p: GPos) => {
        Column({ space: 3 }) {
          Stack({ alignContent: Alignment.Center }) {
            // 辉光环
            Circle({ width: p.isHub ? 30 : 20, height: p.isHub ? 30 : 20 })
              .fill(this.withAlpha(p.color, 0.16))
            // 主圆点：白描边玻璃心
            Circle({ width: p.isHub ? 17 : 11, height: p.isHub ? 17 : 11 })
              .fill(p.color)
              .stroke('rgba(255, 255, 255, 0.9)')
              .strokeWidth(p.isHub ? 2.2 : 1.4)
            if (p.isHub) {
              Circle({ width: 7, height: 7 })
                .fill('rgba(255, 255, 255, 0.85)')
            }
          }
          .width(p.isHub ? 30 : 20)
          .height(p.isHub ? 30 : 20)
          if (this.showLabels || p.isHub || p.id === this.selId) {
            Text(p.label)
              .fontSize(p.isHub ? this.labelSize + 2 : this.labelSize)
              .fontWeight(p.isHub || p.id === this.selId ? FontWeight.Bold : FontWeight.Medium)
              .fontColor(palette(this.dark).text)
              .maxLines(1)
              .width(p.isHub ? 96 : 76)
              .textAlign(TextAlign.Center)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .borderRadius(8)
              .backgroundColor(this.dark ? 'rgba(255, 248, 235, 0.12)' : 'rgba(255, 255, 255, 0.72)')
              .border({ width: 1, color: this.dark ? 'rgba(255, 235, 200, 0.22)' : 'rgba(255, 255, 255, 0.85)' })
          }
        }
        .width(p.isHub ? 96 : ((this.showLabels || p.id === this.selId) ? 76 : 20))
        .position({
          x: p.x - (p.isHub ? 48 : ((this.showLabels || p.id === this.selId) ? 38 : 10)),
          y: p.y - (p.isHub ? 22 : 14)
        })
        .onClick(() => {
          if (p.isHub) {
            return;
          }
          if (this.tapTwiceToOpen) {
            if (this.selId === p.id) {
              this.onNodeTap(p.id);
            } else {
              this.selId = p.id;
            }
          } else {
            this.onNodeTap(p.id);
          }
        })
      }, (p: GPos) => `${p.id}_${Math.round(p.x)}_${Math.round(p.y)}`)
    }
    .width('100%')
    .height(this.graphH)
    .clip(true)
    .borderRadius(16)
    .linearGradient({
      angle: 135,
      colors: this.dark
        ? [['rgba(255, 248, 235, 0.05)', 0.0], ['rgba(255, 248, 235, 0.0)', 1.0]]
        : [['rgba(255, 255, 255, 0.55)', 0.0], ['rgba(255, 246, 232, 0.30)', 1.0]]
    })
    .onAreaChange((_old: Area, area: Area) => {
      const nw = Number(area.width);
      if (nw > 0 && Math.abs(nw - this.w) > 2) {
        this.w = nw;
        this.pos = this.compute(nw);
        this.drawLines();
      }
    })
  }
}
