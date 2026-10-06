/**
 * 黄河记忆 · 全局动效规范（澎湃 HyperOS 风「线性动效」）
 *
 * 四条原则（对应澎湃「全局统一线性动画」的特征）：
 * 1. **全局一条曲线**：所有页面跳转 / 弹层 / Tab 切换共用同一套曲线与时长阶梯，
 *    杜绝"忽快忽慢、各页各调"的割裂感——这是澎湃线性动效最核心的一点。
 * 2. **无回弹**：不用 SpringMotion。弹簧会过冲回弹（观感"弹"而不"线性"），
 *    而且会让 animateTo 的 duration 失效（见 component/common.d.ts:3416），
 *    节奏不可预期——上一版"飞层没铺满就被 push"就是这么来的。
 * 3. **固定时长**：走 cubic-bezier，duration 真实生效，节奏可预期。
 * 4. **克制**：只做位移 / 缩放 / 透明度，不堆花哨特效。
 *
 * ⚠️ 想换成更"硬"的纯匀速观感，只改下面 3 行 CURVE_* 即可全局生效，
 *    例如把 CURVE_ENTER 改成 Curve.Linear（匀速入场）。
 *    默认用系统级「快出缓入」曲线——这是原生系统实际使用的顺滑观感，
 *    不是 CSS 意义上速度恒定不变的匀速直线。
 */

/** 进入 / 展开 / 铺满：快出缓入，速度单调收敛，全局统一 */
const CURVE_ENTER: Curve = Curve.FastOutSlowIn;
/** 退出 / 收起：加速离场，干脆不拖沓 */
const CURVE_EXIT: Curve = Curve.FastOutLinearIn;
/** 位移跟随（下拉、列表补位）：强减速，收尾极稳 */
const CURVE_MOVE: Curve = Curve.LinearOutSlowIn;

/** 时长阶梯（同一节奏体系，动作越大越长；页面跳转只用 LARGE / MEDIUM 两档） */
const DUR_MICRO: number = 90;
const DUR_SMALL: number = 180;
const DUR_MEDIUM: number = 260;
const DUR_LARGE: number = 340;

export class Motion {
  // ===== 曲线（全应用唯一来源）=====
  static readonly CURVE_ENTER: Curve = CURVE_ENTER;
  static readonly CURVE_EXIT: Curve = CURVE_EXIT;
  static readonly CURVE_MOVE: Curve = CURVE_MOVE;

  /**
   * 旧调用点别名：ExploreTab / MineTab / NotesTab / Index 直接用 EASE_OUT、EASE_IN，
   * 这里指向同一套曲线，等于不动那几个文件就完成了全局统一。
   */
  static readonly EASE_OUT: Curve = CURVE_ENTER;
  static readonly EASE_IN: Curve = CURVE_EXIT;

  // ===== 时长阶梯 =====
  static readonly DUR_MICRO: number = DUR_MICRO;
  static readonly DUR_SMALL: number = DUR_SMALL;
  static readonly DUR_MEDIUM: number = DUR_MEDIUM;
  static readonly DUR_LARGE: number = DUR_LARGE;

  // ===== 页面跳转（全部落在这两档上）=====
  /** 飞层从卡片矩形铺满全窗 */
  static readonly OPEN_GROW: number = DUR_LARGE;
  /** 目的地「显影」：换皮幕布淡出 + 内容上移淡入 */
  static readonly DEVELOP: number = DUR_MEDIUM;
  /**
   * 返回退场（澎湃 OS4「界面主体向下收拢，底页原地承接」）。
   * 方向与打开对称：打开是从卡片向上/向外铺满，返回就向下滑出。
   *
   * ⚠️ 这里刻意**只给位移，不给缩放**。页面级转场的 scale 不会被底页复位，
   *    每次 pop 都会在底页残留一次缩放（实测表现为"从详情返回首页时整页被反复放大"）。
   *    位移量没有这个问题，所以"向下收拢"的观感靠位移 + 淡出来表达。
   */
  static readonly PAGE_BACK: number = DUR_MEDIUM;
  /** 向下滑出的位移（vp） */
  static readonly PAGE_BACK_Y: number = 48;
  /** 飞层铺满末期把「图标 + 名字」收掉：压到接近铺满才收，避免末期只剩空白幕布 */
  static readonly FACE_DELAY: number = DUR_LARGE - DUR_SMALL - 30;
  static readonly FACE_OUT: number = DUR_SMALL;
  /** 兜底：曲线动画若未回调 onFinish，超时也强行推进页面 */
  static readonly OPEN_FALLBACK: number = DUR_LARGE + 400;

  // ===== 页内控件（同一曲线，仅时长分档）=====
  /** Tab 切换 */
  static readonly PAGE: number = 300;
  /** 下拉面板展开 */
  static readonly POP_ENTER: number = 220;
  /** 下拉面板收起 */
  static readonly POP_EXIT: number = DUR_SMALL;
  /** 按压反馈 */
  static readonly PRESS: number = DUR_MICRO;

  // ===== 液态玻璃微交互（iOS 26 风）=====
  /**
   * 性能红线（液态玻璃动效全站遵守）：
   * 只动 transform / opacity / shadow —— 它们走 GPU 合成层；
   * 严禁动画 backgroundEffect / blur / 模糊半径 / tint（重绘即掉帧，见 07-18 画布事故）。
   */
  /** 按压缩放：玻璃面回缩 0.965（iOS 触感），松手回弹走 CURVE_ENTER */
  static readonly PRESS_SCALE: number = 0.965;
  /** 悬停/预按（大卡）轻压缩放 */
  static readonly PRESS_SOFT: number = 0.985;
  /** 高光扫过（流光）一次性时长 */
  static readonly SWEEP: number = 720;
  static readonly CURVE_SWEEP: Curve = Curve.EaseInOut;
  /** 导航活性指示形变 / 玻璃面状态切换 */
  static readonly MORPH: number = DUR_SMALL;
  /** 点按回弹（松手段）：慢进慢出，iOS 式从容触感 */
  static readonly TAP_OUT: number = 320;
  /** 导航按压缩放（旧 0.90 回缩过狠显廉价） */
  static readonly PRESS_SCALE_NAV: number = 0.93;
}
