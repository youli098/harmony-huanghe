import { hilog } from '@kit.PerformanceAnalysisKit';
import { BackupExtensionAbility, BundleVersion, fileIo as fs } from '@kit.CoreFileKit';
import { distributedKVStore } from '@kit.ArkData';

const DOMAIN = 0x0000;
const BUNDLE_NAME: string = 'cn.huanghe.memory';
const STORE_ID: string = 'user_data_store';
const SNAP_FILE: string = 'kv_snapshot.json';

/** 系统备份快照条目（全量键值） */
interface KVSnapshotItem {
  key: string;
  value: string;
}

/**
 * 系统级备份扩展（onBackup/onRestore 真实现）。
 * 与应用内「分布式备份与恢复」(backupAll/restoreLatest) 互补：
 * 这里负责系统备份通道，把分布式库全量键值导出为快照文件随系统归档带走，
 * 恢复时回灌分布式库，再由 autoSync / 应用内恢复链路完成多端扩散。
 */
export default class EntryBackupAbility extends BackupExtensionAbility {
  /** 打开与应用同款的分布式库（同 STORE_ID 才能读到应用写入的数据） */
  private async openStore(): Promise<distributedKVStore.DeviceKVStore | null> {
    try {
      const config: distributedKVStore.KVManagerConfig = {
        bundleName: BUNDLE_NAME,
        context: this.context
      };
      const manager = distributedKVStore.createKVManager(config);
      const options: distributedKVStore.Options = {
        createIfMissing: true,
        encrypt: false,
        backup: false,
        autoSync: false,
        kvStoreType: distributedKVStore.KVStoreType.DEVICE_COLLABORATION,
        securityLevel: distributedKVStore.SecurityLevel.S1
      };
      return await manager.getKVStore<distributedKVStore.DeviceKVStore>(STORE_ID, options);
    } catch (e) {
      hilog.error(DOMAIN, 'BackupExt', 'openStore failed');
      return null;
    }
  }

  /** 系统备份：分布式库全量键值 -> backupDir/kv_snapshot.json */
  async onBackup() {
    const store = await this.openStore();
    if (store === null) {
      return;
    }
    const entries = await store.getEntries('');
    const dump: KVSnapshotItem[] = [];
    entries.forEach((e: distributedKVStore.Entry) => {
      const raw = e.value.value;
      dump.push({ key: e.key, value: typeof raw === 'string' ? raw : JSON.stringify(raw) });
    });
    const path = `${this.context.backupDir}/${SNAP_FILE}`;
    const file = fs.openSync(path, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
    fs.writeSync(file.fd, JSON.stringify(dump));
    fs.closeSync(file);
    hilog.info(DOMAIN, 'BackupExt', 'onBackup ok, %{public}d entries', dump.length);
  }

  /** 系统恢复：backupDir/kv_snapshot.json -> 分布式库（幂等 put） */
  async onRestore(bundleVersion: BundleVersion) {
    const store = await this.openStore();
    if (store === null) {
      return;
    }
    const path = `${this.context.backupDir}/${SNAP_FILE}`;
    try {
      const text = fs.readTextSync(path);
      const dump = JSON.parse(text) as KVSnapshotItem[];
      for (let i = 0; i < dump.length; i++) {
        await store.put(dump[i].key, dump[i].value);
      }
      hilog.info(DOMAIN, 'BackupExt', 'onRestore ok, %{public}d entries', dump.length);
    } catch (e) {
      hilog.error(DOMAIN, 'BackupExt', 'onRestore: snapshot missing or parse failed');
    }
  }
}
