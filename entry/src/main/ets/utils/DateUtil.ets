/**
 * 日期工具（ArkTS 严格模式 - 无 this，无解构）
 */
export function getStartOfDay(date: number): number {
  const d = new Date(date);
  d.setHours(0, 0, 0, 0);
  return d.getTime();
}

export function getEndOfDay(date: number): number {
  const d = new Date(date);
  d.setHours(23, 59, 59, 999);
  return d.getTime();
}

export function getStartOfMonth(date: number): number {
  const d = new Date(date);
  d.setDate(1);
  d.setHours(0, 0, 0, 0);
  return d.getTime();
}

export function getEndOfMonth(date: number): number {
  const d = new Date(date);
  return new Date(d.getFullYear(), d.getMonth() + 1, 0, 23, 59, 59, 999).getTime();
}

export function formatDate(date: number): string {
  const d = new Date(date);
  const m = d.getMonth() + 1;
  const day = d.getDate();
  const mm = m < 10 ? `0${m}` : `${m}`;
  const dd = day < 10 ? `0${day}` : `${day}`;
  return `${d.getFullYear()}-${mm}-${dd}`;
}

export function formatDateCN(date: number): string {
  const d = new Date(date);
  return `${d.getFullYear()}年${d.getMonth() + 1}月${d.getDate()}日`;
}

export function formatDateTime(date: number): string {
  const d = new Date(date);
  const p2 = (v: number): string => v < 10 ? `0${v}` : `${v}`;
  return `${p2(d.getMonth() + 1)}-${p2(d.getDate())} ${p2(d.getHours())}:${p2(d.getMinutes())}`;
}

export function getMonthString(date: number): string {
  const d = new Date(date);
  const m = d.getMonth() + 1;
  const mm = m < 10 ? `0${m}` : `${m}`;
  return `${d.getFullYear()}-${mm}`;
}

export function parseMonthString(monthStr: string): number {
  const parts = monthStr.split('-');
  const year = parseInt(parts[0]);
  const month = parseInt(parts[1]);
  return new Date(year, month - 1, 1).getTime();
}

export function getPreviousMonths(count: number): string[] {
  const result: string[] = [];
  const now = new Date();
  for (let i = 0; i < count; i++) {
    const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
    const m = d.getMonth() + 1;
    const mm = m < 10 ? `0${m}` : `${m}`;
    result.push(`${d.getFullYear()}-${mm}`);
  }
  return result;
}

export function daysBetween(date1: number, date2: number): number {
  const d1 = new Date(date1);
  const d2 = new Date(date2);
  d1.setHours(0, 0, 0, 0);
  d2.setHours(0, 0, 0, 0);
  return Math.abs(Math.round((d2.getTime() - d1.getTime()) / 86400000));
}

export function isSameDay(date1: number, date2: number): boolean {
  return formatDate(date1) === formatDate(date2);
}