import { CloudFnService } from './CloudFnService';

export interface AuthUser {
  id: number;
  phone: string;
  email?: string;
  username: string;
  nickname: string;
  avatarSeed: string;
  bio: string;
  created_at: number;
}

interface FnError {
  message: string;
}

interface AuthData {
  token: string;
  user: AuthUser;
}

interface AuthResp {
  success: boolean;
  data: AuthData;
  error?: FnError;
}

interface EmailSendData {
  sent: boolean;
  dev?: boolean;
  code?: string;
  expireInSec?: number;
}

interface EmailSendResp {
  success: boolean;
  data: EmailSendData;
  error?: FnError;
}

function errMsg(e: FnError | undefined): string {
  return e ? e.message : '请求失败';
}

// 账号鉴权 · 走三端共用的云函数 studyRoomFunctions（与小程序/Web 同一套账号）
export class CloudAuthService {
  static async login(phone: string, password: string): Promise<AuthUser> {
    const data: Record<string, Object> = {};
    data['phone'] = phone;
    data['password'] = password;
    const text = await CloudFnService.call('auth.login', data, phone);
    const r = JSON.parse(text) as AuthResp;
    if (!r.success) {
      throw new Error(errMsg(r.error));
    }
    return r.data.user;
  }

  static async register(username: string, phone: string, password: string): Promise<AuthUser> {
    const data: Record<string, Object> = {};
    data['username'] = username;
    data['phone'] = phone;
    data['password'] = password;
    const text = await CloudFnService.call('auth.register', data, phone);
    const r = JSON.parse(text) as AuthResp;
    if (!r.success) {
      throw new Error(errMsg(r.error));
    }
    return r.data.user;
  }

  // 发送邮箱验证码；返回开发模式下的验证码（未配置发信通道时用于联调，否则为空串）
  static async sendEmailCode(email: string): Promise<string> {
    const data: Record<string, Object> = {};
    data['email'] = email;
    const text = await CloudFnService.call('auth.email.sendCode', data, 'guest');
    const r = JSON.parse(text) as EmailSendResp;
    if (!r.success) {
      throw new Error(errMsg(r.error));
    }
    const d = r.data;
    return d.dev && d.code ? d.code : '';
  }

  // 校验邮箱验证码（不通过会抛错）；通过后返回账号信息（未注册自动创建）
  static async verifyEmailCode(email: string, code: string, username: string): Promise<AuthUser> {
    const data: Record<string, Object> = {};
    data['email'] = email;
    data['code'] = code;
    data['username'] = username;
    const text = await CloudFnService.call('auth.email.verify', data, email);
    const r = JSON.parse(text) as AuthResp;
    if (!r.success) {
      throw new Error(errMsg(r.error));
    }
    return r.data.user;
  }

  // 邮箱 + 密码登录（常规登录）
  static async loginEmail(email: string, password: string): Promise<AuthUser> {
    const data: Record<string, Object> = {};
    data['email'] = email;
    data['password'] = password;
    const text = await CloudFnService.call('auth.email.login', data, email);
    const r = JSON.parse(text) as AuthResp;
    if (!r.success) {
      throw new Error(errMsg(r.error));
    }
    return r.data.user;
  }

  // 邮箱注册：邮箱验证码 + 密码 + 昵称；成功即登录
  static async registerEmail(email: string, code: string, password: string, username: string): Promise<AuthUser> {
    const data: Record<string, Object> = {};
    data['email'] = email;
    data['code'] = code;
    data['password'] = password;
    data['username'] = username;
    const text = await CloudFnService.call('auth.email.register', data, email);
    const r = JSON.parse(text) as AuthResp;
    if (!r.success) {
      throw new Error(errMsg(r.error));
    }
    return r.data.user;
  }
}
