/**
 * 格式化工具类
 */
export class FormatUtil {
  static formatAmount(amountInCents: number): string {
    return (amountInCents / 100).toFixed(2);
  }

  static formatAmountWithSign(amountInCents: number, type: string): string {
    const yuan = Math.abs(amountInCents) / 100;
    const sign = type === 'income' ? '+' : '-';
    return `${sign}¥${yuan.toFixed(2)}`;
  }

  static formatAmountSimple(amountInCents: number): string {
    const yuan = amountInCents / 100;
    if (yuan === Math.floor(yuan)) return `¥${yuan}`;
    return `¥${yuan.toFixed(2)}`;
  }

  static formatPercent(value: number, decimals: number = 1): string {
    return `${(value * 100).toFixed(decimals)}%`;
  }

  static formatPercentValue(value: number, decimals: number = 1): string {
    return `${value.toFixed(decimals)}%`;
  }

  static formatLargeNumber(num: number): string {
    if (num >= 100000000) return `${(num / 100000000).toFixed(2)}亿`;
    if (num >= 10000) return `${(num / 10000).toFixed(2)}万`;
    return num.toString();
  }

  static maskCardNo(cardNo: string): string {
    if (cardNo.length === 4) return `****${cardNo}`;
    if (cardNo.length > 4) return `****${cardNo.slice(-4)}`;
    return cardNo;
  }

  static formatRelativeTime(timestamp: number): string {
    const now = Date.now();
    const diff = now - timestamp;
    const minute = 60 * 1000;
    const hour = 60 * minute;
    const day = 24 * hour;
    if (diff < minute) return '刚刚';
    if (diff < hour) return `${Math.floor(diff / minute)}分钟前`;
    if (diff < day) return `${Math.floor(diff / hour)}小时前`;
    if (diff < 7 * day) return `${Math.floor(diff / day)}天前`;
    const d = new Date(timestamp);
    return `${d.getMonth() + 1}月${d.getDate()}日`;
  }

  static truncate(text: string, maxLength: number): string {
    if (text.length <= maxLength) return text;
    return text.slice(0, maxLength) + '...';
  }

  static parseAmountToCents(amountStr: string): number {
    let cleaned = '';
    for (let i = 0; i < amountStr.length; i++) {
      const ch = amountStr.charAt(i);
      if (ch >= '0' && ch <= '9' || ch === '.' || ch === '-') {
        cleaned += ch;
      }
    }
    const num = parseFloat(cleaned);
    if (isNaN(num)) {
      return 0;
    }
    return Math.round(num * 100);
  }
}