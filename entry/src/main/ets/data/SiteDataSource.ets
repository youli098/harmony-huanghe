import { Site } from '../model/Site';

/**
 * LazyForEach 数据源（List 虚拟化必备）。
 * 首页/探索页 57 张毛玻璃卡片此前用 Scroll+ForEach 全量构建（每张 backgroundEffect
 * 实时模糊 + 阴影），低端机/模拟器滚动掉帧；换 List+LazyForEach 后只构建可视区±缓存项。
 */
export class SiteDataSource implements IDataSource {
  private items: Site[] = [];
  private listeners: DataChangeListener[] = [];

  constructor(items: Site[]) {
    this.items = items;
  }

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): Site {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const pos = this.listeners.indexOf(listener);
    if (pos >= 0) {
      this.listeners.splice(pos, 1);
    }
  }

  /** 整体替换数据集（加载完成/筛选变化），通知 LazyForEach 全量刷新 */
  update(items: Site[]): void {
    this.items = items;
    this.listeners.forEach((l: DataChangeListener) => {
      l.onDataReloaded();
    });
  }
}
