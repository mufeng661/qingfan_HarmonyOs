import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { AppState } from '../model/AppState';
import { themeOf, UserProfile, ThemeDef, FONT_DISPLAY, expForLevel } from '../model/Types';
import { CloudAuthService, AuthUser } from '../service/CloudAuthService';

// 注册页：邮箱验证码 + 密码 + 昵称。注册成功即登录并返回上一页
// （Login.onPageShow 检测到已登录会继续返回，最终回到发起登录的页面）。
@Entry
@Component
struct Register {
  @State email: string = '';
  @State code: string = '';
  @State password: string = '';
  @State confirm: string = '';
  @State username: string = '';
  @State agreed: boolean = false;
  @State loading: boolean = false;
  @State sending: boolean = false;
  @State countdown: number = 0;
  @State sway: boolean = false;
  private swayTimerId: number = -1;
  private countTimerId: number = -1;
  private t: ThemeDef = themeOf(AppState.instance.themeKey);

  aboutToAppear() {
    this.swayTimerId = setInterval(() => {
      this.getUIContext().animateTo({ duration: 1500, curve: Curve.EaseInOut }, () => {
        this.sway = !this.sway;
      });
    }, 1500);
  }

  aboutToDisappear() {
    if (this.swayTimerId !== -1) clearInterval(this.swayTimerId);
    if (this.countTimerId !== -1) clearInterval(this.countTimerId);
  }

  private isEmailValid(): boolean {
    return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(this.email.trim());
  }

  private msgOf(e: Object): string {
    return (e as Error).message;
  }

  private async applyAuthUser(au: AuthUser): Promise<void> {
    const nick = au.nickname.length > 0 ? au.nickname : au.username;
    const u: UserProfile = {
      id: 'u' + au.id,
      phone: au.phone,
      nickname: nick,
      avatarSeed: au.avatarSeed.length > 0 ? au.avatarSeed : nick.slice(0, 1),
      bio: au.bio.length > 0 ? au.bio : '把专注，种成一片番茄园',
      level: 1,
      exp: 0,
      nextLevelExp: expForLevel(1),
      streak: 0,
      lastSignDate: '',
      signDates: [],
      theme: AppState.instance.themeKey,
      notifyEnabled: true
    };
    AppState.instance.user = u;
    await AppState.loadBusinessData();
    await AppState.saveUser();
  }

  private async sendCode() {
    if (this.countdown > 0 || this.sending) return;
    if (!this.isEmailValid()) {
      promptAction.showToast({ message: '请输入正确的邮箱地址', duration: 1500 });
      return;
    }
    this.sending = true;
    try {
      const devCode = await CloudAuthService.sendEmailCode(this.email.trim());
      this.sending = false;
      this.startCountdown();
      if (devCode.length > 0) {
        this.code = devCode;
        promptAction.showToast({ message: '验证码已发送（开发模式已自动填入）', duration: 2200 });
      } else {
        promptAction.showToast({ message: '验证码已发送到邮箱，请查收', duration: 1800 });
      }
    } catch (e) {
      this.sending = false;
      promptAction.showToast({ message: this.msgOf(e as Object), duration: 1800 });
    }
  }

  private startCountdown() {
    this.countdown = 60;
    if (this.countTimerId !== -1) clearInterval(this.countTimerId);
    this.countTimerId = setInterval(() => {
      if (this.countdown > 0) {
        this.countdown -= 1;
      }
      if (this.countdown <= 0) {
        this.countdown = 0;
        clearInterval(this.countTimerId);
        this.countTimerId = -1;
      }
    }, 1000);
  }

