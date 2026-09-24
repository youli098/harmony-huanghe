import { UIAbility, AbilityConstant, Want, abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

const TAG: string = 'HuangHeMemory';

interface PermissionGrantResult {
  permissions: string[];
  authResults: number[];
}

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(0x0000, TAG, '%{public}s', 'EntryAbility onCreate');
  }

  onDestroy(): void {
    hilog.info(0x0000, TAG, '%{public}s', 'EntryAbility onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(0x0000, TAG, '%{public}s', 'EntryAbility onWindowStageCreate');
    // user_grant：DISTRIBUTED_DATASYNC 必须运行时申请，否则分布式同步不可用
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const permissions: Permissions[] = ['ohos.permission.DISTRIBUTED_DATASYNC'];
      atManager.requestPermissionsFromUser(this.context, permissions)
        .then((result: PermissionGrantResult) => {
          hilog.info(0x0000, TAG, 'requestPermissions authResults: %{public}s',
            JSON.stringify(result.authResults));
        })
        .catch((err: BusinessError) => {
          hilog.error(0x0000, TAG, 'requestPermissions failed: %{public}d', err.code);
        });
    } catch (e) {
      hilog.error(0x0000, TAG, '%{public}s', 'requestPermissions throw');
    }
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(0x0000, TAG, 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(0x0000, TAG, '%{public}s', 'loadContent pages/Index success');
    });
  }

  onWindowStageDestroy(): void {
  }

  onForeground(): void {
  }

  onBackground(): void {
  }
}