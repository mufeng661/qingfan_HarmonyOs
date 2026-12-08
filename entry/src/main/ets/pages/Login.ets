import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { AppState } from '../model/AppState';
import { themeOf, UserProfile, ThemeDef, FONT_DISPLAY, expForLevel } from '../model/Types';
import { CloudAuthService, AuthUser } from '../service/CloudAuthService';

// 登录页：邮箱 + 密码。没有账号时点「立即注册」进入 Register 页
// （注册需邮箱验证码 + 密码 + 昵称，注册成功即登录）。
@Entry
@Component
struct Login {
  @State email: string = '';
  @State password: string = '';
  @State agreed: boolean = false;
  @State loading: boolean = false;
  @State sway: boolean = false;
  private swayTimerId: number = -1;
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
  }

  // 已登录（例如注册成功返回）时直接关闭登录页
  onPageShow(): void {
    const u = AppState.instance.user;
    if (u && u.phone.length > 0) {
      router.back();
    }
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

  private async doLogin() {
    if (!this.agreed) {
      promptAction.showToast({ message: '请先勾选同意《用户协议》与《隐私政策》', duration: 2000 });
      return;
    }
    if (!this.isEmailValid()) {
      promptAction.showToast({ message: '请输入正确的邮箱地址', duration: 1500 });
      return;
    }
    if (this.password.length < 6) {
      promptAction.showToast({ message: '请输入密码（至少 6 位）', duration: 1500 });
      return;
    }
    if (this.loading) return;
    this.loading = true;
    try {
      const au = await CloudAuthService.loginEmail(this.email.trim(), this.password);
      await this.applyAuthUser(au);
      this.loading = false;
      promptAction.showToast({ message: '登录成功', duration: 1200 });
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
        Column() {
          Text('🍅')
            .fontSize(64)
            .rotate({ angle: this.sway ? 3 : -3 })
          Text('青番')
            .fontFamily(FONT_DISPLAY)
            .fontSize(30)
            .fontColor(this.t.ink)
            .letterSpacing(1.4)
            .margin({ top: 6 })
          Text('QINGFAN · AI POMODORO')
            .fontSize(11)
            .fontColor(this.t.ink3)
            .letterSpacing(3.7)
            .margin({ top: 6 })
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)

        Column() {
          Text('邮箱登录')
            .fontFamily(FONT_DISPLAY)
            .fontSize(18)
            .fontColor(this.t.ink)
            .width('100%')
          Text('使用注册时的邮箱与密码登录')
            .fontSize(11.5)
            .fontColor(this.t.ink3)
            .width('100%')
            .margin({ top: 4, bottom: 14 })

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

          Row() {
            Text(this.loading ? '登录中…' : '登录')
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
          .onClick(() => { this.doLogin(); })

          Row() {
            Text('没有账号？')
              .fontSize(13)
              .fontColor(this.t.ink3)
            Text('立即注册')
              .fontSize(13)
              .fontColor(this.t.leafDeep)
              .fontWeight(FontWeight.Medium)
              .onClick(() => {
                router.pushUrl({ url: 'pages/Register' });
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .margin({ top: 16 })

          this.agreementRow()
        }
        .width('100%')
        .padding({ left: 34, right: 34, bottom: 40 })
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
