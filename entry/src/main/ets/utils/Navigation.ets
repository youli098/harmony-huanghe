/**
 * 导航 - 基于 NavPathStack 的统一跳转（替代已废弃的 @ohos.router）
 */
export const appPathStack: NavPathStack = new NavPathStack();

export const PAGES: PagesInterface = {
  index: 'home',
  statistics: 'statistics',
  budget: 'budget',
  settings: 'settings',
  addBill: 'addBill',
  billDetail: 'billDetail',
  billList: 'billList',
  importBill: 'importBill',
  autoRecord: 'autoRecord',
};

interface PagesInterface {
  index: string;
  statistics: string;
  budget: string;
  settings: string;
  autoRecord: string;
  importBill: string;
  addBill: string;
  billDetail: string;
  billList: string;
}

/** 子页面入栈 */
export function pushPage(name: string, param?: string): void {
  if (param !== undefined) {
    appPathStack.pushPathByName(name, param);
  } else {
    appPathStack.pushPathByName(name, '');
  }
}

/** 子页面出栈（返回） */
export function popPage(): void {
  appPathStack.pop();
}
