/**
 * 知识节点网络画布（创新拓展 1 的可视化核心）。
 * 结构：Canvas 只画连线（中心→节点 / 组枢纽→节点），节点圆点与标签是 DOM 覆盖层，
 * 天然可点击（onNodeTap），比 Canvas 命中测试稳。
 * 布局：
 *   mode='radial'  —— 中心节点 + 各分组扇区环绕（SiteDetail 的个人知识网络）
 *   mode='cluster' —— 每组一个枢纽，组内节点绕枢纽小圆环绕（我的页图谱总览）
 */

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

  private drawLines(): void {
    const ctx = this.ctx;
    ctx.clearRect(0, 0, this.w, this.graphH);
    ctx.lineWidth = 1;
    ctx.globalAlpha = 0.4;
    this.pos.forEach((p: GPos) => {
      if (p.isHub) {
        return;
      }
      ctx.strokeStyle = p.color;
      ctx.beginPath();
      ctx.moveTo(p.hx, p.hy);
      ctx.lineTo(p.x, p.y);
      ctx.stroke();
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
        Column({ space: 2 }) {
          Circle({ width: p.isHub ? 14 : 9, height: p.isHub ? 14 : 9 })
            .fill(p.color)
            .stroke(p.isHub ? '#FFFFFF' : p.color)
            .strokeWidth(p.isHub ? 2 : 0)
          if (this.showLabels || p.isHub || p.id === this.selId) {
            Text(p.label)
              .fontSize(p.isHub ? this.labelSize + 1 : this.labelSize)
              .fontWeight(p.isHub || p.id === this.selId ? FontWeight.Bold : FontWeight.Normal)
              .fontColor('#3B2F1E')
              .maxLines(1)
              .width(p.isHub ? 92 : 72)
              .textAlign(TextAlign.Center)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .width(p.isHub ? 92 : ((this.showLabels || p.id === this.selId) ? 72 : 18))
        .padding({ top: 2, bottom: 2 })
        .borderRadius(8)
        .backgroundColor(this.showLabels || p.isHub || p.id === this.selId
          ? 'rgba(255, 252, 246, 0.72)' : 'rgba(0,0,0,0)')
        .position({
          x: p.x - (p.isHub ? 46 : ((this.showLabels || p.id === this.selId) ? 36 : 9)),
          y: p.y - 6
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
    .backgroundColor('rgba(255, 250, 240, 0.5)')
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
