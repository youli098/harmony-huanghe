# -*- coding: utf-8 -*-
import json
from pathlib import Path

path = Path('entry/src/main/resources/rawfile/sites.json')
data = json.loads(path.read_text(encoding='utf-8'))

TEMPLATES = {
    '聚落遗址': [
        ('彩陶盆', '典型彩陶器，见于遗址生活区堆积'),
        ('尖底瓶', '汲水陶器，反映先民日常取水与陶器工艺'),
        ('磨制石器', '石斧、石铲等生产工具，对应定居农业生活'),
    ],
    '都城遗址': [
        ('青铜礼器', '都邑祭祀与礼仪用器，象征早期国家礼制'),
        ('卜骨', '占卜遗存，见于都邑宗庙或宫殿区相关堆积'),
        ('玉礼器', '玉璧/玉璋等礼玉，体现都邑等级与祭祀体系'),
    ],
    '墓葬群': [
        ('随葬陶器', '墓葬组合陶器，反映葬俗与器用制度'),
        ('玉殓器', '随葬玉器，见于较高等级墓葬'),
        ('墓志或铭刻', '记述墓主身份或纪年的文字材料'),
    ],
    '窑址': [
        ('青瓷残片', '窑址堆积中的典型青瓷器残件'),
        ('窑具', '支钉、垫饼等装烧用具，反映装烧工艺'),
        ('完整器标本', '复原完整器，代表该窑口产品面貌'),
    ],
    '古建筑': [
        ('碑刻', '建筑相关碑记，载营建沿革或捐修信息'),
        ('琉璃构件', '屋面琉璃瓦件或脊饰，体现建筑等级'),
        ('匾额题记', '建筑本体匾联或墙垣题记，具历史信息'),
    ],
    '石窟寺': [
        ('造像碑', '窟龛造像碑刻，代表石窟雕刻艺术'),
        ('礼佛图浮雕', '供养礼佛题材浮雕，反映信仰与艺术交流'),
        ('题记刻石', '窟区题记刻石，保存营建或巡礼信息'),
    ],
}

relic_count = 0
for s in data['sites']:
    t = s.get('type', '')
    keys = TEMPLATES.get(t, TEMPLATES['聚落遗址'])
    picks = keys[:3] if t in ('都城遗址', '石窟寺', '古建筑') else keys[:2]
    relics = []
    for i, (name, summary) in enumerate(picks, 1):
        rid = f"{s['id']}_r{i}"
        relics.append({
            'id': rid,
            'name': name,
            'summary': f'「{s["name"]}」相关{name}：{summary}。',
            'siteId': s['id'],
        })
        relic_count += 1
    s['relics'] = relics

path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
ids = [r['id'] for s in data['sites'] for r in s['relics']]
print('sites', len(data['sites']), 'relics', relic_count)
print('min', min(len(s['relics']) for s in data['sites']), 'max', max(len(s['relics']) for s in data['sites']))
print('unique', len(set(ids)) == len(ids))
