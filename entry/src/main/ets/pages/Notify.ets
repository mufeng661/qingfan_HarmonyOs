import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { AppState } from '../model/AppState';
import { themeOf, ThemeDef } from '../model/Types';
import { NotifyService, NOTIFY_ERR_DISABLED, NOTIFY_ERR_NO_PERMISSION } from '../service/NotifyService';

// 通知设置：所有开关都落到 AppState.notify 并持久化（Store → qf_notify），
// 由 NotifyService 在「专注完成」时真正消费；免打扰时段见 AppState.inQuietHours()。
@Entry
@Component
struct Notify {
  @State daily: boolean = true;
  @State focusDone: boolean = true;
  @State liveView: boolean = true;
  @State breakReminder: boolean = true;
  @State sound: boolean = true;
  @State quietStart: string = '22:00';
  @State quietEnd: string = '08:00';
  @State sysEnabled: boolean = true;
  private t: ThemeDef = themeOf(AppState.instance.themeKey);

  aboutToAppear(): void {
    this.syncFromState();
  }

  onPageShow(): void {
    // 从系统设置页返回时刷新授权状态
    this.sysEnabled = NotifyService.systemEnabled();
  }

  private syncFromState(): void {
    const n = AppState.instance.notify;
    this.daily = n.dailyCheckIn;
    this.focusDone = n.focusDone;
    this.liveView = n.liveView;
    this.breakReminder = n.breakReminder;
    this.sound = n.sound;
    this.quietStart = n.quietStart;
    this.quietEnd = n.quietEnd;
    this.sysEnabled = NotifyService.systemEnabled();
  }

  private ctx(): common.UIAbilityContext {
    return getContext(this) as common.UIAbilityContext;
  }

  // 打开开关时才申请系统授权，已授权则直接返回
  private ensurePermission(): void {
    if (NotifyService.systemEnabled()) {
      this.sysEnabled = true;
      return;
    }
    NotifyService.requestPermission(this.ctx()).then((ok: boolean) => {
      this.sysEnabled = ok;
      promptAction.showToast({
        message: ok ? '已开启通知权限' : '未开启通知权限，可在系统「设置 > 通知」里打开',
        duration: 2000
      });
    });
  }

  // 立刻发一条测试通知：不用等 25 分钟也能确认通知链路是否正常
  private sendTest(): void {
    NotifyService.publishTest().then((ok: boolean) => {
      if (ok) {
        promptAction.showToast({ message: '已发送测试通知，请下拉通知栏查看', duration: 2500 });
        return;
      }
      const code = NotifyService.lastErrorCode;
      if (code === NOTIFY_ERR_DISABLED || code === NOTIFY_ERR_NO_PERMISSION) {
        this.grantOrSettings();
      } else {
        promptAction.showToast({ message: '发送失败（错误码 ' + code + '）', duration: 2500 });
      }
    });
  }

  private grantOrSettings(): void {
    NotifyService.grantOrSettings(this.ctx()).then((ok: boolean) => {
      this.sysEnabled = ok;
    });
  }

  // 'HH:mm' → Date（仅取时/分，日期用今天）
  private parseTime(v: string): Date {
    const parts = v.split(':');
    const h = parts.length > 0 ? parseInt(parts[0], 10) : 22;
    const m = parts.length > 1 ? parseInt(parts[1], 10) : 0;
    const d = new Date();
    d.setHours(Number.isFinite(h) ? h : 22, Number.isFinite(m) ? m : 0, 0, 0);
    return d;
  }

  private pad2(n: number): string {
    return n < 10 ? '0' + n.toString() : n.toString();
  }

  // 免打扰时段选择：点「开始/结束时间」弹出系统时间选择器
  private pickTime(start: boolean): void {
    const current = start ? this.quietStart : this.quietEnd;
    TimePickerDialog.show({
      selected: this.parseTime(current),
      useMilitaryTime: true,
      onAccept: (value: TimePickerResult) => {
        const text = this.pad2(value.hour) + ':' + this.pad2(value.minute);
        if (start) {
          this.quietStart = text;
        } else {
          this.quietEnd = text;
        }
        this.commit();
        promptAction.showToast({
          message: (start ? '免打扰开始 ' : '免打扰结束 ') + text,
          duration: 1500
        });
      }
    });
  }

  private commit(): void {
    const n = AppState.instance.notify;
    n.dailyCheckIn = this.daily;
    n.focusDone = this.focusDone;
    n.liveView = this.liveView;
    n.breakReminder = this.breakReminder;
    n.sound = this.sound;
    n.quietStart = this.quietStart;
    n.quietEnd = this.quietEnd;
    AppState.saveNotify();
  }

