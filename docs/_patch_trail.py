# -*- coding: utf-8 -*-
"""Replace NotesTab.generateTrailReport body with TrailReport.buildTrailReport call."""
from pathlib import Path

path = Path(r'C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\pages\NotesTab.ets')
text = path.read_text(encoding='utf-8')
start = text.find('  async generateTrailReport(): Promise<void> {')
end = text.find('  /**\n   * 合并某遗址的全部笔记为一篇结构化知识文档')
if start < 0 or end < 0:
    raise SystemExit(f'markers not found start={start} end={end}')

replacement = '''  async generateTrailReport(): Promise<void> {
    if (this.allNotes.length === 0) {
      this.mergeMsg = '还没有笔记，无法生成研学足迹';
      return;
    }
    const report = buildTrailReport(this.allNotes, (siteId: string) => {
      return trailResolver(this.siteOf(siteId));
    });
    await userStore.saveDoc({
      siteId: 'trail',
      siteName: '黄河研学足迹',
      content: report.content,
      ts: Date.now()
    });
    this.mergeMsg = `已生成研学足迹（${report.noteCount} 条笔记 / ${report.cityCount} 城）`;
    await this.reload();
    if (this.mergeTimer >= 0) {
      clearTimeout(this.mergeTimer);
    }
    this.mergeTimer = setTimeout(() => {
      this.mergeMsg = '';
      this.mergeTimer = -1;
    }, 3000);
  }

'''
text = text[:start] + replacement + text[end:]
# import TrailReport
old_imp = "import { userStore, NoteEntry, DocEntry } from '../data/UserStore';"
new_imp = ("import { userStore, NoteEntry, DocEntry } from '../data/UserStore';\n"
           "import { buildTrailReport, trailResolver } from '../data/TrailReport';")
if old_imp in text:
    text = text.replace(old_imp, new_imp, 1)
else:
    print('WARN: import line not found')
path.write_text(text, encoding='utf-8')
print('replaced generateTrailReport, len', len(text))
