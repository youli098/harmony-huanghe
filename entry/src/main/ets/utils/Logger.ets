/**
 * 日志工具（ArkTS 严格模式）
 */
const TAG = 'HarmonyLedger';

export function logInfo(message: string): void {
  console.log(`[${TAG}] INFO: ${message}`);
}

export function logWarn(message: string): void {
  console.warn(`[${TAG}] WARN: ${message}`);
}

export function logError(message: string, err?: Error): void {
  console.error(`[${TAG}] ERROR: ${message}`, err);
}