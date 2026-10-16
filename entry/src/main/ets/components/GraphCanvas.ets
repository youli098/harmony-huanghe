/**
 * 知识节点网络画布（创新拓展 1 的可视化核心）——星链风格重绘版。
 * 结构：Canvas 只画连线（中心→节点 / 枢纽→节点），节点圆点与标签是 DOM 覆盖层，
 * 天然可点击（onNodeTap），比 Canvas 命中测试稳。
 *
 * 视觉（2026-10 极简金弧改版，用户从三候选中选定）：
 *   · 连线：单一细金弧（微弧贝塞尔 + 枢纽→节点淡出），无辉光堆叠
 *   · 节点：卫星=小金点；枢纽=奶油描边金环 + 金心
 *   · 标签：极淡金字直接浮于图上，无胶囊底片
 *   · 背景：奶油米白→浅暖渐变（深夜=暖褐深色），留白多、元素最少
 * 性能：全部静态绘制（仅 onReady / 尺寸变化时重绘），零动画零定时器。
 *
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

/** 极简金弧配色（单色金）：主金=连线/卫星，深金=枢纽环心，金标题=选中节点 */
const GOLD: string = '#C9A227';
const GOLD_DEEP: string = '#A8862A';
const GOLD_TEXT: string = '#8A6D22';
const FAINT_LIGHT: string = '#B8A98A'; // 浅底淡标签
const FAINT_DARK: string = '#C9B489';  // 深底淡标签
/** 分组色统一为金（极简单色），保留数组以兼容 compute 的取色索引 */
const GROUP_COLORS: string[] = [GOLD];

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
  /** 深夜模式（标签与背景配色） */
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
            id: n.id, label: n.label, color: GOLD,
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
    // cluster：中心节点 + 各分组枢纽环绕中心 + 组内卫星绕枢纽
    const cx: number = w / 2;
    const cy: number = h / 2;
    // 中心（图谱主节点，取输入里的 isHub）
    const centers: GNode[] = this.nodes.filter((n: GNode) => n.isHub);
    if (centers.length > 0) {
      out.push({
        id: centers[0].id, label: centers[0].label, color: GOLD,
        x: cx, y: cy, isHub: true, hx: cx, hy: cy
      });
    }
    const nG: number = groups.length > 0 ? groups.length : 1;
    const ringRx: number = w * 0.32;
    const ringRy: number = h * 0.30;
    const satR: number = Math.min(w, h) * 0.15;
    groups.forEach((g: string, gi: number) => {
      const ga: number = -Math.PI * 3 / 4 + (gi / nG) * Math.PI * 2;
      const gx: number = cx + ringRx * Math.cos(ga);
      const gy: number = cy + ringRy * Math.sin(ga);
      // 分组枢纽 = 组名（虚拟节点，不响应点击），连中心
      out.push({
        id: `hub_${g}`, label: g, color: GOLD_DEEP,
        x: gx, y: gy, isHub: true, hx: cx, hy: cy
      });
      const inGroup = this.nodes.filter((n: GNode) => n.group === g && !n.isHub);
      inGroup.forEach((n: GNode, i: number) => {
        const a: number = (i / Math.max(1, inGroup.length)) * Math.PI * 2 - Math.PI / 2;
        out.push({
          id: n.id, label: n.label, color: GOLD,
          x: gx + satR * Math.cos(a), y: gy + satR * Math.sin(a),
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

  /** 标签淡色：浅底用暖灰、深底用暖米 */
  private faint(): string {
    return this.dark ? FAINT_DARK : FAINT_LIGHT;
  }

  /**
   * 极简金弧连线：单一细弧（微弧贝塞尔 + 枢纽→节点淡出）。
   * 控制点取弦中点外法线偏移 9%——极轻弧度，点到为止。
   */
  private drawLines(): void {
    const ctx = this.ctx;
    ctx.clearRect(0, 0, this.w, this.graphH);
    const base: number = this.dark ? 0.60 : 0.42;
    const fade: number = this.dark ? 0.18 : 0.12;
    // 中心暖金径向柔光（极简金弧的「渐变」来源）
    const roots: GPos[] = this.pos.filter((p: GPos) => p.isHub && p.x === p.hx && p.y === p.hy);
    if (roots.length > 0) {
      const rt: GPos = roots[0];
      const gr: number = Math.min(this.w, this.graphH) * 0.32;
      const glow = ctx.createRadialGradient(rt.x, rt.y, 0, rt.x, rt.y, gr);
      glow.addColorStop(0, this.withAlpha(GOLD, this.dark ? 0.22 : 0.20));
      glow.addColorStop(1, this.withAlpha(GOLD, 0));
      ctx.fillStyle = glow;
      ctx.fillRect(0, 0, this.w, this.graphH);
    }
    this.pos.forEach((p: GPos) => {
      // 中心节点自身不画连线（自父跳过）；分组枢纽连中心、卫星连枢纽
      if (p.x === p.hx && p.y === p.hy) {
        return;
      }
      const dx: number = p.x - p.hx;
      const dy: number = p.y - p.hy;
      const mx: number = (p.hx + p.x) / 2 - dy * 0.09;
      const my: number = (p.hy + p.y) / 2 + dx * 0.09;
      const grad = ctx.createLinearGradient(p.hx, p.hy, p.x, p.y);
      grad.addColorStop(0, this.withAlpha(GOLD, base));
      grad.addColorStop(1, this.withAlpha(GOLD, fade));
      ctx.lineWidth = 1;
      ctx.strokeStyle = grad;
      ctx.beginPath();
      ctx.moveTo(p.hx, p.hy);
      ctx.quadraticCurveTo(mx, my, p.x, p.y);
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
        Column({ space: 3 }) {
          Stack({ alignContent: Alignment.Center }) {
            if (p.isHub) {
              // 枢纽：奶油描边金环 + 金心
              Circle({ width: 20, height: 20 })
                .fill(this.dark ? 'rgba(30, 24, 14, 0.9)' : '#FCFAF7')
                .stroke(this.withAlpha(GOLD, 0.9))
                .strokeWidth(1.3)
              Circle({ width: 8, height: 8 })
                .fill(GOLD_DEEP)
            } else {
              // 卫星：小金点
              Circle({ width: 7, height: 7 })
                .fill(this.withAlpha(GOLD, 0.72))
            }
          }
          .width(p.isHub ? 20 : 7)
          .height(p.isHub ? 20 : 7)
          if (this.showLabels || p.isHub || p.id === this.selId) {
            Text(p.label)
              .fontSize((p.isHub && p.x === p.hx && p.y === p.hy) ? this.labelSize + 3 : (p.isHub ? this.labelSize + 2 : this.labelSize))
              .fontWeight((p.id === this.selId || (p.isHub && p.x === p.hx && p.y === p.hy)) ? FontWeight.Bold : (p.isHub ? FontWeight.Medium : FontWeight.Regular))
              .fontColor((p.id === this.selId || (p.isHub && p.x === p.hx && p.y === p.hy)) ? GOLD_TEXT : this.faint())
              .maxLines(1)
              .width(p.isHub ? 96 : 76)
              .textAlign(TextAlign.Center)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .width(p.isHub ? 96 : ((this.showLabels || p.id === this.selId) ? 76 : 7))
        .position({
          x: p.x - (p.isHub ? 48 : ((this.showLabels || p.id === this.selId) ? 38 : 3.5)),
          y: p.y - (p.isHub ? 10 : 3.5)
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
        ? [['#241D12', 0.0], ['#1A140C', 1.0]]
        : [['#FCFAF7', 0.0], ['#F5EFE4', 1.0]]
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
