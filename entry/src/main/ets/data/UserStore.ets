import { distributedKVStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { distributedDeviceManager } from '@kit.DistributedServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { ContentKind, ContentRef, contentKey } from '../model/Site';
import { BACKUP_SCHEMA_VERSION } from './BackupCodec';
import { logInfo, logError } from '../utils/Logger';

const BUNDLE_NAME: string = 'cn.huanghe.memory';
const STORE_ID: string = 'user_data_store';

/** KVStore 中收藏条目的值结构（JSON 字符串存储，兼容跨设备同步） */
export interface FavEntry {
  /** 复合键 kind:siteId:itemKey，兼容旧数据时为 siteId */
  id: string;
  kind?: ContentKind;
  siteId?: string;
  itemKey?: string;
  title?: string;
  ts: number;
  tags: string[];
}

/** KVStore 中笔记条目的值结构 */
export interface NoteEntry {
  id: string;
  siteId: string;
  kind?: ContentKind;
  itemKey?: string;
  title?: string;
  text: string;
  ts: number;
  tag: string;
  /** 证据锚 contentKey 列表，如 discovery:yangshao:d0；旧笔记可无此字段 */
  evidence?: string[];
}

/**
 * 协同共建条目（加分项：多端协同编辑）
 * 同一遗址的「档案补充」字段允许多台设备共同编辑，KVStore 按时间戳收敛冲突，
 * editor 字段保留最后写入设备名，用于界面展示「内容来自哪台设备」。
 */
export interface CoEditEntry {
  siteId: string;
  siteName: string;
  text: string;
  editor: string;
  ts: number;
}

/**
 * 合并生成的结构化知识文档（加分项 3：多端协同编辑「合并」能力，
 * 把同一遗址的多条笔记按时间序合并为一篇结构化文档，key doc:{siteId}）
 */
export interface DocEntry {
  siteId: string;
  siteName: string;
  content: string;
  ts: number;
}

/** 分布式备份包（加分项：分布式备份与恢复）
 *  赛题要求覆盖「收藏、笔记、主题标签及知识图谱」，并完整迁移学习进度：
 *  收藏(favs 含自定义主题标签)、笔记、协同共建、知识文档、个人资料、学习进度、知识图谱快照 */
export interface KnowledgeGraphNode {
  siteId: string;
  title: string;
  tags: string[];
  percent: number;
}

export interface KnowledgeGraphSnapshot {
  tags: string[];
  nodes: KnowledgeGraphNode[];
  ts: number;
}

export interface BackupPackage {
  /** 备份结构版本，见 BackupCodec.BACKUP_SCHEMA_VERSION */
  schemaVersion?: number;
  ts: number;
  device: string;
  favs: FavEntry[];
  notes: NoteEntry[];
  coedits: CoEditEntry[];
  docs: DocEntry[];
  profile: ProfileEntry | null;
  progresses?: ProgressEntry[];
  graph?: KnowledgeGraphSnapshot;
}

/** KVStore 中学习进度条目的值结构 */
export interface ProgressEntry {
  siteId: string;
  percent: number;
  ts: number;
}

/** 个人资料（头像 emoji / 昵称 / 个性签名），随分布式库跨设备同步 */
export interface ProfileEntry {
  avatar: string;
  nickname: string;
  motto: string;
  ts: number;
}

/**
 * 用户数据分布式存储（赛题必做功能 2/3 正式版，由 P0 的 DistributedSync 演化）
 *
 * Key 设计（前缀分区，便于 getEntries 前缀查询）：
 *   fav:{kind}:{siteId}:{itemKey} -> FavEntry JSON（收藏；旧 fav:{siteId} 读作 kind=site）
 *   note:{noteId}         -> NoteEntry JSON（笔记，内嵌 ContentRef）
 *   progress:{siteId}     -> ProgressEntry JSON（学习进度）
 *   graph:snapshot        -> KnowledgeGraphSnapshot JSON（知识图谱快照）
 *   profile:local         -> ProfileEntry JSON（个人资料：头像/昵称/签名）
 *   coedit:{siteId}       -> CoEditEntry JSON（协同共建，多端共同编辑）
 *   backup:latest         -> BackupPackage JSON（分布式备份包）
 *   backup:{ts}           -> BackupPackage JSON（历史备份快照）
 *
 * 同步策略：autoSync 自动同步 + 手动 PUSH_PULL 兜底；冲突由 KVStore 版本机制
 * 按「最新时间戳写入」收敛（赛题要求的冲突处理策略）。
 * 同步面板数据源：on('syncComplete') 事件。
 */
export class UserStore {
  private kvManager: distributedKVStore.KVManager | null = null;
  private kvStore: distributedKVStore.DeviceKVStore | null = null;
  private deviceManager: distributedDeviceManager.DeviceManager | null = null;
  private ready: boolean = false;
  // 自动同步心跳（写入即触发为主，心跳为兜底，确保双端最终一致）
  private syncTimer: number = -1;
  // 同步进度示意动画定时器
  private progressTimer: number = -1;
  // 冲突记录数：远端写入与本地既有版本时间戳不一致时计数（已按最新时间戳收敛）
  conflictCount: number = 0;
  // 最近一次同步进度 0-100
  lastProgress: number = 0;
  // 本机最近一次「写入/读取」时的条目时间戳快照。
  // dataChange 时本地库已是远端新值，必须用这份快照对比才能检出冲突。
  private localTsCache: Map<string, number> = new Map();

  get isReady(): boolean {
    return this.ready;
  }

  /** 可用设备数量（同步面板展示「手机→平板」链路用） */
  deviceCount(): number {
    if (!this.deviceManager) {
      return 0;
    }
    try {
      return this.deviceManager.getAvailableDeviceListSync().length;
    } catch (e) {
      return 0;
    }
  }

  /** 可用设备名列表（同步面板展示对端设备） */
  deviceNames(): string[] {
    const names: string[] = [];
    if (!this.deviceManager) {
      return names;
    }
    try {
      this.deviceManager.getAvailableDeviceListSync()
        .forEach((d: distributedDeviceManager.DeviceBasicInfo) => {
          names.push(d.deviceName);
        });
    } catch (e) {
      // 设备列表不可用则返回空
    }
    return names;
  }

  /**
   * 自动同步（无返回值、不抛异常）：写入后调用 + 心跳兜底。
   * 赛题要求「自动同步」，因此不向用户暴露手动按钮，全部由本方法驱动。
   */
  triggerSync(): void {
    if (!this.kvStore || !this.deviceManager) {
      return;
    }
    let ids: string[] = [];
    try {
      this.deviceManager.getAvailableDeviceListSync()
        .forEach((d: distributedDeviceManager.DeviceBasicInfo) => {
          if (d.networkId !== undefined) {
            ids.push(d.networkId);
          }
        });
    } catch (e) {
      return;
    }
    if (ids.length === 0) {
      AppStorage.setOrCreate('lastSyncTs', 0);
      AppStorage.setOrCreate('syncProgress', 0);
      return;
    }
    this.animateSyncProgress();
    this.kvStore.sync(ids, distributedKVStore.SyncMode.PUSH_PULL, 0);
  }

  /**
   * 同步进度示意：从 12% 递增到 88%，等 syncComplete 置 100%。
   * 进度条用于「手机→平板」链路可视化；真实完成时刻以 syncComplete 为准。
   */
  private animateSyncProgress(): void {
    if (this.progressTimer >= 0) {
      clearInterval(this.progressTimer);
    }
    let p: number = 12;
    this.lastProgress = p;
    AppStorage.setOrCreate('syncProgress', p);
    this.progressTimer = setInterval(() => {
      if (p >= 88) {
        clearInterval(this.progressTimer);
        this.progressTimer = -1;
        return;
      }
      p = Math.min(88, p + 16);
      this.lastProgress = p;
      AppStorage.setOrCreate('syncProgress', p);
    }, 220);
  }

  /** 从 KVStore 值里取时间戳（用于冲突检测） */
  private parseTs(v: Object): number {
    if (typeof v === 'string') {
      try {
        const o = JSON.parse(v) as Record<string, Object>;
        const t = o['ts'];
        return typeof t === 'number' ? t : 0;
      } catch (e) {
        return 0;
      }
    }
    return 0;
  }

  /** 记录本机当前条目的 ts，供 dataChange 时做冲突对比 */
  private rememberTs(key: string, value: string | Object): void {
    const ts: number = this.parseTs(value as Object);
    if (ts > 0) {
      this.localTsCache.set(key, ts);
    }
  }

  private putAndCache(key: string, value: string): Promise<void> {
    const store = this.assertReady();
    this.rememberTs(key, value);
    return store.put(key, value);
  }

  /**
   * 冲突检测：用「本机上次写入/读取的 ts 快照」与远端写入的 ts 对比。
   * 若二者不同，说明两端曾对同一 key 并发编辑，KVStore 已按最新时间戳收敛；
   * 此处仅计数供同步面板展示「冲突记录数」。
   */
  private detectConflicts(data: distributedKVStore.ChangeNotification): void {
    if (!data.updateEntries) {
      return;
    }
    data.updateEntries.forEach((e: distributedKVStore.Entry) => {
      const remoteTs: number = this.parseTs(e.value.value as Object);
      if (remoteTs <= 0) {
        return;
      }
      const cached: number | undefined = this.localTsCache.get(e.key);
      if (cached !== undefined && cached > 0 && cached !== remoteTs) {
        this.conflictCount += 1;
        AppStorage.setOrCreate('conflictCount', this.conflictCount);
      }
      // 以远端最新 ts 刷新快照
      this.localTsCache.set(e.key, remoteTs);
    });
  }

  async init(context: common.UIAbilityContext,
    onRemoteChange: () => void,
    onSyncDone: (result: Array<[string, number]>) => void): Promise<string> {
    try {
      this.deviceManager = distributedDeviceManager.createDeviceManager(BUNDLE_NAME);
    } catch (e) {
      const err = e as BusinessError;
      logError('createDeviceManager failed', err);
    }
    const config: distributedKVStore.KVManagerConfig = {
      bundleName: BUNDLE_NAME,
      context: context
    };
    this.kvManager = distributedKVStore.createKVManager(config);
    const options: distributedKVStore.Options = {
      createIfMissing: true,
      encrypt: false,
      backup: false,
      autoSync: true,
      kvStoreType: distributedKVStore.KVStoreType.DEVICE_COLLABORATION,
      securityLevel: distributedKVStore.SecurityLevel.S1
    };
    this.kvStore = await this.kvManager.getKVStore<distributedKVStore.DeviceKVStore>(STORE_ID, options);
    this.kvStore.on('dataChange', distributedKVStore.SubscribeType.SUBSCRIBE_TYPE_REMOTE,
      (data: distributedKVStore.ChangeNotification) => {
        this.detectConflicts(data);
        onRemoteChange();
      });
    this.kvStore.on('syncComplete', (data: Array<[string, number]>) => {
      // 同步完成：进度置 100，记录时间戳，回传结果给同步面板
      if (this.progressTimer >= 0) {
        clearInterval(this.progressTimer);
        this.progressTimer = -1;
      }
      this.lastProgress = 100;
      AppStorage.setOrCreate('syncProgress', 100);
      AppStorage.setOrCreate('lastSyncTs', Date.now());
      onSyncDone(data);
      // 3 秒后回落到「待命」进度，避免进度条一直满格
      setTimeout(() => {
        this.lastProgress = 0;
        AppStorage.setOrCreate('syncProgress', 0);
      }, 3000);
    });
    this.ready = true;
    // 自动同步：写入即触发（见各写入方法）+ 15s 心跳兜底
    this.syncTimer = setInterval(() => {
      this.triggerSync();
    }, 15000);
    this.triggerSync();
    logInfo('UserStore ready');
    return '用户数据仓初始化完成';
  }

  private assertReady(): distributedKVStore.DeviceKVStore {
    if (!this.kvStore) {
      throw new Error('UserStore 未初始化');
    }
    return this.kvStore;
  }

  // ===== 收藏（内容条目级：site / relic / discovery / event / poem）=====
  private favKey(ref: ContentRef): string {
    return `fav:${contentKey(ref)}`;
  }

  private toFav(ref: ContentRef, tags: string[]): FavEntry {
    const fav: FavEntry = {
      id: contentKey(ref),
      ts: Date.now(),
      tags: tags
    };
    fav.kind = ref.kind;
    fav.siteId = ref.siteId;
    fav.itemKey = ref.itemKey;
    fav.title = ref.title;
    return fav;
  }

  /** 旧数据归一：fav:{siteId} 视为遗址级收藏；title 回填遗址名 */
  private normalizeFav(raw: FavEntry, fallbackKey: string): FavEntry {
    const hasKind: boolean = raw.kind !== undefined && raw.siteId !== undefined && raw.itemKey !== undefined;
    const tags: string[] = raw.tags !== undefined ? raw.tags : [];
    if (hasKind) {
      const fixed: FavEntry = {
        id: contentKey({
          kind: raw.kind as ContentKind,
          siteId: raw.siteId as string,
          itemKey: raw.itemKey as string,
          title: raw.title !== undefined ? raw.title : (raw.siteId as string)
        }),
        ts: raw.ts,
        tags: tags
      };
      fixed.kind = raw.kind;
      fixed.siteId = raw.siteId;
      fixed.itemKey = raw.itemKey;
      fixed.title = raw.title;
      return fixed;
    }
    let siteId: string = raw.siteId !== undefined ? raw.siteId : raw.id;
    if (fallbackKey.indexOf('fav:') === 0) {
      const rest: string = fallbackKey.substring(4);
      if (rest.indexOf(':') < 0 && rest.length > 0) {
        siteId = rest;
      }
    }
    let title: string = siteId;
    if (raw.title !== undefined && raw.title.length > 0 && raw.title !== raw.id) {
      title = raw.title;
    }
    const out: FavEntry = {
      id: `site:${siteId}:${siteId}`,
      ts: raw.ts,
      tags: tags
    };
    out.kind = 'site';
    out.siteId = siteId;
    out.itemKey = siteId;
    out.title = title;
    return out;
  }

  async addFav(ref: ContentRef, tags: string[]): Promise<void> {
    this.assertReady();
    const fav: FavEntry = this.toFav(ref, tags);
    await this.putAndCache(this.favKey(ref), JSON.stringify(fav));
    this.triggerSync();
    logInfo('addFav: ' + fav.id);
  }

  async removeFav(ref: ContentRef): Promise<void> {
    const store = this.assertReady();
    await store.delete(this.favKey(ref));
    // 兼容清理旧式 fav:{siteId}
    if (ref.kind === 'site') {
      await store.delete(`fav:${ref.siteId}`);
    }
    this.triggerSync();
    logInfo('removeFav: ' + contentKey(ref));
  }

  /** 读单个收藏（无则返回 null，用于详情页收藏态判断） */
  async getFav(ref: ContentRef): Promise<FavEntry | null> {
    const store = this.assertReady();
    const key: string = this.favKey(ref);
    try {
      const v = await store.get(key);
      if (typeof v === 'string') {
        this.rememberTs(key, v);
        return this.normalizeFav(JSON.parse(v) as FavEntry, key);
      }
      if (ref.kind === 'site') {
        const legacyKey: string = `fav:${ref.siteId}`;
        const legacy = await store.get(legacyKey);
        if (typeof legacy === 'string') {
          this.rememberTs(legacyKey, legacy);
          return this.normalizeFav(JSON.parse(legacy) as FavEntry, legacyKey);
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /** 全部收藏（前缀查询，含旧式 key 归一；按归一后 id 去重，逐条隔离解析） */
  async getAllFavs(): Promise<FavEntry[]> {
    const store = this.assertReady();
    const byId: Map<string, FavEntry> = new Map();
    try {
      const entries = await store.getEntries('fav:');
      entries.forEach((e: distributedKVStore.Entry) => {
        if (typeof e.value.value !== 'string') {
          return;
        }
        this.rememberTs(e.key, e.value.value as string);
        try {
          const f = this.normalizeFav(JSON.parse(e.value.value as string) as FavEntry, e.key);
          if (!byId.has(f.id) || e.key.indexOf(f.id) >= 0) {
            byId.set(f.id, f);
          }
        } catch (err) {
          logError('getAllFavs parse skip: ' + e.key, err as Error);
        }
      });
    } catch (e) {
      logError('getAllFavs failed', e as Error);
    }
    const out: FavEntry[] = [];
    byId.forEach((f: FavEntry) => {
      out.push(f);
    });
    return out;
  }

  // ===== 笔记（任意内容条目）=====
  async saveNote(ref: ContentRef, noteId: string, text: string, tag: string,
    evidence?: string[]): Promise<void> {
    this.assertReady();
    const note: NoteEntry = {
      id: noteId,
      siteId: ref.siteId,
      text: text,
      ts: Date.now(),
      tag: tag
    };
    note.kind = ref.kind;
    note.itemKey = ref.itemKey;
    note.title = ref.title;
    if (evidence !== undefined && evidence.length > 0) {
      const ev: string[] = [];
      evidence.forEach((k: string) => {
        if (k.length > 0 && ev.indexOf(k) < 0) {
          ev.push(k);
        }
      });
      note.evidence = ev;
    }
    await this.putAndCache(`note:${noteId}`, JSON.stringify(note));
    this.bumpNotesTick();
    this.triggerSync();
    logInfo('saveNote: ' + noteId);
  }

  async deleteNote(noteId: string): Promise<void> {
    const store = this.assertReady();
    await store.delete(`note:${noteId}`);
    this.bumpNotesTick();
    this.triggerSync();
  }

  /** 本地笔记增删后 bump，笔记页 @Watch 立刻刷新统计 */
  private bumpNotesTick(): void {
    const t = AppStorage.get<number>('notesTick');
    AppStorage.setOrCreate('notesTick', (t === undefined ? 0 : t) + 1);
  }

  /** 按遗址取笔记（详情页展示「本遗址的笔记」用） */
  async getNotesBySite(siteId: string): Promise<NoteEntry[]> {
    const all: NoteEntry[] = await this.getAllNotes();
    const out: NoteEntry[] = [];
    all.forEach((n: NoteEntry) => {
      if (n.siteId === siteId) {
        out.push(n);
      }
    });
    return out;
  }

  async getAllNotes(): Promise<NoteEntry[]> {
    const store = this.assertReady();
    const out: NoteEntry[] = [];
    try {
      const entries = await store.getEntries('note:');
      entries.forEach((e: distributedKVStore.Entry) => {
        if (typeof e.value.value === 'string') {
          this.rememberTs(e.key, e.value.value as string);
          out.push(JSON.parse(e.value.value as string) as NoteEntry);
        }
      });
    } catch (e) {
      logError('getAllNotes failed', e as Error);
    }
    return out;
  }

  // ===== 知识文档（多条笔记合并生成的结构化文档，随分布式库跨设备同步）=====
  async saveDoc(doc: DocEntry): Promise<void> {
    this.assertReady();
    await this.putAndCache(`doc:${doc.siteId}`, JSON.stringify(doc));
    this.triggerSync();
  }

  async deleteDoc(siteId: string): Promise<void> {
    const store = this.assertReady();
    await store.delete(`doc:${siteId}`);
    this.triggerSync();
  }

  async getAllDocs(): Promise<DocEntry[]> {
    const store = this.assertReady();
    const out: DocEntry[] = [];
    try {
      const entries = await store.getEntries('doc:');
      entries.forEach((e: distributedKVStore.Entry) => {
        if (typeof e.value.value === 'string') {
          this.rememberTs(e.key, e.value.value as string);
          out.push(JSON.parse(e.value.value as string) as DocEntry);
        }
      });
    } catch (e) {
      logError('getAllDocs failed', e as Error);
    }
    return out;
  }

  // ===== 本设备信息（协同编辑署名 / 备份来源标识）=====
  localDeviceName(): string {
    if (!this.deviceManager) {
      return '本机';
    }
    try {
      const n: string = this.deviceManager.getLocalDeviceName();
      return n !== undefined && n.length > 0 ? n : '本机';
    } catch (e) {
      return '本机';
    }
  }

  // ===== 协同共建（多端协同编辑）=====
  /**
   * 写入一个遗址的共建内容。多设备同时编辑时以 ts 最新者为准（KVStore 版本收敛），
   * editor 记录写入设备名，接收端可看到「这段内容是哪台设备写的」。
   */
  async saveCoEdit(siteId: string, siteName: string, text: string): Promise<void> {
    const store = this.assertReady();
    if (text.trim().length === 0) {
      await store.delete(`coedit:${siteId}`);
      this.triggerSync();
      return;
    }
    const entry: CoEditEntry = {
      siteId: siteId,
      siteName: siteName,
      text: text,
      editor: this.localDeviceName(),
      ts: Date.now()
    };
    await this.putAndCache(`coedit:${siteId}`, JSON.stringify(entry));
    this.triggerSync();
    logInfo('saveCoEdit: ' + siteId);
  }

  async getCoEdit(siteId: string): Promise<CoEditEntry | null> {
    const store = this.assertReady();
    try {
      const v = await store.get(`coedit:${siteId}`);
      if (typeof v === 'string') {
        this.rememberTs(`coedit:${siteId}`, v);
        return JSON.parse(v) as CoEditEntry;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  async getAllCoEdits(): Promise<CoEditEntry[]> {
    const store = this.assertReady();
    const out: CoEditEntry[] = [];
    try {
      const entries = await store.getEntries('coedit:');
      entries.forEach((e: distributedKVStore.Entry) => {
        if (typeof e.value.value === 'string') {
          this.rememberTs(e.key, e.value.value as string);
          out.push(JSON.parse(e.value.value as string) as CoEditEntry);
        }
      });
    } catch (e) {
      logError('getAllCoEdits failed', e as Error);
    }
    return out;
  }

  // ===== 知识图谱快照（主题标签 + 节点状态，供备份/恢复）=====
  async buildGraphSnapshot(favs: FavEntry[], progresses: ProgressEntry[]): Promise<KnowledgeGraphSnapshot> {
    const tagSet: string[] = [];
    const nodeMap: Map<string, KnowledgeGraphNode> = new Map();
    favs.forEach((f: FavEntry) => {
      f.tags.forEach((t: string) => {
        if (t.length > 0 && tagSet.indexOf(t) < 0) {
          tagSet.push(t);
        }
      });
      if (f.kind === 'site' || f.kind === undefined) {
        const sid: string = f.siteId !== undefined ? f.siteId : f.id;
        const prev = nodeMap.get(sid);
        const tags: string[] = [];
        f.tags.forEach((t: string) => {
          tags.push(t);
        });
        const label: string = f.title !== undefined ? f.title : sid;
        if (prev) {
          tags.forEach((t: string) => {
            if (prev.tags.indexOf(t) < 0) {
              prev.tags.push(t);
            }
          });
        } else {
          nodeMap.set(sid, {
            siteId: sid,
            title: label,
            tags: tags,
            percent: 0
          });
        }
      }
    });
    progresses.forEach((p: ProgressEntry) => {
      const prev = nodeMap.get(p.siteId);
      if (prev) {
        prev.percent = p.percent;
      } else {
        nodeMap.set(p.siteId, {
          siteId: p.siteId,
          title: p.siteId,
          tags: [],
          percent: p.percent
        });
      }
    });
    const nodes: KnowledgeGraphNode[] = [];
    nodeMap.forEach((n: KnowledgeGraphNode) => {
      nodes.push(n);
    });
    return { tags: tagSet, nodes: nodes, ts: Date.now() };
  }

  async saveGraphSnapshot(graph: KnowledgeGraphSnapshot): Promise<void> {
    this.assertReady();
    await this.putAndCache('graph:snapshot', JSON.stringify(graph));
    this.triggerSync();
  }

  async getGraphSnapshot(): Promise<KnowledgeGraphSnapshot | null> {
    const store = this.assertReady();
    try {
      const v = await store.get('graph:snapshot');
      if (typeof v === 'string') {
        this.rememberTs('graph:snapshot', v);
        return JSON.parse(v) as KnowledgeGraphSnapshot;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ===== 分布式备份与恢复 =====
  /**
   * 把本机全部档案数据打包写入分布式数据库（backup:latest + backup:{ts} 快照）。
   * 写入后由 autoSync 自动扩散到同账号设备，另一台设备点「恢复」即可一键迁移。
   * 覆盖：收藏、笔记、共建、文档、资料、学习进度、知识图谱快照。
   */
  async backupAll(): Promise<string> {
    const store = this.assertReady();
    const profile: ProfileEntry | null = await this.getProfile();
    const favs: FavEntry[] = await this.getAllFavs();
    const notes: NoteEntry[] = await this.getAllNotes();
    const progresses: ProgressEntry[] = await this.getAllProgress();
    const graph: KnowledgeGraphSnapshot = await this.buildGraphSnapshot(favs, progresses);
    const pkg: BackupPackage = {
      schemaVersion: BACKUP_SCHEMA_VERSION,
      ts: Date.now(),
      device: this.localDeviceName(),
      favs: favs,
      notes: notes,
      coedits: await this.getAllCoEdits(),
      docs: await this.getAllDocs(),
      profile: profile,
      progresses: progresses,
      graph: graph
    };
    const json: string = JSON.stringify(pkg);
    await this.putAndCache('backup:latest', json);
    await this.putAndCache(`backup:${pkg.ts}`, json);
    await this.saveGraphSnapshot(graph);
    this.triggerSync();
    const total: number = favs.length + notes.length + pkg.coedits.length + pkg.docs.length
      + progresses.length;
    logInfo(`backupAll done, ${total} records`);
    return `已备份 ${total} 条（收藏 ${favs.length} / 笔记 ${notes.length} / 共建 ${pkg.coedits.length} / 文档 ${pkg.docs.length} / 进度 ${progresses.length} / 图谱节点 ${graph.nodes.length}）`;
  }

  /** 读取最近一次备份包信息（不写入任何数据，用于界面展示） */
  async getBackupInfo(): Promise<BackupPackage | null> {
    const store = this.assertReady();
    try {
      const v = await store.get('backup:latest');
      if (typeof v === 'string') {
        this.rememberTs('backup:latest', v);
        return JSON.parse(v) as BackupPackage;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /**
   * 从最近备份包恢复到本机。逐条 put 回 KVStore，
   * 恢复后这些记录会被 autoSync 重新同步，实现「换机不丢档案」。
   * 兼容旧包（无 progresses / graph）。
   */
  async restoreLatest(): Promise<string> {
    const store = this.assertReady();
    const pkg: BackupPackage | null = await this.getBackupInfo();
    if (!pkg) {
      return '未找到可恢复的备份';
    }
    const docs: DocEntry[] = pkg.docs !== undefined ? pkg.docs : [];
    const progresses: ProgressEntry[] = pkg.progresses !== undefined ? pkg.progresses : [];
    const favs: FavEntry[] = pkg.favs !== undefined ? pkg.favs : [];
    const notes: NoteEntry[] = pkg.notes !== undefined ? pkg.notes : [];
    const coedits: CoEditEntry[] = pkg.coedits !== undefined ? pkg.coedits : [];
    let n: number = 0;
    const normFavs: FavEntry[] = [];
    for (let i = 0; i < favs.length; i++) {
      const f = this.normalizeFav(favs[i], `fav:${favs[i].id}`);
      normFavs.push(f);
      await this.putAndCache(`fav:${f.id}`, JSON.stringify(f));
      n++;
    }
    for (let i = 0; i < notes.length; i++) {
      await this.putAndCache(`note:${notes[i].id}`, JSON.stringify(notes[i]));
      n++;
    }
    for (let i = 0; i < coedits.length; i++) {
      await this.putAndCache(`coedit:${coedits[i].siteId}`, JSON.stringify(coedits[i]));
      n++;
    }
    for (let i = 0; i < docs.length; i++) {
      await this.putAndCache(`doc:${docs[i].siteId}`, JSON.stringify(docs[i]));
      n++;
    }
    for (let i = 0; i < progresses.length; i++) {
      await this.putAndCache(`progress:${progresses[i].siteId}`, JSON.stringify(progresses[i]));
      n++;
    }
    if (pkg.profile) {
      await this.putAndCache('profile:local', JSON.stringify(pkg.profile));
      n++;
    }
    if (pkg.graph) {
      await this.saveGraphSnapshot(pkg.graph);
      n++;
    } else {
      const g = await this.buildGraphSnapshot(normFavs, progresses);
      await this.saveGraphSnapshot(g);
      n++;
    }
    logInfo(`restoreLatest done, ${n} records from ${pkg.device}`);
    return `已从 ${pkg.device} 的备份恢复 ${n} 条记录`;
  }

  // ===== 学习进度（赛题必做功能 3 明确要求随收藏/笔记一同多设备同步）=====
  /** 记录某遗址的学习进度（percent 0-100），多设备同步 */
  async saveProgress(siteId: string, percent: number): Promise<void> {
    const store = this.assertReady();
    const p: ProgressEntry = {
      siteId: siteId,
      percent: percent,
      ts: Date.now()
    };
    await this.putAndCache(`progress:${siteId}`, JSON.stringify(p));
    this.triggerSync();
  }

  async getProgress(siteId: string): Promise<number> {
    const store = this.assertReady();
    try {
      const v = await store.get(`progress:${siteId}`);
      if (typeof v === 'string') {
        this.rememberTs(`progress:${siteId}`, v);
        const p: ProgressEntry = JSON.parse(v) as ProgressEntry;
        return p.percent;
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  /** 已完成（已读）的遗址数量 */
  async getLearnedCount(): Promise<number> {
    const store = this.assertReady();
    let n: number = 0;
    try {
      const entries = await store.getEntries('progress:');
      entries.forEach((e: distributedKVStore.Entry) => {
        if (typeof e.value.value === 'string') {
          this.rememberTs(e.key, e.value.value as string);
          const p: ProgressEntry = JSON.parse(e.value.value as string) as ProgressEntry;
          if (p.percent >= 100) {
            n += 1;
          }
        }
      });
    } catch (e) {
      logError('getLearnedCount failed', e as Error);
    }
    return n;
  }

  /** 全部学习进度（供推荐算法使用用户行为） */
  async getAllProgress(): Promise<ProgressEntry[]> {
    const store = this.assertReady();
    const out: ProgressEntry[] = [];
    try {
      const entries = await store.getEntries('progress:');
      entries.forEach((e: distributedKVStore.Entry) => {
        if (typeof e.value.value === 'string') {
          this.rememberTs(e.key, e.value.value as string);
          try {
            out.push(JSON.parse(e.value.value as string) as ProgressEntry);
          } catch (err) {
            logError('getAllProgress parse skip: ' + e.key, err as Error);
          }
        }
      });
    } catch (e) {
      logError('getAllProgress failed', e as Error);
    }
    return out;
  }

  // ===== 个人资料（头像/昵称/签名，随分布式库跨设备同步）=====
  async saveProfile(avatar: string, nickname: string, motto: string): Promise<void> {
    const store = this.assertReady();
    const p: ProfileEntry = { avatar: avatar, nickname: nickname, motto: motto, ts: Date.now() };
    await this.putAndCache('profile:local', JSON.stringify(p));
    this.triggerSync();
  }

  async getProfile(): Promise<ProfileEntry | null> {
    const store = this.assertReady();
    try {
      const v = await store.get('profile:local');
      if (typeof v === 'string') {
        this.rememberTs('profile:local', v);
        return JSON.parse(v) as ProfileEntry;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ===== 同步 =====
  /** 手动同步兜底（autoSync 已开，此按钮用于演示时的确定性触发） */
  async manualSync(): Promise<string> {
    const store = this.assertReady();
    if (!this.deviceManager) {
      throw new Error('DeviceManager 不可用');
    }
    const devices: distributedDeviceManager.DeviceBasicInfo[] = this.deviceManager.getAvailableDeviceListSync();
    const ids: string[] = [];
    const names: string[] = [];
    devices.forEach((d: distributedDeviceManager.DeviceBasicInfo) => {
      if (d.networkId !== undefined) {
        ids.push(d.networkId);
        names.push(d.deviceName);
      }
    });
    if (ids.length === 0) {
      return '未发现可用设备';
    }
    store.sync(ids, distributedKVStore.SyncMode.PUSH_PULL, 0);
    this.lastSyncTs = Date.now();
    AppStorage.setOrCreate('lastSyncTs', this.lastSyncTs);
    return `已向 ${names.join(', ')} 发起同步`;
  }

  lastSyncTs: number = 0;

  destroy(): void {
    if (this.kvStore) {
      this.kvStore.off('dataChange');
      this.kvStore.off('syncComplete');
    }
    if (this.syncTimer >= 0) {
      clearInterval(this.syncTimer);
      this.syncTimer = -1;
    }
    if (this.progressTimer >= 0) {
      clearInterval(this.progressTimer);
      this.progressTimer = -1;
    }
    this.ready = false;
  }
}

/** 全局单例：所有页面共享同一 KVStore 连接（避免重复 init 冲突） */
export const userStore: UserStore = new UserStore();
