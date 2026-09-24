/**
 * 遗址图标与底板配色
 *
 * 设计规则：
 * - 每个遗址一个专属 Q 版图标（取该遗址最具辨识度的标志物/出土物）
 * - 图标底板统一为**暖色玻璃渐变**（琥珀沙滩色调 + 顶部内高光 + 白描边），
 *   与全局暖琥珀金设计语言完全一致；类型差异由卡片文字徽章承担，不再用色相区分
 */

/** 类型渐变填充色（ArkTS 不允许对象字面量做类型，故显式声明） */
export interface TypeFill {
  from: string;
  to: string;
}

/** 统一暖色玻璃底板：所有遗址同色系，保证列表视觉整齐（用户指定） */
export function typeFill(type: string): TypeFill {
  return { from: '#FFE3B3', to: '#F3BC6B' };
}

/** 每个遗址的专属图标（按 ID 查表，缺省回落到通用图标） */
export function siteIcon(id: string): string {
  switch (id) {
    case 'yangshao':
      return '陶'; // 人面鱼纹彩陶盆（用汉字，避开部分模拟器 emoji 渲染空白）
    case 'miaodigou':
      return '🌸'; // 庙底沟花瓣纹彩陶
    case 'guoguo':
      return '⚔️'; // 玉柄铜芯铁剑、青铜礼器
    case 'erlitou':
      return '🐲'; // 绿松石龙形器
    case 'yanshi_shangcheng':
      return '🏯'; // 商代早期城址
    case 'hanwei_luoyang':
      return '🏰'; // 汉魏洛阳故城
    case 'suitang_luoyang':
      return '🏮'; // 明堂·天堂
    case 'longmen':
      return '🗿'; // 卢舍那大佛
    case 'zhengzhou_shangcheng':
      return '🏛️'; // 商城宫殿基址
    case 'dahe':
      return '🌾'; // 仰韶聚落与粟作农业
    case 'shuanghuaishu':
      return '⭐'; // 北斗九星天文遗迹
    case 'wangchenggang':
      return '👑'; // 禹都阳城
    case 'songyue_pagoda':
      return '🛕'; // 嵩岳寺塔
    case 'song_ling':
      return '🐘'; // 陵前石像生
    case 'dongjing':
      return '🌉'; // 虹桥 · 清明上河图
    case 'kaifeng_wall':
      return '🧱'; // 开封城墙
    case 'iron_pagoda':
      return '🗼'; // 铁塔
    case 'xishuipo':
      return '🐉'; // 蚌塑龙 · 中华第一龙
    case 'qicheng':
      return '🛡️'; // 戚城城防与会盟
    case 'yinxu':
      return '📜'; // 甲骨文
    case 'hangu_pass':
      return '🐂'; // 老子骑青牛出关
    case 'hongqing_grottoes':
      return '🪨'; // 北魏石窟与降魔变浮雕
    case 'xipo':
      return '🏠'; // 仰韶特大型房址
    case 'baima_temple':
      return '🐴'; // 白马驮经
    case 'mangshan_tombs':
      return '⚱️'; // 历代陵墓与墓志
    case 'wangwan':
      return '🥣'; // 王湾三期陶器
    case 'eastzhou_capital':
      return '🐎'; // 天子驾六车马坑
    case 'zhenghan_city':
      return '🎵'; // 郑公大墓青铜编钟
    case 'xiaoshuangqiao':
      return '✍️'; // 商代朱书文字
    case 'shaolin_temple':
      return '🥋'; // 禅宗祖庭与少林武术
    case 'zhongyue_temple':
      return '🏔️'; // 中岳嵩山
    case 'dufu_hometown':
      return '🖋️'; // 诗圣故里
    case 'zhouqiao':
      return '⚓'; // 汴河水陆枢纽
    case 'daxiangguo_temple':
      return '🙏'; // 皇家寺院
    case 'fanta':
      return '🏯'; // 一砖一佛的北宋砖塔
    case 'gaocheng':
      return '🏰'; // 卫国都城帝丘
    case 'tieqiu':
      return '⚔️'; // 《左传》铁丘之战
    case 'beiyangping':
      return '🌺'; // 庙底沟彩陶花瓣纹
    case 'huitai':
      return '🤝'; // 秦赵会盟
    case 'kongxiang':
      return '🧘'; // 达摩禅宗
    case 'han_hangu':
      return '🚪'; // 汉函谷关门
    case 'jincun':
      return '💎'; // 错金银器
    case 'hanjia_cang':
      return '🌾'; // 国家粮仓
    case 'suyang':
      return '🏕️'; // 史前聚落
    case 'gongyi_grottoes':
    case 'gongyi_kiln':
      return '🛕'; // 帝后礼佛图
    case 'xishan':
      return '🧱'; // 版筑古城
    case 'qingtai':
      return '✨'; // 北斗九星
    case 'hulao':
      return '⚔️'; // 虎牢之战
    case 'songyang_academy':
      return '📚'; // 书院讲学
    case 'zheng_chekeng':
      return '🐎'; // 车马坑
    case 'guandu':
      return '🔥'; // 火烧乌巢
    case 'qifeng':
      return '📜'; // 启封改开封
    case 'chengluo':
      return '🏘️'; // 城摞城
    case 'yuefei_zhuxian':
      return '🏹'; // 岳飞精忠
    case 'huiluan':
      return '🪨'; // 回銮碑
    case 'zilu_tomb':
      return '🎓'; // 孔门子路
    case 'mazhuang':
      return '🥣'; // 龙山陶器
    default:
      return '🏛️';
  }
}