  private async doRegister() {
    if (!this.agreed) {
      promptAction.showToast({ message: '请先勾选同意《用户协议》与《隐私政策》', duration: 2000 });
      return;
    }
    if (!this.isEmailValid()) {
      promptAction.showToast({ message: '请输入正确的邮箱地址', duration: 1500 });
      return;
    }
    if (!/^\d{6}$/.test(this.code.trim())) {
      promptAction.showToast({ message: '请输入 6 位验证码', duration: 1500 });
      return;
    }
    if (this.username.trim().length === 0) {
      promptAction.showToast({ message: '请输入昵称', duration: 1500 });
      return;
    }
    if (this.password.length < 6) {
      promptAction.showToast({ message: '密码至少 6 位', duration: 1500 });
      return;
    }
    if (this.password !== this.confirm) {
      promptAction.showToast({ message: '两次输入的密码不一致', duration: 1500 });
      return;
    }
    if (this.loading) return;
    this.loading = true;
    try {
      const au = await CloudAuthService.registerEmail(
        this.email.trim(), this.code.trim(), this.password, this.username.trim()
      );
      await this.applyAuthUser(au);
      this.loading = false;
      promptAction.showToast({ message: '注册成功，已登录', duration: 1500 });
      router.back();
    } catch (e) {
      this.loading = false;
      promptAction.showToast({ message: this.msgOf(e as Object), duration: 1800 });
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopEnd }) {
      Shape() {
        Path()
          .commands('M40 260C60 140 160 60 300 30c-20 120-120 190-240 220Z')
          .fill(this.t.leaf)
        Path()
          .commands('M80 280c10-80 60-140 130-170')
          .fill(Color.Transparent)
          .stroke(this.t.leafDeep)
          .strokeWidth(2)
      }
      .viewPort({ x: 0, y: 0, width: 400, height: 300 })
      .width(300)
      .height(225)
      .opacity(0.10)
      .offset({ x: 60, y: -40 })

      Column() {
        Row() {
          Text('‹')
            .fontSize(28)
            .fontColor(this.t.ink)
            .padding({ left: 8, right: 8 })
            .onClick(() => { router.back(); })
          Text('注册')
            .fontFamily(FONT_DISPLAY)
            .fontSize(18)
            .fontColor(this.t.ink)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
          Text(' ').fontSize(18).padding({ left: 8, right: 8 })
        }
        .width('100%')
        .padding({ top: 44, bottom: 8, left: 12, right: 12 })

        Scroll() {
          Column() {
            Column() {
              Text('🍅')
                .fontSize(52)
                .rotate({ angle: this.sway ? 3 : -3 })
              Text('创建青番账号')
                .fontFamily(FONT_DISPLAY)
                .fontSize(20)
                .fontColor(this.t.ink)
                .margin({ top: 8 })
              Text('验证邮箱后设置密码与昵称')
                .fontSize(11.5)
                .fontColor(this.t.ink3)
                .margin({ top: 4 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)
            .margin({ top: 8, bottom: 18 })

            // 邮箱
            Row() {
              TextInput({ placeholder: '邮箱地址', text: this.email })
                .type(InputType.Email)
                .fontSize(15)
                .fontColor(this.t.ink)
                .placeholderColor(this.t.ink3)
                .backgroundColor(Color.Transparent)
                .layoutWeight(1)
                .onChange((v: string) => { this.email = v; })
            }
            .width('100%')
            .height(50)
            .padding({ left: 16, right: 16 })
            .backgroundColor(this.t.surface)
            .borderRadius(14)
            .border({ width: 1, color: this.t.line })

            // 验证码 + 发送
            Row({ space: 10 }) {
              Row() {
                TextInput({ placeholder: '6 位验证码', text: this.code })
                  .type(InputType.Number)
                  .fontSize(15)
                  .fontColor(this.t.ink)
                  .placeholderColor(this.t.ink3)
                  .backgroundColor(Color.Transparent)
                  .layoutWeight(1)
                  .maxLength(6)
                  .onChange((v: string) => { this.code = v; })
              }
              .layoutWeight(1)
              .height(50)
              .padding({ left: 16, right: 16 })
              .backgroundColor(this.t.surface)
              .borderRadius(14)
              .border({ width: 1, color: this.t.line })

              Row() {
                Text(this.sending ? '发送中…' : (this.countdown > 0 ? (this.countdown + 's') : '获取验证码'))
                  .fontSize(12.5)
                  .fontColor(this.countdown > 0 ? this.t.ink3 : this.t.leafDeep)
                  .fontWeight(FontWeight.Medium)
              }
              .height(50)
              .padding({ left: 14, right: 14 })
              .borderRadius(14)
              .backgroundColor(this.t.leafSoft)
              .justifyContent(FlexAlign.Center)
              .onClick(() => { this.sendCode(); })
            }
            .width('100%')
            .margin({ top: 12 })

            // 昵称
            Row() {
              TextInput({ placeholder: '昵称（最多 12 个字）', text: this.username })
                .fontSize(15)
                .fontColor(this.t.ink)
                .placeholderColor(this.t.ink3)
                .backgroundColor(Color.Transparent)
                .layoutWeight(1)
                .maxLength(12)
                .onChange((v: string) => { this.username = v; })
            }
            .width('100%')
            .height(50)
            .padding({ left: 16, right: 16 })
            .backgroundColor(this.t.surface)
            .borderRadius(14)
            .border({ width: 1, color: this.t.line })
            .margin({ top: 12 })

            // 密码
            Row() {
              TextInput({ placeholder: '密码（至少 6 位）', text: this.password })
                .type(InputType.Password)
                .fontSize(15)
                .fontColor(this.t.ink)
                .placeholderColor(this.t.ink3)
                .backgroundColor(Color.Transparent)
                .layoutWeight(1)
                .onChange((v: string) => { this.password = v; })
            }
            .width('100%')
            .height(50)
            .padding({ left: 16, right: 16 })
            .backgroundColor(this.t.surface)
            .borderRadius(14)
            .border({ width: 1, color: this.t.line })
            .margin({ top: 12 })

            // 确认密码
            Row() {
              TextInput({ placeholder: '确认密码', text: this.confirm })
                .type(InputType.Password)
                .fontSize(15)
                .fontColor(this.t.ink)
                .placeholderColor(this.t.ink3)
                .backgroundColor(Color.Transparent)
                .layoutWeight(1)
                .onChange((v: string) => { this.confirm = v; })
            }
            .width('100%')
            .height(50)
            .padding({ left: 16, right: 16 })
            .backgroundColor(this.t.surface)
            .borderRadius(14)
            .border({ width: 1, color: this.t.line })
            .margin({ top: 12 })

            Row() {
              Text(this.loading ? '注册中…' : '注册')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .letterSpacing(2)
            }
            .width('100%')
            .height(50)
            .borderRadius(14)
            .backgroundColor(this.t.leaf)
            .shadow({ radius: 24, color: 'rgba(110,155,87,0.32)', offsetY: 10 })
            .justifyContent(FlexAlign.Center)
            .margin({ top: 18 })
            .onClick(() => { this.doRegister(); })

            Row() {
              Text('已有账号？')
                .fontSize(13)
                .fontColor(this.t.ink3)
              Text('返回登录')
                .fontSize(13)
                .fontColor(this.t.leafDeep)
                .fontWeight(FontWeight.Medium)
                .onClick(() => { router.back(); })
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)
            .margin({ top: 16 })

            this.agreementRow()
          }
          .width('100%')
          .padding({ left: 34, right: 34, bottom: 40 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .linearGradient({ angle: 180, colors: [[this.t.brandGrad1, 0], [this.t.brandGrad2, 1]] })
  }

  private openAgreement(type: string): void {
    router.pushUrl({ url: 'pages/Agreement', params: { type: type } });
  }

  @Builder
  agreementRow() {
    Row() {
      Stack() {
        if (this.agreed) {
          Text('✓')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
        }
      }
      .width(16)
      .height(16)
      .borderRadius(5)
      .backgroundColor(this.agreed ? this.t.leaf : Color.Transparent)
      .border({ width: 1, color: this.agreed ? this.t.leaf : this.t.ink3 })
      .onClick(() => { this.agreed = !this.agreed; })

      Text() {
        Span('我已阅读并同意')
          .fontColor(this.t.ink3)
        Span('《用户协议》')
          .fontColor(this.t.leafDeep)
          .fontWeight(FontWeight.Medium)
          .onClick(() => { this.openAgreement('user'); })
        Span('与')
          .fontColor(this.t.ink3)
        Span('《隐私政策》')
          .fontColor(this.t.leafDeep)
          .fontWeight(FontWeight.Medium)
          .onClick(() => { this.openAgreement('privacy'); })
      }
      .fontSize(11)
      .layoutWeight(1)
      .margin({ left: 8 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .margin({ top: 14 })
  }
}
