/**
 * 遗址图标与底板配色 —— 「单字印章」体系（2026-10 兼容改版）
 *
 * 设计规则：
 * - 每个遗址一个专属汉字印（取该遗址最具辨识度的标志物/出土物），
 *   汉字在真机/模拟器/投影/评委设备上渲染 100% 一致——
 *   旧版 emoji 有「部分模拟器渲染空白」实测风险，且风格混杂，全面弃用
 * - 图标底板统一为暖色玻璃渐变（琥珀沙滩色调），类型差异由卡片文字徽章承担
 */

/** 类型渐变填充色（ArkTS 不允许对象字面量做类型，故显式声明） */
export interface TypeFill {
  from: string;
  to: string;
}

/** 统一暖色玻璃底板：所有遗址同色系，保证列表视觉整齐 */
export function typeFill(type: string): TypeFill {
  return { from: '#FFE3B3', to: '#F3BC6B' };
}

/** 每个遗址的专属印字（按 ID 查表，缺省回落到通用印） */
export function siteIcon(id: string): string {
  switch (id) {
    case 'yangshao': return '陶';
    case 'miaodigou': return '花';
    case 'guoguo': return '剑';
    case 'erlitou': return '龙';
    case 'yanshi_shangcheng': return '商';
    case 'hanwei_luoyang': return '汉';
    case 'suitang_luoyang': return '唐';
    case 'longmen': return '佛';
    case 'zhengzhou_shangcheng': return '城';
    case 'dahe': return '粟';
    case 'shuanghuaishu': return '星';
    case 'wangchenggang': return '禹';
    case 'songyue_pagoda': return '塔';
    case 'song_ling': return '象';
    case 'dongjing': return '桥';
    case 'kaifeng_wall': return '墙';
    case 'iron_pagoda': return '铁';
    case 'xishuipo': return '蚌';
    case 'qicheng': return '盟';
    case 'hangu_pass': return '关';
    case 'hongqing_grottoes': return '窟';
    case 'xipo': return '房';
    case 'baima_temple': return '马';
    case 'mangshan_tombs': return '陵';
    case 'wangwan': return '皿';
    case 'eastzhou_capital': return '车';
    case 'zhenghan_city': return '钟';
    case 'xiaoshuangqiao': return '文';
    case 'shaolin_temple': return '武';
    case 'zhongyue_temple': return '岳';
    case 'dufu_hometown': return '诗';
    case 'zhouqiao': return '河';
    case 'daxiangguo_temple': return '寺';
    case 'fanta': return '砖';
    case 'gaocheng': return '丘';
    case 'tieqiu': return '战';
    case 'beiyangping': return '瓣';
    case 'huitai': return '会';
    case 'kongxiang': return '禅';
    case 'han_hangu': return '函';
    case 'jincun': return '金';
    case 'hanjia_cang': return '粮';
    case 'suyang': return '野';
    case 'gongyi_grottoes': return '礼';
    case 'gongyi_kiln': return '瓷';
    case 'xishan': return '版';
    case 'qingtai': return '斗';
    case 'hulao': return '险';
    case 'songyang_academy': return '书';
    case 'zheng_chekeng': return '驷';
    case 'guandu': return '火';
    case 'qifeng': return '启';
    case 'chengluo': return '摞';
    case 'yuefei_zhuxian': return '忠';
    case 'huiluan': return '碑';
    case 'zilu_tomb': return '儒';
    case 'mazhuang': return '陶';
    default: return '遗';
  }
}
