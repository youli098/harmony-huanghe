/**
 * 测试环境适配层：
 * - DevEco（onDevice/Local Test）：getContext() + resourceManager 读 rawfile 的真实 sites.json
 * - 本机 node 执行器（本仓库 docs 记录的测试结果来源）：由 runner 注入同名模块，
 *   直接读工程里的真实 sites.json，走 SiteRepository.loadFromJson 同一条解析路径
 */
import { common } from '@kit.AbilityKit';
import { SiteRepository } from '../main/ets/data/SiteRepository';

export async function loadRealSites(): Promise<number> {
  const ctx = getContext() as common.UIAbilityContext;
  await SiteRepository.load(ctx);
  return SiteRepository.getAll().length;
}
