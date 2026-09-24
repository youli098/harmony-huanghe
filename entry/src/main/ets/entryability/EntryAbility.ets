import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';

const TAG: string = 'HuangHeMemory';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    // 为什么用 hilog 而不是 console：hilog 在 DevEco Log 面板可按 TAG 过滤，双端调试时区分设备
    hilog.info(0x0000, TAG, '%{public}s', 'EntryAbility onCreate');
  }

  onDestroy(): void {
    hilog.info(0x0000, TAG, '%{public}s', 'EntryAbility onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(0x0000, TAG, '%{public}s', 'EntryAbility onWindowStageCreate');
    // user_grant：DISTRIBUTED_DATASYNC 必须运行时申请，否则分布式同步不可用
    try {
      this.context.requestPermissionsFromUser(
        ['ohos.permission.DISTRIBUTED_DATASYNC'],
        0x1001
      ).then((data) => {
        hilog.info(0x0000, TAG, 'requestPermissions result: %{public}s', JSON.stringify(data));
      }).catch((err: Error) => {
        hilog.error(0x0000, TAG, 'requestPermissions failed: %{public}s', JSON.stringify(err));
      });
    } catch (e) {
      hilog.error(0x0000, TAG, 'requestPermissions throw');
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