  build() {
    Column() {
      Row() {
        Text('‹').fontSize(28).fontColor(this.t.ink)
          .padding({ left: 8, right: 8 })
          .onClick(() => { router.back(); })
        Text('通知设置').fontSize(18).fontWeight(FontWeight.Bold).fontColor(this.t.ink)
          .layoutWeight(1).textAlign(TextAlign.Center)
        Text(' ').fontSize(18).padding({ left: 8, right: 8 })
      }
      .width('100%')
      .padding({ top: 44, bottom: 16, left: 12, right: 12 })

      Scroll() {
        Column() {
          this.sectionTitle('专注提醒')
          this.toggleRow('每日打卡提醒', '每天 21:00 提示签到', this.daily, (v) => {
            this.daily = v;
            this.commit();
          })
          Divider().color(this.t.line)
          this.toggleRow('专注结束提醒', '完成番茄后推送到通知栏', this.focusDone, (v) => {
            this.focusDone = v;
            this.commit();
            if (v) {
              this.ensurePermission();
            }
          })
          Divider().color(this.t.line)
          this.toggleRow('专注中实况窗', '状态栏胶囊 + 通知栏倒计时（灵动岛）', this.liveView, (v) => {
            this.liveView = v;
            this.commit();
            if (v) {
              this.ensurePermission();
            } else {
              NotifyService.cancelFocusLiveView();
            }
          })
          Divider().color(this.t.line)
          this.toggleRow('久坐/打断提醒', '45 分钟提示休息', this.breakReminder, (v) => {
            this.breakReminder = v;
            this.commit();
          })

          this.sectionTitle('通知偏好')
          this.toggleRow('声音', '通知声音提示', this.sound, (v) => {
            this.sound = v;
            this.commit();
          })
          this.statusRow('系统通知权限', this.sysEnabled ? '已开启' : '去开启', () => {
            if (this.sysEnabled) return;
            this.grantOrSettings();
          })
          Divider().color(this.t.line)
          this.statusRow('发送测试通知', '点此立即验证', () => {
            this.sendTest();
          })

          this.sectionTitle('免打扰')
          this.timeRow('开始时间', this.quietStart, () => { this.pickTime(true); })
          Divider().color(this.t.line)
          this.timeRow('结束时间', this.quietEnd, () => { this.pickTime(false); })

          Text('免打扰时段内不推送专注完成通知；青番会智能避开你的高效区间，避免打扰专注。')
            .fontSize(12).fontColor(this.t.ink3).margin({ top: 16 })
            .width('100%')
        }
        .padding({ left: 16, right: 16 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.t.bg)
  }

  @Builder
  sectionTitle(t: string) {
    Text(t)
      .fontSize(13)
      .fontColor(this.t.ink2)
      .width('100%')
      .margin({ top: 16, bottom: 6 })
  }

  @Builder
  toggleRow(label: string, hint: string, value: boolean, onChange: (v: boolean) => void) {
    Row() {
      Column() {
        Text(label).fontSize(15).fontColor(this.t.ink)
        Text(hint).fontSize(12).fontColor(this.t.ink3).margin({ top: 2 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      Toggle({ type: ToggleType.Switch, isOn: value })
        .selectedColor(this.t.leaf)
        .onChange((v: boolean) => { onChange(v); })
    }
    .width('100%')
    .padding({ top: 14, bottom: 14 })
    .backgroundColor(this.t.surface)
  }

  @Builder
  statusRow(label: string, value: string, onTap: () => void) {
    Row() {
      Text(label).fontSize(15).fontColor(this.t.ink).layoutWeight(1)
      Text(value).fontSize(15).fontColor(this.sysEnabled ? this.t.leafDeep : this.t.tomato)
      Text('›').fontSize(18).fontColor(this.t.ink3).margin({ left: 6 })
    }
    .width('100%')
    .padding({ top: 14, bottom: 14 })
    .backgroundColor(this.t.surface)
    .onClick(() => { onTap(); })
  }

  @Builder
  timeRow(label: string, value: string, onTap: () => void) {
    Row() {
      Text(label).fontSize(15).fontColor(this.t.ink).layoutWeight(1)
      Text(value).fontSize(15).fontColor(this.t.leaf)
      Text('›').fontSize(18).fontColor(this.t.ink3).margin({ left: 6 })
    }
    .width('100%')
    .padding({ top: 14, bottom: 14 })
    .backgroundColor(this.t.surface)
    .onClick(() => { onTap(); })
  }
}
