# -*- coding: utf-8 -*-
from pathlib import Path

p = Path(r"C:\Users\A\Desktop\harmony_huanghe\entry\src\main\ets\data\UserStore.ets")
t = p.read_text(encoding="utf-8")

# Replace remaining store.put( with putAndCache, except inside putAndCache helper
# The helper line is: return store.put(key, value);
t = t.replace("return store.put(key, value);", "return store.put(key, value); KEEP_HELPER")

replacements = [
    (
        "async saveDoc(doc: DocEntry): Promise<void> {\n    const store = this.assertReady();\n    await store.put(`doc:${doc.siteId}`, JSON.stringify(doc));",
        "async saveDoc(doc: DocEntry): Promise<void> {\n    this.assertReady();\n    await this.putAndCache(`doc:${doc.siteId}`, JSON.stringify(doc));",
    ),
    (
        "await store.put(`coedit:${siteId}`, JSON.stringify(entry));",
        "await this.putAndCache(`coedit:${siteId}`, JSON.stringify(entry));",
    ),
    (
        "await store.put('backup:latest', json);\n    await store.put(`backup:${pkg.ts}`, json);",
        "await this.putAndCache('backup:latest', json);\n    await this.putAndCache(`backup:${pkg.ts}`, json);",
    ),
    (
        "await store.put(`fav:${pkg.favs[i].id}`, JSON.stringify(pkg.favs[i]));",
        "await this.putAndCache(`fav:${pkg.favs[i].id}`, JSON.stringify(pkg.favs[i]));",
    ),
    (
        "await store.put(`note:${pkg.notes[i].id}`, JSON.stringify(pkg.notes[i]));",
        "await this.putAndCache(`note:${pkg.notes[i].id}`, JSON.stringify(pkg.notes[i]));",
    ),
    (
        "await store.put(`coedit:${pkg.coedits[i].siteId}`, JSON.stringify(pkg.coedits[i]));",
        "await this.putAndCache(`coedit:${pkg.coedits[i].siteId}`, JSON.stringify(pkg.coedits[i]));",
    ),
    (
        "await store.put(`doc:${docs[i].siteId}`, JSON.stringify(docs[i]));",
        "await this.putAndCache(`doc:${docs[i].siteId}`, JSON.stringify(docs[i]));",
    ),
    (
        "if (pkg.profile) {\n      await store.put('profile:local', JSON.stringify(pkg.profile));\n    }",
        "if (pkg.profile) {\n      await this.putAndCache('profile:local', JSON.stringify(pkg.profile));\n    }",
    ),
    (
        "await store.put(`progress:${siteId}`, JSON.stringify(p));",
        "await this.putAndCache(`progress:${siteId}`, JSON.stringify(p));",
    ),
    (
        "await store.put('profile:local', JSON.stringify(p));",
        "await this.putAndCache('profile:local', JSON.stringify(p));",
    ),
]

for old, new in replacements:
    if old not in t:
        print("MISSING:", old[:80].replace("\n", "\\n"))
    else:
        t = t.replace(old, new)
        print("OK:", old[:60].replace("\n", "\\n"))

# Also cache on get methods
get_fixes = [
    (
        "const v = await store.get(`coedit:${siteId}`);\n      if (typeof v === 'string') {\n        return JSON.parse(v) as CoEditEntry;",
        "const v = await store.get(`coedit:${siteId}`);\n      if (typeof v === 'string') {\n        this.rememberTs(`coedit:${siteId}`, v);\n        return JSON.parse(v) as CoEditEntry;",
    ),
    (
        "const v = await store.get('backup:latest');\n        if (typeof v === 'string') {\n          return JSON.parse(v) as BackupPackage;",
        "const v = await store.get('backup:latest');\n        if (typeof v === 'string') {\n          this.rememberTs('backup:latest', v);\n          return JSON.parse(v) as BackupPackage;",
    ),
    (
        "const v = await store.get(`progress:${siteId}`);\n      if (typeof v === 'string') {\n        const p: ProgressEntry = JSON.parse(v) as ProgressEntry;",
        "const v = await store.get(`progress:${siteId}`);\n      if (typeof v === 'string') {\n        this.rememberTs(`progress:${siteId}`, v);\n        const p: ProgressEntry = JSON.parse(v) as ProgressEntry;",
    ),
    (
        "const v = await store.get('profile:local');\n      if (typeof v === 'string') {\n        return JSON.parse(v) as ProfileEntry;",
        "const v = await store.get('profile:local');\n      if (typeof v === 'string') {\n        this.rememberTs('profile:local', v);\n        return JSON.parse(v) as ProfileEntry;",
    ),
    (
        "entries.forEach((e: distributedKVStore.Entry) => {\n        if (typeof e.value.value === 'string') {\n          out.push(JSON.parse(e.value.value as string) as CoEditEntry);",
        "entries.forEach((e: distributedKVStore.Entry) => {\n        if (typeof e.value.value === 'string') {\n          this.rememberTs(e.key, e.value.value as string);\n          out.push(JSON.parse(e.value.value as string) as CoEditEntry);",
    ),
    (
        "entries.forEach((e: distributedKVStore.Entry) => {\n        if (typeof e.value.value === 'string') {\n          out.push(JSON.parse(e.value.value as string) as DocEntry);",
        "entries.forEach((e: distributedKVStore.Entry) => {\n        if (typeof e.value.value === 'string') {\n          this.rememberTs(e.key, e.value.value as string);\n          out.push(JSON.parse(e.value.value as string) as DocEntry);",
    ),
    (
        "entries.forEach((e: distributedKVStore.Entry) => {\n        if (typeof e.value.value === 'string') {\n          const p: ProgressEntry = JSON.parse(e.value.value as string) as ProgressEntry;",
        "entries.forEach((e: distributedKVStore.Entry) => {\n        if (typeof e.value.value === 'string') {\n          this.rememberTs(e.key, e.value.value as string);\n          const p: ProgressEntry = JSON.parse(e.value.value as string) as ProgressEntry;",
    ),
]

for old, new in get_fixes:
    if old not in t:
        print("MISS GET:", old[:80].replace("\n", "\\n"))
    else:
        t = t.replace(old, new)
        print("OK GET")

t = t.replace("return store.put(key, value); KEEP_HELPER", "return store.put(key, value);")

# destroy progressTimer
t = t.replace(
    "destroy(): void {\n    if (this.kvStore) {\n      this.kvStore.off('dataChange');\n      this.kvStore.off('syncComplete');\n    }\n    if (this.syncTimer >= 0) {\n      clearInterval(this.syncTimer);\n      this.syncTimer = -1;\n    }",
    "destroy(): void {\n    if (this.kvStore) {\n      this.kvStore.off('dataChange');\n      this.kvStore.off('syncComplete');\n    }\n    if (this.syncTimer >= 0) {\n      clearInterval(this.syncTimer);\n      this.syncTimer = -1;\n    }\n    if (this.progressTimer >= 0) {\n      clearInterval(this.progressTimer);\n      this.progressTimer = -1;\n    }",
)

p.write_text(t, encoding="utf-8")
print("done, remaining store.put:", t.count("await store.put("))
