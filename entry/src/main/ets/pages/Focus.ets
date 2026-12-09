import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { AppState } from '../model/AppState';
import { themeOf, BACKGROUNDS, WHITE_NOISES, DURATIONS, INTERRUPT_REASONS, TaskItem, FocusRecord, BgOption, NoiseOption, gainExp } from '../model/Types';
import { Store, formatMMSS, genId, todayKey } from '../model/Store';
import { CloudRoomService, Room, RoomMember } from '../service/CloudRoomService';
import { NotifyService, NOTIFY_ERR_DISABLED, NOTIFY_ERR_NO_PERMISSION } from '../service/NotifyService';
import { FocusSession, FocusSessionStore, emptyFocusSession, elapsedOf, remainingOf } from '../model/FocusSession';
import { CompletePending, CompletePendingStore } from '../model/CompletePending';
import { ScreenState } from '../service/ScreenState';
import { media } from '@kit.MediaKit';

interface RankMemberView {
  userId: string;
  name: string;
  role: string;
  joinedAt: number;
  isMe: boolean;
  minutes: number;
}

@Entry
@Component
struct Focus {
  @State taskId: string = '';
  @State roomId: string = '';
  @State roomName: string = '';
  @State durationSec: number = 25 * 60;
  @State remainingSec: number = 25 * 60;
  @State running: boolean = false;
  @State bgKey: string = 'sky';
  @State noiseKey: string = 'mute';
  @State showQuit: boolean = false;
  @State quitReason: string = '临时有事';
  @State showRank: boolean = false;
  @State rankMembers: RankMemberView[] = [];
  @State rankLoading: boolean = false;
  @State isOwner: boolean = false;
  @State showKick: boolean = false;
  @State kickId: string = '';
  @State kickName: string = '';
  @State showContinue: boolean = false;
  // 任务模式完成：先在专注页弹完成卡，点「完成」才去成果页，不再一结束后自动跳走
  @State showDone: boolean = false;
  private doneDurationMin: number = 0;
  private doneAwaySec: number = 0;
  @State ringTick: number = 0;
  @State startTs: number = 0;
  @State elapsedSec: number = 0;
  // 离开青番（锁屏/桌面/其它应用）后的提醒
  @State showAway: boolean = false;
  @State awayMinutes: number = 0;
  // 到点时「后台占比过高」的确认弹窗：不自动把「挂着计时器刷别的」算成一个番茄
  @State showFinishCheck: boolean = false;
  @State checkAwayMin: number = 0;
  // 从首页点了另一个任务/房间进来，但上一段专注还没结束：先让用户选
  @State showSwitch: boolean = false;
  @State switchTitle: string = '';
  @State switchLeftMin: number = 0;
  private pendingSession: FocusSession = emptyFocusSession();
  // 结算/主动退出后放行返回，避免 onBackPress 把「退出」又拦一次
  private allowBack: boolean = false;
  // 已经走过 finishFocus（写盘 + 清会话）：销毁页面时不要再把会话写回去
  private settled: boolean = false;
  private timerId: number = -1;
  private hiddenAt: number = 0;
  private awaySec: number = 0;
  private awayAt: number = 0;
  // 后台且亮屏的区间起点；熄屏时归零，这段不计入离开
  private bgScreenOnAt: number = 0;
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  // 白噪音播放器（目前仅雨声有素材；前台播放，切后台暂停）
  private noisePlayer: media.AVPlayer | null = null;
  private noiseCreating: Promise<media.AVPlayer | null> | null = null;
  private noiseSource: string = '';
  private noisePlaying: boolean = false;
  private noiseWantPlay: boolean = false;

  aboutToAppear() {
    const params = router.getParams() as Record<string, Object>;
    if (params && params['roomId']) {
      this.roomId = params['roomId'] as string;
      this.roomName = (params['roomName'] ?? '自习室') as string;
      this.durationSec = 25 * 60;
      this.remainingSec = this.durationSec;
    } else if (params && params['taskId']) {
      this.taskId = params['taskId'] as string;
      const t = AppState.instance.tasks.find(x => x.id === this.taskId);
      if (t) {
        this.durationSec = t.durationMin * 60;
        this.remainingSec = this.durationSec;
        this.bgKey = t.bgSeed;
      }
    }
    // 有未结束的会话（退桌面回来 / 从别的页面回来 / 冷启动）就接着算
    this.restoreSession();
    // 监听屏幕亮灭：熄屏专注不算「离开青番」
    ScreenState.listener = (on: boolean) => { this.onScreenChanged(on); };
    ScreenState.start();
  }

  aboutToDisappear() {
    // 页面被销毁（返回键）不再丢弃计时：会话已落盘，通知栏倒计时由系统走时
    this.releaseNoise();
    this.detachTimer();
    ScreenState.listener = null;
    ScreenState.stop();
    // 只要专注已经开始过（含暂停）就保留会话：页面被系统回收时，
    // 重进还能看到「完成待确认 / 已暂停」，而不是凭空消失。
    // 已结算（settled）必须清掉，否则下次进 App 会把刚结完的番茄再问一遍。
    if (!this.settled && (this.running || this.elapsedSec > 0)) {
      this.persistSession();
    } else {
      FocusSessionStore.clear();
      NotifyService.cancelFocusLiveView();
    }
  }

  // 切到后台 / 回到前台：onPageHide / onPageShow 与 UIAbility 前后台同步
  onPageHide() {
    this.pauseNoise();
    this.hiddenAt = Date.now();
    if (this.running) {
      // 只有「后台 + 亮屏」才算离开；熄屏时 awayAt 保持 0
      this.awayAt = ScreenState.on ? this.hiddenAt : 0;
      this.bgScreenOnAt = this.awayAt;
      this.persistSession();
    }
  }

  onPageShow() {
    if (this.running && this.hasNoiseSound()) {
      this.playNoise().catch((e: Object) => {});
    }
    if (this.hiddenAt <= 0) return;
    const now = Date.now();
    if (this.bgScreenOnAt > 0) {
      this.awaySec += Math.max(0, Math.floor((now - this.bgScreenOnAt) / 1000));
    }
    const away = this.awaySec;
    this.bgScreenOnAt = 0;
    this.awayAt = 0;
    this.hiddenAt = 0;
    if (!this.running) return;
    // 定时器在后台可能被冻结，回前台先按真实时间追平
    this.syncClock();
    // 追平后已经到点的话 finishFocus 已经结算并清掉会话，这里不要再写回去
    if (!this.running || this.remainingSec <= 0) return;
    if (away >= 60 && !this.showAway) {
      this.awayMinutes = Math.max(1, Math.round(away / 60));
      this.showAway = true;
    }
    this.persistSession();
  }

