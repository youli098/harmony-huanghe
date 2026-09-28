# -*- coding: utf-8 -*-
"""Wrap Selects in compact glass capsules so they look like other glass controls."""
from pathlib import Path

root = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages')

GLASS = """              Row() {
                Select(%s)
                  .selected(%s)
                  .value(%s)
                  .font({ size: %s })
                  .fontColor(palette(this.isDark).text)
                  .backgroundColor(Color.Transparent)
                  .width('100%%')
                  .onSelect(%s)
              }
              .height(34)
              .width(%s)
              .padding({ left: 4, right: 8 })
              .backgroundColor(this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
              .border({ width: 1, color: palette(this.isDark).glassBorder })
              .borderRadius(RADIUS_MD)
              .margin({ bottom: 6 })"""

# --- NotesTab tag Select ---
p = root / 'NotesTab.ets'
t = p.read_text(encoding='utf-8')
old_tag_start = t.find('            Select(this.buildTagOptions())')
old_tag_end = t.find('          }', old_tag_start)
# find the closing of the if block's select chain - safer: replace known block
import re
pat = re.compile(
    r'            Select\(this\.buildTagOptions\(\)\)\n'
    r'              \.selected\([^\n]+\n'
    r'              \.value\([^\n]+\n'
    r'              \.font\(\{ size: 12 \}\)\n'
    r'              \.fontColor\([^\n]+\n'
    r'              \.backgroundColor\([^\n]+\n'
    r'              \.backgroundEffect\(\{[\s\S]*?\}\)\n'
    r'              \.border\([^\n]+\n'
    r'              \.borderRadius\(RADIUS_MD\)\n'
    r'              \.margin\(\{ bottom: 6 \}\)\n'
    r'              \.onSelect\(\(index: number\) => \{[\s\S]*?\}\)\n',
    re.M
)
m = pat.search(t)
if m:
    new_tag = """            Row() {
              Select(this.buildTagOptions())
                .selected(this.selTag.length === 0 ? 0 : this.allTags().indexOf(this.selTag))
                .value(this.selTag.length === 0 ? '全部标签' : this.selTag)
                .font({ size: 11 })
                .fontColor(palette(this.isDark).text)
                .backgroundColor(Color.Transparent)
                .width('100%')
                .onSelect((index: number) => {
                  const tags = this.allTags();
                  if (index >= 0 && index < tags.length) {
                    this.selTag = tags[index];
                  }
                })
            }
            .height(32)
            .padding({ left: 4, right: 8 })
            .backgroundColor(this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor)
            .backgroundEffect({
              radius: palette(this.isDark).blurRadius,
              color: palette(this.isDark).glassColor,
              saturation: palette(this.isDark).saturation
            })
            .border({ width: 1, color: palette(this.isDark).glassBorder })
            .borderRadius(14)
            .margin({ bottom: 6 })
"""
    t = t[:m.start()] + new_tag + t[m.end():]
    print('tag select wrapped')
else:
    print('tag select pattern miss')

# site Select in sheet: constrain height
pat2 = re.compile(
    r'              Select\(this\.buildSiteOptions\(\)\)\n'
    r'                \.value\([^\n]+\n'
    r'                \.font\(\{ size: 13 \}\)\n'
    r'                \.fontColor\([^\n]+\n'
    r'                \.backgroundColor\([^\n]+\n'
    r'                \.backgroundEffect\(\{[\s\S]*?\}\)\n'
    r'                \.border\([^\n]+\n'
    r'                \.borderRadius\(RADIUS_MD\)\n'
    r'                \.width\(\'100%\'\)\n'
    r'                \.onSelect\(\(index: number\) => \{[\s\S]*?\}\)\n',
    re.M
)
m2 = pat2.search(t)
if m2:
    new_site = """              Row() {
                Select(this.buildSiteOptions())
                  .value(this.editSiteId.length === 0 ? '选择遗址' : this.siteLabel(this.editSiteId))
                  .font({ size: 12 })
                  .fontColor(palette(this.isDark).text)
                  .backgroundColor(Color.Transparent)
                  .width('100%')
                  .onSelect((index: number) => {
                    this.editSiteId = SiteRepository.getAll()[index].id;
                  })
              }
              .height(36)
              .width('100%')
              .padding({ left: 4, right: 8 })
              .backgroundColor(this.isDark ? palette(this.isDark).cardFill : palette(this.isDark).glassColor)
              .backgroundEffect({
                radius: palette(this.isDark).blurRadius,
                color: palette(this.isDark).glassColor,
                saturation: palette(this.isDark).saturation
              })
              .border({ width: 1, color: palette(this.isDark).glassBorder })
              .borderRadius(RADIUS_MD)
              .width('100%')
"""
    t = t[:m2.start()] + new_site + t[m2.end():]
    print('site select wrapped')
else:
    print('site select pattern miss')
p.write_text(t, encoding='utf-8')
print('NotesTab brace', t.count('{') - t.count('}'))

# --- ExploreTab three selects: force height 34 ---
p = root / 'ExploreTab.ets'
t = p.read_text(encoding='utf-8')
t = t.replace('.font({ size: 12 })\n            .fontColor(palette(this.isDark).text)',
              '.font({ size: 11 })\n            .fontColor(palette(this.isDark).text)')
# add height before layoutWeight on Select
t = t.replace('.borderRadius(RADIUS_MD)\n            .layoutWeight(1)',
              '.borderRadius(RADIUS_MD)\n            .height(34)\n            .layoutWeight(1)')
p.write_text(t, encoding='utf-8')
print('ExploreTab brace', t.count('{') - t.count('}'), 'height34', t.count('.height(34)'))