  // 返回键 / 侧滑返回：只要专注已经开始，就先确认再离开。
  // 之前这里直接销毁页面，用户以为「返回 = 退出专注」，实际上计时还在后台跑。
  onBackPress(): boolean {
    if (this.allowBack) return false;
    // 完成卡上按返回键 = 点「完成」，别让人从完成状态直接掉回首页
    if (this.showDone) {
      this.goComplete();
      return true;
    }
    // 换任务确认没有「取消」按钮，返回键等同于「保留原专注」，别把人卡在页面里
    if (this.showSwitch) {
      this.keepPendingSession();
      return true;
    }
    // 已经有弹窗在处理，返回键只负责吞掉，不叠第二层
    if (this.showQuit || this.showFinishCheck || this.showAway) return true;
    if (this.running || this.elapsedSec > 0) {
      this.showQuit = true;
      return true;
    }
    return false;
  }

  // 屏幕亮灭回调：把「后台亮屏」的区间计入离开，熄屏区间直接丢弃
  onScreenChanged(on: boolean) {
    if (this.hiddenAt <= 0) return;
    const now = Date.now();
    if (!on) {
      if (this.bgScreenOnAt > 0) {
        this.awaySec += Math.max(0, Math.floor((now - this.bgScreenOnAt) / 1000));
      }
      this.bgScreenOnAt = 0;
      this.awayAt = 0;
    } else {
      this.bgScreenOnAt = now;
      this.awayAt = now;
    }
    this.persistSession();
  }

  task(): TaskItem | undefined {
    return AppState.instance.tasks.find(x => x.id === this.taskId);
  }

  title(): string {
    if (this.roomId.length > 0) {
      return this.roomName;
    }
    return this.task()?.title ?? '专注中';
  }

  private ctx(): common.UIAbilityContext {
    return getContext(this) as common.UIAbilityContext;
  }

  isDark(): boolean {
    return this.bgKey === 'sky' || this.bgKey === 'dusk';
  }

  ink(): string {
    return this.isDark() ? '#FFFFFF' : '#3A3328';
  }

  dim(): string {
    return this.isDark() ? 'rgba(255,255,255,0.7)' : 'rgba(58,51,40,0.72)';
  }

  ringColor(): string {
    return this.isDark() ? '#FFFFFF' : '#4C7A3E';
  }

  ringTrack(): string {
    return this.isDark() ? 'rgba(255,255,255,0.22)' : 'rgba(58,51,40,0.16)';
  }

  panelBg(): string {
    return this.isDark() ? 'rgba(255,255,255,0.22)' : 'rgba(255,255,255,0.55)';
  }

  panelBgActive(): string {
    return this.isDark() ? 'rgba(255,255,255,0.28)' : 'rgba(255,255,255,0.85)';
  }

  accentInk(): string {
    return this.isDark() ? themeOf(AppState.instance.themeKey).leafDeep : themeOf(AppState.instance.themeKey).tomato;
  }

  statusText(): string {
    if (this.running) return '专注进行中';
    if (this.elapsedSec > 0) return '已暂停';
    return '准备开始';
  }

  curPomodoro(): number {
    const k = todayKey();
    return (AppState.instance.stats[k]?.pomodoroCount ?? 0) + 1;
  }

  openRank() {
    this.showRank = true;
    this.loadRank();
  }

  // 上报本房间专注时长（房间模式）
  reportRoomFocus(mins: number) {
    if (this.roomId.length === 0 || mins <= 0) return;
    const uid = AppState.userKey();
    CloudRoomService.recordFocus(uid, this.roomId, mins).catch((err: Object) => {
      console.warn('focus.record unsupported: ' + err);
    });
  }

  // 待办模式：把完成的专注时长计入本人当前所在的自习室（一人一室，取第一个）
  async reportToMyRoom(mins: number): Promise<void> {
    if (!AppState.isLoggedIn() || mins <= 0) return;
    const uid = AppState.userKey();
    try {
      const list = await CloudRoomService.listMine(uid);
      if (list.length === 0) return;
      await CloudRoomService.recordFocus(uid, String(list[0].id), mins);
    } catch (e) {
    }
  }

  // 排行只显示「已加入该房间」的成员（按加入时间排序，房主在前）
  async loadRank(): Promise<void> {
    if (this.roomId.length === 0) return;
    this.rankLoading = true;
    try {
      const uid = AppState.userKey();
      const myName = AppState.instance.user?.nickname ?? '我';
      const detail = await CloudRoomService.get(uid, this.roomId);
      this.isOwner = detail.owner_id === uid;
      const members: RoomMember[] = detail.members ? detail.members : [];
      const rows: RankMemberView[] = [];
      for (let i = 0; i < members.length; i++) {
        const m = members[i];
        const isMe = m.user_id === uid;
        let name = '用户 …' + String(m.user_id).slice(-6);
        if (isMe) {
          name = myName;
        } else if (m.nickname !== undefined && m.nickname.length > 0) {
          name = m.nickname;
        }
        let mins = -1;
        if (m.focus_minutes !== undefined) {
          mins = m.focus_minutes;
        } else if (isMe) {
          mins = AppState.roomFocusOf(this.roomId);
        }
        const row: RankMemberView = {
          userId: m.user_id,
          name: name,
          role: m.role === 'owner' ? '房主' : '成员',
          joinedAt: m.joined_at,
          isMe: isMe,
          minutes: mins
        };
        rows.push(row);
      }
      rows.sort((a, b) => {
        if (a.minutes >= 0 && b.minutes >= 0) {
          return b.minutes - a.minutes;
        }
        if (a.minutes >= 0) return -1;
        if (b.minutes >= 0) return 1;
        return a.joinedAt - b.joinedAt;
      });
      this.rankMembers = rows;
    } catch (e) {
      this.rankMembers = [];
    } finally {
      this.rankLoading = false;
    }
  }

  @Builder
  rankPanel() {
    Stack() {
      Column()
        .width('100%').height('100%')
        .backgroundColor('rgba(30,40,26,0.42)')
        .onClick(() => { this.showRank = false; })
      Column() {
        Text('房间成员').fontFamily('serif').fontSize(17).fontColor('#2C3A28')
        Text(this.isOwner ? '按专注时长排名 · 长按成员可移出' : '按专注时长排名')
          .fontSize(11.5).fontColor('#84917D').margin({ top: 2, bottom: 12 })

        if (this.rankLoading) {
          Text('加载中…').fontSize(13).fontColor('#84917D').margin({ top: 10, bottom: 10 })
        } else if (this.rankMembers.length === 0) {
          Text('暂无成员').fontSize(13).fontColor('#84917D').margin({ top: 10, bottom: 10 })
        } else {
          ForEach(this.rankMembers, (r: RankMemberView, i: number) => {
            Row() {
              Row() {
                Text((i + 1) + '')
                  .fontSize(13).fontWeight(FontWeight.Medium)
                  .fontColor(i < 3 ? '#FFFFFF' : '#B4BFAE')
              }
              .width(24).height(24).borderRadius(12)
              .backgroundColor(i === 0 ? '#D9A441' : i === 1 ? '#9AA6B2' : i === 2 ? '#C08A5E' : Color.Transparent)
              .justifyContent(FlexAlign.Center)

              Text(r.name)
                .fontSize(14).fontColor('#2C3A28').layoutWeight(1).margin({ left: 10 })
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })

              if (r.role === '房主') {
                Text('房主')
                  .fontSize(10).fontColor('#D9A441')
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .borderRadius(99)
                  .backgroundColor('#F4E8CE')
                  .margin({ right: 8 })
              }

              Text(r.minutes >= 0 ? (r.minutes + ' 分钟') : '—')
                .fontSize(13)
                .fontColor(r.minutes >= 0 ? '#4C7A3E' : '#B4BFAE')
            }
            .width('100%')
            .padding({ top: 10, bottom: 10 })
            .border({ width: { bottom: 1 }, color: '#E3E9DB' })
            .gesture(
              LongPressGesture()
                .onAction(() => {
                  if (this.isOwner && !r.isMe && r.role !== '房主') {
                    this.kickId = r.userId;
                    this.kickName = r.name;
                    this.showKick = true;
                  }
                })
            )
          }, (r: RankMemberView) => r.name)
        }

        Row() {
          Text('关闭').fontSize(14).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
        }
        .width('100%').height(44).borderRadius(13)
        .backgroundColor('#6E9B57')
        .justifyContent(FlexAlign.Center)
        .margin({ top: 16 })
        .onClick(() => { this.showRank = false; })
      }
      .width(300).padding(22)
      .backgroundColor('#FFFFFF').borderRadius(22)
    }
  }

  @Builder
  kickPanel() {
    Stack() {
      Column()
        .width('100%').height('100%')
        .backgroundColor('rgba(30,40,26,0.42)')
        .onClick(() => { this.showKick = false; })
      Column() {
        Text('移出成员').fontFamily('serif').fontSize(17).fontColor('#2C3A28')
        Text('确定将「' + this.kickName + '」移出自习室吗？')
          .fontSize(12.5).fontColor('#84917D').margin({ top: 10, bottom: 18 })
        Row({ space: 10 }) {
          Row() {
            Text('取消').fontSize(14).fontColor('#6B7A63')
          }
          .layoutWeight(1).height(44).borderRadius(12)
          .border({ width: 1, color: '#E3E9DB' })
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.showKick = false; })

          Row() {
            Text('移出').fontSize(14).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
          }
          .layoutWeight(1).height(44).borderRadius(12)
          .backgroundColor('#C0574B')
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.confirmKick(); })
        }
        .width('100%')
      }
      .width(300).padding(22)
      .backgroundColor('#FFFFFF').borderRadius(22)
    }
  }

  async confirmKick(): Promise<void> {
    const target = this.kickId;
    this.showKick = false;
    if (!target) return;
    try {
      await CloudRoomService.kick(AppState.userKey(), this.roomId, target);
      promptAction.showToast({ message: '已将该成员移出自习室', duration: 1500 });
      await this.loadRank();
    } catch (e) {
      promptAction.showToast({ message: '移除失败，请稍后重试', duration: 1500 });
    }
  }

  continueFocus() {
    this.showContinue = false;
    this.showDone = false;
    CompletePendingStore.clear();
    // 新一轮要重新允许持久化 / 允许返回确认
    this.settled = false;
    this.allowBack = false;
    this.elapsedSec = 0;
    this.remainingSec = this.durationSec;
    this.startTs = 0;
    this.running = false;
    this.awaySec = 0;
    this.awayAt = 0;
    this.ringTick += 1;
    this.drawRing();
  }

  // 完成卡 → 成果页（Complete）。路由失败时兜底回首页，不让页面卡在 00:00。
  goComplete() {
    this.showDone = false;
    CompletePendingStore.clear();
    const p: Record<string, Object> = {};
    p['taskId'] = this.taskId;
    p['exp'] = 20;
    p['durationMin'] = this.doneDurationMin;
    p['awaySec'] = this.doneAwaySec;
    router.replaceUrl({ url: 'pages/Complete', params: p }).catch((e: Object) => {
      router.replaceUrl({ url: 'pages/Home' }).catch((e2: Object) => {});
    });
  }

  // 任务模式完成卡：先给结果，再让用户决定去成果页还是再来一轮
  @Builder
  donePanel() {
    Stack() {
      Column()
        .width('100%').height('100%')
        .backgroundColor('rgba(30,40,26,0.42)')
      Column() {
        Text('🎉').fontSize(30)
        Text('专注完成！')
          .fontFamily('serif').fontSize(19).fontColor('#2C3A28').margin({ top: 6 })
        Text('本次专注 ' + this.doneDurationMin + ' 分钟 · 番茄 +1 · 经验 +20')
          .fontSize(12.5).fontColor('#84917D').lineHeight(20)
          .textAlign(TextAlign.Center).margin({ top: 8, bottom: 18 })
        Row({ space: 10 }) {
          Row() {
            Text('再来一轮').fontSize(14).fontColor('#84917D')
          }
          .layoutWeight(1).height(44).borderRadius(13)
          .border({ width: 1, color: '#E3E9DB' })
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.continueFocus(); })

          Row() {
            Text('完成').fontSize(14).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
          }
          .layoutWeight(1).height(44).borderRadius(13)
          .backgroundColor('#6E9B57')
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.goComplete(); })
        }
        .width('100%')
      }
      .width(300).padding(22)
      .backgroundColor('#FFFFFF').borderRadius(22)
      .alignItems(HorizontalAlign.Center)
    }
  }

  @Builder
  continuePanel() {
    Stack() {
      Column()
        .width('100%').height('100%')
        .backgroundColor('rgba(30,40,26,0.42)')
        .onClick(() => {})
      Column() {
        Text('专注完成！').fontFamily('serif').fontSize(18).fontColor('#2C3A28')
        Text('本次已记录 1 个番茄，是否继续专注？')
          .fontSize(12.5).fontColor('#84917D').lineHeight(20)
          .textAlign(TextAlign.Center).margin({ top: 8 })
        Row({ space: 10 }) {
          Row() {
            Text('否').fontSize(14).fontColor('#84917D')
          }
          .layoutWeight(1).height(44).borderRadius(13)
          .border({ width: 1, color: '#E3E9DB' })
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.showContinue = false;
            router.back();
          })

          Row() {
            Text('是').fontSize(14).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
          }
          .layoutWeight(1).height(44).borderRadius(13)
          .backgroundColor('#6E9B57')
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.continueFocus(); })
        }
        .width('100%').margin({ top: 18 })
      }
      .width(286).padding(22)
      .backgroundColor('#FFFFFF').borderRadius(22)
      .alignItems(HorizontalAlign.Center)
    }
  }

  startTimer() {
    if (this.running) return;
    this.running = true;
    this.awaySec = 0;
    this.awayAt = 0;
    NotifyService.cancelFocusDone();
    // 提前把「允许通知」授权掉，否则完成时系统会拒绝发布（1600004 / 1600020）
    NotifyService.requestPermission(this.ctx()).then((ok: boolean) => {
      if (!ok) {
        promptAction.showToast({ message: '未开启通知权限，专注结束时不会提醒', duration: 2500 });
      }
    });
    if (this.roomId.length > 0) {
      CloudRoomService.focusStart(AppState.userKey(), this.roomId).catch((e: Object) => {});
    }
    this.startTs = Date.now() - this.elapsedSec * 1000;
    // 状态栏胶囊 + 通知中心倒计时（灵动岛同款），退到后台也能看见剩余时间
    NotifyService.updateFocusLiveView(this.title(), this.remainingSec, this.durationSec, false, true);
    if (this.hasNoiseSound()) {
      this.playNoise().catch((e: Object) => {});
    }
    this.attachTimer();
    this.persistSession();
  }

  // 计时以 startAt 为准，定时器只刷新界面、不做累加：
  // 后台被冻结时无非是少跑几次回调，回到前台用真实时间一算就追平了。
  tick() {
    const elapsed = Math.floor((Date.now() - this.startTs) / 1000);
    this.elapsedSec = Math.min(this.durationSec, elapsed > 0 ? elapsed : 0);
    this.remainingSec = Math.max(0, this.durationSec - elapsed);
    this.ringTick += 1;
    this.drawRing();
    NotifyService.updateFocusLiveView(this.title(), this.remainingSec, this.durationSec, false, false);
    if (this.remainingSec <= 0) {
      this.onDue(false);
    }
  }

  // 计时到点。若这段时间有大段离开青番（锁屏、切到别的应用），
  // 不直接算作一个番茄，而是让用户自己确认，避免数据失真。
  // 注意：鸿蒙不开放「查询其它应用使用情况」，这是能拿到的最可信信号。
  onDue(fromBackground: boolean = false) {
    this.detachTimer();
    this.stopNoise();
    this.running = false;
    this.elapsedSec = this.durationSec;
    this.remainingSec = 0;
    this.ringTick += 1;
    this.drawRing();
    NotifyService.cancelFocusLiveView();
    // 在界面外到点：一律先确认（哪怕只离开了半分钟），不在用户不在场时默认记账；
    // 在前台到点但中途大段离开（≥1 分钟）：同样确认。
    if (fromBackground || this.awaySec >= 60) {
      this.checkAwayMin = Math.floor(this.awaySec / 60);
      this.showFinishCheck = true;
      return;
    }
    this.finishFocus(true);
  }

  attachTimer() {
    this.detachTimer();
    this.timerId = setInterval(() => { this.tick(); }, 250);
  }

  detachTimer() {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  // ===== 白噪音（雨声 / 森林）=====
  private hasNoiseSound(): boolean {
    return this.noiseKey === 'rain' || this.noiseKey === 'forest';
  }

  private async ensureNoisePlayer(): Promise<media.AVPlayer | null> {
    const key = this.noiseKey;
    if (this.noisePlayer !== null && this.noiseSource === key) {
      return this.noisePlayer;
    }
    // 并发调用（startTimer / onPageShow / applySession）会同时创建多个播放器；
    // 同一段音频叠在一起会互相干涉，听起来像「电音」。
    if (this.noiseCreating !== null) {
      await this.noiseCreating;
      if (this.noisePlayer !== null && this.noiseSource === key) {
        return this.noisePlayer;
      }
    }
    // 切换音源：释放旧播放器，再按新 rawfile 创建
    if (this.noisePlayer !== null) {
      const old = this.noisePlayer;
      this.noisePlayer = null;
      this.noiseSource = '';
      old.release().catch((e: Object) => {});
    }
    this.noiseCreating = this.createNoisePlayer(key);
    const p = await this.noiseCreating;
    this.noiseCreating = null;
    return p;
  }

  private async createNoisePlayer(key: string): Promise<media.AVPlayer | null> {
    try {
      const p = await media.createAVPlayer();
      const ctx = getContext(this) as common.UIAbilityContext;
      const fd = await ctx.resourceManager.getRawFd(key + '.mp3');
      p.fdSrc = { fd: fd.fd, offset: fd.offset, length: fd.length };
      p.on('stateChange', (state: media.AVPlayerState) => {
        if (state === 'initialized') {
          p.prepare().catch((e: Object) => {});
        } else if (state === 'prepared') {
          // loop / volume 只能在 prepared 之后设置（initialized 阶段设置会抛 5400102）
          try {
            p.loop = true;
            p.setVolume(0.6);
          } catch (e) {
            // ignore
          }
          if (this.noiseWantPlay) {
            p.play().catch((e: Object) => {});
          }
        }
      });
      p.on('error', () => {
        this.noisePlaying = false;
      });
      this.noisePlayer = p;
      this.noiseSource = key;
      return p;
    } catch (e) {
      return null;
    }
  }

  private async playNoise(): Promise<void> {
    if (!this.hasNoiseSound()) return;
    this.noiseWantPlay = true;
    const p = await this.ensureNoisePlayer();
    if (p === null) return;
    try {
      if (p.state === 'playing') {
        this.noisePlaying = true;
        return;
      }
      if (p.state === 'prepared' || p.state === 'paused' || p.state === 'completed') {
        await p.play();
        this.noisePlaying = true;
      }
      // state 为 initialized 时，prepare 完成后的 stateChange('prepared') 会自动播放
    } catch (e) {
      this.noisePlaying = false;
    }
  }

  private pauseNoise(): void {
    this.noiseWantPlay = false;
    const p = this.noisePlayer;
    if (p !== null && p.state === 'playing') {
      p.pause().catch((e: Object) => {});
    }
    this.noisePlaying = false;
  }

  private stopNoise(): void {
    this.noiseWantPlay = false;
    const p = this.noisePlayer;
    if (p === null) return;
    try {
      p.stop().catch((e: Object) => {});
    } catch (e) {
      // ignore
    }
    this.noisePlaying = false;
  }

  private releaseNoise(): void {
    const p = this.noisePlayer;
    this.noisePlayer = null;
    this.noiseCreating = null;
    this.noiseSource = '';
    this.noisePlaying = false;
    this.noiseWantPlay = false;
    if (p !== null) {
      p.release().catch((e: Object) => {});
    }
  }

  // 回到前台 / 恢复会话时，按真实时间把界面追平
  syncClock() {
    const elapsed = Math.floor((Date.now() - this.startTs) / 1000);
    this.elapsedSec = Math.min(this.durationSec, elapsed > 0 ? elapsed : 0);
    this.remainingSec = Math.max(0, this.durationSec - this.elapsedSec);
    this.ringTick += 1;
    this.drawRing();
    if (this.remainingSec <= 0) {
      this.onDue(true);
    }
  }

  persistSession() {
    // 结算完就不要再往盘里写：否则 clear 之后又被写回 active，重进会重复弹「算不算数」
    if (this.settled) return;
    if (this.elapsedSec <= 0 && !this.running) return;
    const s: FocusSession = {
      active: true,
      taskId: this.taskId,
      roomId: this.roomId,
      roomName: this.roomName,
      title: this.title(),
      durationSec: this.durationSec,
      startAt: this.startTs,
      running: this.running,
      elapsedSec: this.elapsedSec,
      bgKey: this.bgKey,
      noiseKey: this.noiseKey,
      awaySec: this.awaySec,
      awayAt: this.awayAt
    };
    FocusSessionStore.save(s);
  }

  async restoreSession(): Promise<void> {
    const s = await FocusSessionStore.load();
    if (!s.active || s.durationSec <= 0 || s.startAt <= 0) return;
    const now = Date.now();
    // 本次是从首页点了「另一个任务 / 另一个房间」进来的：
    // 旧会话还有剩余时间就先问一句，别静默把用户按回旧任务（原来就是这个 bug）。
    const wantTask = this.taskId;
    const wantRoom = this.roomId;
    const wanted = wantTask.length > 0 || wantRoom.length > 0;
    const sameTask = wantTask.length > 0 && s.roomId.length === 0 && s.taskId === wantTask;
    const sameRoom = wantRoom.length > 0 && s.roomId === wantRoom;
    if (wanted && !sameTask && !sameRoom && elapsedOf(s, now) > 0 && remainingOf(s, now) > 0) {
      this.pendingSession = s;
      this.switchTitle = s.title;
      this.switchLeftMin = Math.max(1, Math.round(remainingOf(s, now) / 60));
      this.showSwitch = true;
      return;
    }
    this.applySession(s, now);
  }

  // 把持久化的会话状态套回页面（首次恢复 / 用户选择「保留原专注」都走这里）
  applySession(s: FocusSession, now: number): void {
    this.taskId = s.taskId;
    this.roomId = s.roomId;
    this.roomName = s.roomName;
    this.durationSec = s.durationSec;
    this.bgKey = s.bgKey;
    this.noiseKey = s.noiseKey;
    this.startTs = s.startAt;
    // 进程被杀前如果正处在「已离开」状态，把这段离开时长补回来
    const gap = s.awayAt > 0 ? Math.max(0, Math.floor((now - s.awayAt) / 1000)) : 0;
    this.awaySec = s.awaySec + gap;
    this.awayAt = 0;
    this.elapsedSec = elapsedOf(s, now);
    this.remainingSec = remainingOf(s, now);
    this.running = s.running;
    this.ringTick += 1;
    this.drawRing();
    if (!s.running) return;
    // 离开期间已经到点：走同一个到点判定（界面外完成一律先让用户确认）
    if (this.remainingSec <= 0) {
      this.onDue(true);
      return;
    }
    // 冷启动回来时也把「离开了多久」说出来，而不是默默接着计时
    if (this.awaySec >= 60) {
      this.awayMinutes = Math.max(1, Math.round(this.awaySec / 60));
      this.showAway = true;
    }
    NotifyService.updateFocusLiveView(this.title(), this.remainingSec, this.durationSec, false, true);
    if (this.hasNoiseSound()) {
      this.playNoise().catch((e: Object) => {});
    }
    this.attachTimer();
  }

  // 「保留原专注」：把被暂存的会话重新套回页面
  keepPendingSession() {
    const s = this.pendingSession;
    this.showSwitch = false;
    this.pendingSession = emptyFocusSession();
    if (!s.active) return;
    this.applySession(s, Date.now());
  }

  // 「放弃并开始」：丢掉旧会话（不计番茄），页面保持用户刚点的新任务
  abandonPendingSession() {
    this.showSwitch = false;
    this.pendingSession = emptyFocusSession();
    FocusSessionStore.clear();
    NotifyService.cancelFocusLiveView();
    promptAction.showToast({ message: '已放弃上一个专注，重新开始吧', duration: 1500 });
  }

  pauseTimer() {
    this.running = false;
    this.awayAt = 0;
    this.pauseNoise();
    NotifyService.updateFocusLiveView(this.title(), this.remainingSec, this.durationSec, true, true);
    this.detachTimer();
    this.persistSession();
  }

  stopTimer() {
    this.pauseTimer();
    NotifyService.cancelFocusLiveView();
    FocusSessionStore.clear();
  }

  progressFrac(): number {
    if (this.durationSec <= 0) return 0;
    return Math.min(1, Math.max(0, this.elapsedSec / this.durationSec));
  }

  checkText(): string {
    const head = this.checkAwayMin > 0
      ? '计时走完时，你已经在青番之外停留了 ' + this.checkAwayMin + ' 分钟（熄屏时间不计入）。'
      : '计时走完时你不在青番里（可能刚熄屏或短暂切走）。';
    return head + '\n如果这段时间确实在专注，就计入番茄；否则记为一次中断。';
  }

  finishFocus(success: boolean, reason: string = '') {
    // 已经结算，后续 router.back() 不该再被 onBackPress 拦一次
    this.allowBack = true;
    this.settled = true;
    // 注意不能走 pauseTimer()：它会 persistSession() 把会话写回 active，
    // 和下面的 clear() 抢同一个 Preferences，慢一步就会「复活」成待确认会话。
    this.running = false;
    this.awayAt = 0;
    this.stopNoise();
    this.detachTimer();
    NotifyService.cancelFocusLiveView();
    FocusSessionStore.clear();
    // 后台被冻结后补结算时，结束时间要按「实际到点时刻」算，不能算成回前台的此刻
    const endAt = this.startTs > 0
      ? Math.min(Date.now(), this.startTs + this.elapsedSec * 1000)
      : Date.now();
    const rec: FocusRecord = {
      id: genId('f'),
      taskId: this.taskId,
      taskTitle: this.title(),
      startAt: this.startTs,
      endAt: endAt,
      durationSec: this.elapsedSec,
      finished: success,
      interruptReason: reason,
      backgroundKey: this.bgKey,
      whiteNoise: this.noiseKey,
      roomId: AppState.instance.currentRoomMode === 'study' ? AppState.instance.currentRoomId : '',
      awaySec: this.awaySec
    };
    AppState.instance.records = [...AppState.instance.records, rec];

    const key = todayKey();
    const s = AppState.instance.stats[key] ?? {
      date: key, focusMinutes: 0, pomodoroCount: 0, doneTaskCount: 0, interruptCounts: {}
    };
    s.focusMinutes += Math.floor(this.elapsedSec / 60);
    if (success) {
      s.pomodoroCount += 1;
    } else if (reason !== '') {
      const ic: Record<string, number> = s.interruptCounts;
      ic[reason] = (ic[reason] ?? 0) + 1;
    }
    AppState.instance.stats[key] = s;
    AppState.recomputeStreak();
    AppState.saveUser();
    if (this.roomId.length > 0) {
      const mins = Math.floor(this.elapsedSec / 60);
      AppState.addRoomFocus(this.roomId, mins);
      this.reportRoomFocus(mins);
    } else if (success) {
      // 待办模式：完成待办所专注的时长也计入本人所在自习室
      this.reportToMyRoom(Math.floor(this.elapsedSec / 60));
    }

    if (success) {
      const idx = AppState.instance.tasks.findIndex(t => t.id === this.taskId);
      if (idx >= 0) {
        AppState.instance.tasks[idx].status = 'done';
      }
      const u = AppState.instance.user;
      if (u) {
        gainExp(u, 20);
        AppState.saveUser();
      }
    }
    AppState.saveRecords();
    AppState.saveStats();
    AppState.saveTasks();
    AppState.instance.doneCountToday = s.pomodoroCount;
    AppState.saveChallenge();

    if (success) {
      // 通知栏「专注完成」提醒（开关关闭 / 免打扰时不发；其它失败要给出提示，别静默）
      NotifyService.publishFocusDone(this.title(), Math.floor(this.elapsedSec / 60), s.pomodoroCount)
        .then((ok: boolean) => {
          if (ok) return;
          if (!AppState.instance.notify.focusDone || AppState.inQuietHours()) return;
          const code = NotifyService.lastErrorCode;
          const msg = (code === NOTIFY_ERR_DISABLED || code === NOTIFY_ERR_NO_PERMISSION)
            ? '未开启通知权限，请在系统设置里允许青番发送通知'
            : '通知发送失败（错误码 ' + code + '）';
          promptAction.showToast({ message: msg, duration: 3000 });
        });
      this.doneDurationMin = Math.max(1, Math.round(this.elapsedSec / 60));
      this.doneAwaySec = this.awaySec;
      if (this.roomId.length > 0) {
        // 自习室模式：弹窗询问是否继续专注
        this.showContinue = true;
      } else {
        // 任务模式：先在本页给完成卡，用户点「完成」再进成果页。
        // 同时把结果落盘：万一进程在后台被回收，冷启动也能补上成果页。
        const pending: CompletePending = {
          taskId: this.taskId,
          title: this.title(),
          durationMin: this.doneDurationMin,
          awaySec: this.doneAwaySec,
          exp: 20
        };
        CompletePendingStore.save(pending);
        this.showDone = true;
      }
    } else {
      // 记为中断：顺带清掉可能残留的待展示完成结果
      CompletePendingStore.clear();
      router.back();
    }
  }

  // 提前退出：未开始计时可直接退出；开始过（专注中/已暂停）需选择中断原因
  requestExit() {
    if (this.elapsedSec === 0 && !this.running) {
      this.allowBack = true;
      router.back();
      return;
    }
    this.showQuit = true;
  }

  // 「后台继续」：保留会话与通知栏计时，退回首页
  leaveFocus() {
    this.showQuit = false;
    this.allowBack = true;
    if (this.running) this.persistSession();
    router.back();
  }

  // 提前退出：不计入番茄，记录中断原因
  exitFocus() {
    this.finishFocus(false, this.quitReason);
    promptAction.showToast({ message: '已提前退出，本次不计入番茄', duration: 1500 });
  }

  applyDuration(min: number) {
    this.durationSec = min * 60;
    this.elapsedSec = 0;
    this.remainingSec = this.durationSec;
    this.startTs = Date.now();
    this.ringTick += 1;
    this.drawRing();
  }

  build() {
    Stack() {
      Column() {
        // 顶部任务
        Row() {
          Row({ space: 10 }) {
            Column() {
              Text('🍅').fontSize(18)
            }
            .width(34).height(34)
            .borderRadius(11)
            .backgroundColor('rgba(255,255,255,0.28)')
            .justifyContent(FlexAlign.Center)

            Column() {
              Text(this.roomId.length > 0 ? '正在自习' : '正在专注').fontSize(12).fontColor(this.dim())
              Text(this.title())
                .fontSize(16).fontWeight(FontWeight.Medium)
                .fontColor(this.ink())
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .alignItems(HorizontalAlign.Start)
          }
          Blank()
          if (this.roomId.length > 0) {
            Text('🏆 排行')
              .fontSize(12).fontColor(this.ink())
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .backgroundColor('rgba(255,255,255,0.22)')
              .borderRadius(99)
              .margin({ right: 8 })
              .onClick(() => { this.openRank(); })
          }
          Text('第 ' + this.curPomodoro() + ' 个番茄')
            .fontSize(12)
            .fontColor(this.dim())
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 26 })

        // 圆环 + 时间
        Column() {
          Stack() {
            Canvas(this.context)
              .width(220).height(220)
              .onReady(() => { this.drawRing(); })
            Column() {
              Text(formatMMSS(this.remainingSec))
                .fontFamily('serif')
                .fontSize(52)
                .letterSpacing(2)
                .fontColor(this.ink())
              Text(this.statusText())
                .fontSize(12)
                .fontColor(this.dim())
                .margin({ top: 6 })
            }
            .width(220).height(220)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
          }
          .width(220).height(220)

          // 时长切换胶囊：待办模式下时长由待办决定，不可更改；房间/自由模式可切换
          if (this.taskId.length === 0) {
            Row({ space: 8 }) {
              ForEach(DURATIONS, (d: number) => {
                Text(d + ' 分')
                  .fontSize(12.5)
                  .fontWeight(this.durationSec === d * 60 ? FontWeight.Bold : FontWeight.Medium)
                  .fontColor(this.durationSec === d * 60
                    ? (this.isDark() ? themeOf(AppState.instance.themeKey).leafDeep : themeOf(AppState.instance.themeKey).tomato)
                    : this.ink())
                  .padding({ left: 14, right: 14, top: 5, bottom: 5 })
                  .borderRadius(99)
                  .backgroundColor(this.durationSec === d * 60
                    ? 'rgba(255,255,255,0.9)'
                    : this.panelBg())
                  .onClick(() => { this.applyDuration(d); })
              }, (d: number) => d + '')
            }
            .margin({ top: 22 })
          }

          // 开始 / 暂停按钮
          Row({ space: 8 }) {
            Text(this.running ? '⏸' : '▶')
              .fontSize(18)
              .fontColor(this.running ? this.ink() : this.accentInk())
            Text(this.running ? '暂停' : '开始专注')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.running ? this.ink() : this.accentInk())
          }
          .padding({ left: 40, right: 40, top: 13, bottom: 13 })
          .borderRadius(99)
          .backgroundColor(this.running ? this.panelBgActive() : 'rgba(255,255,255,0.92)')
          .border(this.running ? { width: 1, color: 'rgba(255,255,255,0.6)' } : { width: 0 })
          .shadow({ radius: 24, color: 'rgba(0,0,0,0.15)', offsetY: 8 })
          .margin({ top: 24 })
          .onClick(() => {
            if (this.running) {
              this.pauseTimer();
            } else {
              this.startTimer();
            }
          })
        }
        .margin({ top: 30 })

        Blank().layoutWeight(1)

        // 底部控制面板
        Column() {
          Text('专注背景').fontSize(12).fontColor(this.dim())
          Row({ space: 10 }) {
            ForEach(BACKGROUNDS, (b: BgOption) => {
              Column() {
                Column()
                  .width('100%')
                  .height(44)
                  .borderRadius(12)
                  .linearGradient({ angle: 160, colors: [[b.from, 0], [b.to, 1]] })
                  .border(this.bgKey === b.key ? { width: 2.5, color: '#FFFFFF' } : { width: 2, color: 'rgba(255,255,255,0.25)' })
                Text(b.name).fontSize(11).fontColor(this.dim()).margin({ top: 5 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)
              .onClick(() => {
                this.bgKey = b.key;
                this.ringTick += 1;
                this.drawRing();
              })
            }, (b: BgOption) => b.key)
          }
          .width('100%')
          .margin({ top: 10, bottom: 18 })

          Text('白噪音').fontSize(12).fontColor(this.dim())
          Row({ space: 8 }) {
            ForEach(WHITE_NOISES, (n: NoiseOption) => {
              Column({ space: 4 }) {
                Text(n.icon).fontSize(18).fontColor(this.ink())
                Text(n.name).fontSize(11).fontColor(this.ink())
              }
              .layoutWeight(1)
              .padding({ top: 10, bottom: 10 })
              .borderRadius(12)
              .backgroundColor(this.noiseKey === n.key
                ? 'rgba(255,255,255,0.28)'
                : 'rgba(255,255,255,0.12)')
              .border(this.noiseKey === n.key
                ? { width: 1, color: 'rgba(255,255,255,0.6)' }
                : { width: 1, color: 'transparent' })
              .onClick(() => {
                this.noiseKey = n.key;
                if (n.key === 'rain' || n.key === 'forest') {
                  if (this.running) {
                    this.playNoise().catch((e: Object) => {});
                  }
                } else {
                  this.stopNoise();
                  if (n.key !== 'mute') {
                    promptAction.showToast({ message: '该音效暂未添加，先试试雨声/森林', duration: 1500 });
                  }
                }
              })
            }, (n: NoiseOption) => n.key)
          }
          .width('100%')
          .margin({ top: 10, bottom: 22 })

          // 操作
          Row() {
            Row({ space: 5 }) {
              Text('🚪').fontSize(14)
              Text('提前退出').fontSize(13).fontColor(this.dim())
            }
            .onClick(() => { this.requestExit(); })

            Blank()

            Text('演示：快进到完成')
              .fontSize(11)
              .fontColor(this.dim())
              .opacity(0.5)
              .onClick(() => { this.finishFocus(true); })
          }
          .width('100%')
        }
        .width('100%')
        .padding({ left: 24, right: 24, bottom: 34 })
      }
      .width('100%')
      .height('100%')
      .linearGradient({ angle: 160, colors: [[this.bgFrom(), 0], [this.bgTo(), 1]] })

      if (this.showFinishCheck) {
        this.finishCheckPanel()
      }
      if (this.showAway) {
        this.awayPanel()
      }
      if (this.showQuit) {
        this.quitPanel()
      }
      if (this.showRank) {
        this.rankPanel()
      }
      if (this.showContinue) {
        this.continuePanel()
      }
      if (this.showDone) {
        this.donePanel()
      }
      if (this.showKick) {
        this.kickPanel()
      }
      if (this.showSwitch) {
        this.switchPanel()
      }
    }
  }

  bgFrom(): string {
    const m = BACKGROUNDS.find(b => b.key === this.bgKey) ?? BACKGROUNDS[0];
    return m.from;
  }

  bgTo(): string {
    const m = BACKGROUNDS.find(b => b.key === this.bgKey) ?? BACKGROUNDS[0];
    return m.to;
  }

  // 到点确认：后台占比过高时不自动计入番茄
  @Builder
  finishCheckPanel() {
    Stack() {
      Column()
        .width('100%').height('100%')
        .backgroundColor('rgba(30,40,26,0.42)')
      Column() {
        Text('这次专注算数吗？').fontFamily('serif').fontSize(17).fontColor('#2C3A28')
        Text(this.checkText())
          .fontSize(12.5).fontColor('#84917D').lineHeight(20)
          .textAlign(TextAlign.Center).margin({ top: 10, bottom: 18 })
        Row({ space: 10 }) {
          Row() {
            Text('记为中断').fontSize(14).fontColor('#84917D')
          }
          .layoutWeight(1).height(44).borderRadius(12)
          .border({ width: 1, color: '#E3E9DB' })
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.showFinishCheck = false;
            this.finishFocus(false, '离开青番');
          })

          Row() {
            Text('计入番茄').fontSize(14).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
          }
          .layoutWeight(1).height(44).borderRadius(12)
          .backgroundColor('#6E9B57')
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.showFinishCheck = false;
            this.finishFocus(true);
          })
        }
        .width('100%')
      }
      .width(300).padding(22)
      .backgroundColor('#FFFFFF').borderRadius(22)
      .alignItems(HorizontalAlign.Center)
    }
  }

  // 离开青番后的回访提示：鸿蒙不允许第三方 App 监控用户在用哪个应用，
  // 所以不做「检测抖音」，只在回来时如实告诉用户离开了多久，由用户决定继续还是记为中断。
  @Builder
  awayPanel() {
    Stack() {
      Column()
        .width('100%').height('100%')
        .backgroundColor('rgba(30,40,26,0.42)')
        .onClick(() => { this.showAway = false; })
      Column() {
        Text('欢迎回来').fontFamily('serif').fontSize(17).fontColor('#2C3A28')
        Text('你刚刚离开青番 ' + this.awayMinutes + ' 分钟，番茄钟一直在后台计时。\n要继续这段专注，还是把它记为一次中断？')
          .fontSize(12.5).fontColor('#84917D').lineHeight(20)
          .textAlign(TextAlign.Center).margin({ top: 10, bottom: 18 })
        Row({ space: 10 }) {
          Row() {
            Text('记为中断').fontSize(14).fontColor('#84917D')
          }
          .layoutWeight(1).height(44).borderRadius(12)
          .border({ width: 1, color: '#E3E9DB' })
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            // 直接按「离开青番」结算，不再绕一层退出面板（那个面板的主按钮是后台继续，容易点错）
            this.showAway = false;
            this.finishFocus(false, '离开青番');
          })

          Row() {
            Text('继续专注').fontSize(14).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
          }
          .layoutWeight(1).height(44).borderRadius(12)
          .backgroundColor('#6E9B57')
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.showAway = false; })
        }
        .width('100%')
      }
      .width(300).padding(22)
      .backgroundColor('#FFFFFF').borderRadius(22)
      .alignItems(HorizontalAlign.Center)
    }
  }

  // 换任务冲突：上一段专注还没结束，先让用户决定留哪个
  @Builder
  switchPanel() {
    Stack() {
      Column()
        .width('100%').height('100%')
        .backgroundColor('rgba(30,40,26,0.42)')
        .onClick(() => { this.keepPendingSession(); })
      Column() {
        Text('还有专注没有结束')
          .fontFamily('serif').fontSize(17).fontColor('#2C3A28')
        Text('「' + this.switchTitle + '」还剩 ' + this.switchLeftMin + ' 分钟。\n要放弃它，开始「' + this.title() + '」吗？')
          .fontSize(12.5).fontColor('#84917D').lineHeight(20)
          .textAlign(TextAlign.Center).margin({ top: 10, bottom: 18 })
        Row({ space: 10 }) {
          Row() {
            Text('保留原专注').fontSize(14).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
          }
          .layoutWeight(1).height(44).borderRadius(12)
          .backgroundColor('#6E9B57')
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.keepPendingSession(); })

          Row() {
            Text('放弃并开始').fontSize(14).fontColor('#C0574B')
          }
          .layoutWeight(1).height(44).borderRadius(12)
          .border({ width: 1, color: '#E3E9DB' })
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.abandonPendingSession(); })
        }
        .width('100%')
      }
      .width(300).padding(22)
      .backgroundColor('#FFFFFF').borderRadius(22)
      .alignItems(HorizontalAlign.Center)
    }
  }

  @Builder
  quitPanel() {
    Stack() {
      Column()
        .width('100%').height('100%')
        .backgroundColor('rgba(30,40,26,0.42)')
        .onClick(() => { this.showQuit = false; })
      Column() {
        Text('要离开专注页吗？')
          .fontFamily('serif')
          .fontSize(17)
          .fontColor('#2C3A28')
          .margin({ bottom: 8 })
        Text('本次已专注 ' + Math.floor(this.elapsedSec / 60) + ' 分钟。\n离开后计时会在后台继续（通知栏可看剩余时间）；提前退出则记为一次中断。')
          .fontSize(12.5)
          .fontColor('#84917D')
          .lineHeight(22)
          .textAlign(TextAlign.Center)

        Text('提前退出原因')
          .fontSize(12)
          .fontColor('#84917D')
          .width('100%')
          .textAlign(TextAlign.Start)
          .margin({ top: 14, bottom: 4 })
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(INTERRUPT_REASONS, (r: string) => {
            Text(r)
              .fontSize(12)
              .fontColor(this.quitReason === r ? '#FFFFFF' : '#4C7A3E')
              .backgroundColor(this.quitReason === r ? '#6E9B57' : '#EAF1E2')
              .borderRadius(99)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .margin({ right: 8, top: 8 })
              .onClick(() => { this.quitReason = r; })
          }, (r: string) => r)
        }
        .width('100%')

        Row({ space: 10 }) {
          Row() {
            Text('后台继续').fontSize(14).fontColor('#84917D')
          }
          .layoutWeight(1).height(44).borderRadius(13)
          .border({ width: 1, color: '#E3E9DB' })
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.leaveFocus(); })

          Row() {
            Text('提前退出').fontSize(14).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
          }
          .layoutWeight(1).height(44).borderRadius(13)
          .backgroundColor('#E07A5F')
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.showQuit = false;
            this.exitFocus();
          })
        }
        .width('100%')
        .margin({ top: 20 })
      }
      .width(286)
      .padding(22)
      .backgroundColor('#FFFFFF')
      .borderRadius(22)
      .alignItems(HorizontalAlign.Center)
    }
  }

  // ===== Canvas 绘制圆环 =====
  drawRing() {
    const ctx = this.context;
    const size = 220;
    const cx = size / 2;
    const cy = size / 2;
    const r = 92;
    ctx.clearRect(0, 0, size, size);
    // 背景圈
    ctx.beginPath();
    ctx.arc(cx, cy, r, 0, Math.PI * 2);
    ctx.lineWidth = 11;
    ctx.strokeStyle = this.ringTrack();
    ctx.stroke();
    // 进度圈
    const frac = this.progressFrac();
    if (frac > 0) {
      ctx.beginPath();
      ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * frac);
      ctx.lineWidth = 11;
      ctx.strokeStyle = this.ringColor();
      ctx.lineCap = 'round';
      ctx.stroke();
    }
  }
}
