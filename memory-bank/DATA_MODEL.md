# 青番 · DATA_MODEL

> 数据分两类：**本地模型**（`model/Types.ets`，Preferences 持久化，按账号隔离）与**云端数据**（CloudBase 云函数 `studyRoomFunctions`）。

## 1. 本地模型（`model/Types.ets`）

```ts
UserProfile {
  id, phone, nickname, avatarSeed, bio,
  level, exp, nextLevelExp, streak, lastSignDate,
  signDates: string[], theme: ThemeKey, notifyEnabled, bonusTrees?, tomatoCleared?
}
TaskItem   { id, title, durationMin, status:'todo'|'done', difficulty:'easy'|'medium'|'hard', order, createdAt, bgSeed }
FocusRecord{ id, taskId, taskTitle, startAt, endAt, durationSec, finished, interruptReason, backgroundKey, whiteNoise, roomId }
BadgeItem  { id, name, desc, icon, iconKey, unlocked, unlockedAt, tier }   // tier 0~4 = 未解锁/青铜/白银/黄金/钻石
TomatoStats{ pomo, harvested, alive, dead, cleared, focusAvailable, level, nextAt, pct }
StudyRoom  { id, name, theme, hostId, members, onlineCount, hotScore, todayMinutes, events, joined }  // 旧模型，已被云房间取代
DailyStats { date, focusMinutes, pomodoroCount, doneTaskCount, interruptCounts: Record<string,number> }
ThemeDef   { key, name, desc, bg, surface, surface2, ink, ink2, ink3, leaf, leafDeep, leafSoft, tomato, tomatoSoft, line, gold, goldSoft, brandGrad1/2, bar, ... }
NotifySettings{ focusDone, liveView, dailyCheckIn, breakReminder, sound, quietStart:'HH:mm', quietEnd:'HH:mm' }   // 设备级通知偏好，默认值 DEFAULT_NOTIFY（liveView=专注中实况窗）
```

常量：`THEMES`（4 主题）、`BACKGROUNDS`（天空/晨雾/夕阳）、`WHITE_NOISES`（森林/雨声/海浪/静音）、`DURATIONS`（25/15/5/1）、`INTERRUPT_REASONS`、`FRIEND_RANK`。

成长体系常量：`expForLevel()` / `LEVEL_TIERS`（6 段称号）、`BADGE_CATALOG` / `BADGE_TIER_NAMES` / `BADGE_TIER_GOALS`、`POMODOROS_PER_TOMATO` / `TOMATO_LEVELS` / `TomatoStats`、`MAX_NICK` / `MAX_BIO`。

通知常量：`NotifySettings` / `DEFAULT_NOTIFY`（`focusDone=true`、`quietStart='22:00'`、`quietEnd='08:00'`）。

## 2. 本地存储（`model/Store.ets` + `model/AppState.ets`）

Preferences 库名 `qf_store`。**业务数据按账号隔离**：key = `基础key + '_' + 手机号`（游客为 `guest`）。

| 基础 key | 内容 | 隔离 |
|---|---|---|
| `qf_user` | 当前用户资料 | 否（当前账号） |
| `qf_onboarded` | 是否看过引导 | 否 |
| `qf_theme` | 当前主题 | 否 |
| `qf_notify` | 通知偏好 `NotifySettings`（专注结束提醒 / 免打扰时段等） | 否（设备级） |
| `qf_tasks` | 待办列表 | 是 |
| `qf_records` | 专注记录 | 是 |
| `qf_stats` | 每日统计（含 interruptCounts） | 是 |
| `qf_badges` | 徽章 | 是 |
| `qf_challenge_goal` / `qf_done_count` | 每日挑战目标 / 今日完成数 | 是 |
| `qf_room_focus` | 本人各房间专注时长（分钟） | 是 |
| `qf_focus_session` | 进行中的专注会话 `FocusSession`（含 startAt/durationSec/awaySec，后台恢复用） | 是 |
| `qf_complete_pending_<userKey>` | 已完成但还没看成果页的结算结果 `CompletePending`（taskId/title/durationMin/awaySec/exp），冷启动补展示 `Complete` 后清除 | 是 |
| `qf_ai_sessions` | AI 多会话 `ChatSession[]`（见 §2.1） | 是 |
| `qf_ai_sessions_active` | 当前选中的会话 id | 是 |
| `qf_feedback_<userKey>` | 意见反馈（内容 + 联系方式 + 时间戳，数组） | 是 |
| `qf_account` | 旧本地账号（已弃用，登录改走云函数） | 否 |

### 2.1 AI 会话（`model/ChatModel.ets` + `service/ChatSessionService.ets`）

```ts
Msg        { role:'me'|'ai', text:string, action:string, kind?:'text'|'ticket'|'activity'|'notice', card?:ChatCard|null }
ChatCard   { kind:'ticket'|'activity'|'notice', tag:string, title:string, lines:string[], action:string }
ChatSession{ id:string, title:string, updatedAt:number, messages:Msg[] }
```

- 旧版本只存 `qf_ai_chat_<userKey>`（单会话 `Msg[]`）；`ChatSessionService.load()` 首次读取时迁移成一个会话，之后不再写旧 key。
- `title` 取第一条用户提问（≤16 字），`updatedAt` 用于历史列表倒序与时间展示。
- `kind='text'` 为普通气泡（Markdown 渲染）；其余三种在气泡下方追加结构化卡片。
- 云端未返回卡片、但用户提问命中报障意图（工单/报修/故障/反馈/投诉…）时，本地补一张工单卡（`ChatModel.localTicketCard`），保证离线也可用。

## 3. 云端数据（CloudBase · env `cloud1-d5g8q89yd66340db4`）

云函数：`studyRoomFunctions`（HTTP 访问服务）。统一返回 `{ success, data?, error?:{code,message} }`。

### 3.1 action 出入参

| action | 入参 | 出参 data |
|---|---|---|
| `auth.register` | `{ username, phone, password }` | `{ token, user:{ id, phone, username, nickname, avatarSeed, bio, created_at } }` |
| `auth.login` | `{ phone, password }` | 同上 |
| `auth.email.sendCode` | `{ email }` | `{ sent, expireInSec, dev?, code? }`（未配 SMTP/Webhook 时 dev 回传码） |
| `auth.email.register` | `{ email, code, password, username }` | `{ token, user }`（注册成功即登录；`EMAIL_EXISTS`/`CODE_WRONG`/`CODE_EXPIRED`/`CODE_USED`） |
| `auth.email.login` | `{ email, password }` | `{ token, user }`（`NO_ACCOUNT`/`NO_PASSWORD`/`BAD_CREDENTIALS`） |
| `auth.email.verify` | `{ email, code, username? }` | `{ token, user }`（旧版验证码登录，保留兼容；未注册自动建号但无密码） |
| `room.create` | `{ name, password?, dailyMin? }` | `Room`（含 `join_code`/`daily_min`） |
| `room.listMine` | `{}` | `{ list: Room[] }` |
| `room.get` | `{ roomId }` | `Room & { members: RoomMember[] }`（成员含 today_minutes/streak_days/total_days/focusing） |
| `room.join` | `{ roomId, password? }` | `Room`（`roomId` 可为 6 位房间号或 8 位加入码） |
| `room.leave` | `{ roomId }` | `{ roomId }` |
| `room.delete` | `{ roomId }` | `{ roomId }`（解散，仅房主） |
| `room.kick` | `{ roomId, userId }` | `{ roomId, userId }`（仅房主；长按成员卡片触发） |
| `focus.start` | `{ roomId }` | `{ roomId }`（标记「正在专注中」） |
| `focus.record` | `{ roomId, minutes }` | `{ roomId, focus_minutes, today_minutes }`（房间/待办模式完成番茄时累加） |
| `room.settle` | —（定时触发 `Type=Timer`） | `{ rooms, met, removed }`（每日结算：达标累计连续/共专注天数，未达标移出，房主除外） |
| `comment.list` | `{ roomId, page, pageSize }` | `{ list: Comment[], total, page, pageSize, hasMore }` |
| `comment.add` | `{ roomId, nickname, content, parentId? }` | `Comment`（**需当日专注 ≥ `daily_min`**，否则 `NEED_FOCUS`） |
| `comment.like` | `{ roomId, id, action }` | `{ likes, liked }` |
| `comment.delete` | `{ roomId, id }` | — |
| `ai.chat` | `{ messages:[{role,content}], prompt?, context?, wantPlan? }` | `{ reply, todos?: AiTodo[], card?: AiCard, refs?: string[] }`（`refs` = RAG 命中的规则标题） |
| `ai.insight` | `{ prompt?, context? }` | `{ reply }` |
| `data.pull` | `{}` | `{ profile, tasks, stats, records }`（该用户在 `user_data_self` 的整行） |
| `data.saveProfile` | `{ profile }` | `{}`（**字段级合并**：`Object.assign(prev, patch)`，避免后写端抹掉别端字段） |
| `data.saveTasks` | `{ tasks }` | `{}` |
| `data.saveStats` | `{ stats }` | `{}` |
| `data.saveRecords` | `{ records }` | `{}` |
| `data.addRecord` | `{ record }` | `{ count }` |

公共字段：请求体带 `action` / `userId` / `platform:'harmony'`，请求头 `x-user-id` / `x-user-platform`。

```ts
Room       { id:string(6 位房间号), name, owner_id, need_password, created_at, updated_at, role:'owner'|'member', member_count, my_focus_minutes?, members?: RoomMember[] }
RoomMember { user_id, role, joined_at, nickname?, focus_minutes? }   // focus_minutes 及 today_minutes/streak_days/total_days/focusing 已由 room.get 返回；nickname 仍待后端补（客户端回退「用户 …末6位」）
Comment    { id:number, project_id(=roomId), parent_id, root_id, reply_to_name, nickname, content, role, likes, liked, can_delete, created_at }
AiTodo     { title:string, durationMin:number, difficulty:'easy'|'medium'|'hard' }   // ai.chat 的 wantPlan=true 时返回，前端自动加入待办
AiCard     { kind:'ticket'|'activity'|'notice', tag:string, title:string, lines:string[], action:string }  // 模型在回复末尾输出 ```json {"card":{...}}```，云函数白名单校验后返回
```

**RAG**：云函数 `knowledge.js` 维护 16 条青番规则（番茄节奏 / 待办排序 / 签到连续 / 番茄园 / 等级 / 徽章 / 自习室 / AI 配额 / 数据隐私 / 计划规范 / 卡片规范 / 通知 等）。`ai.chat` 用「中文 bigram + 标签命中」检索（不依赖向量库），命中 top 3 拼进 system prompt；`ai.insight` 命中 top 2。规则措辞是产品口径的唯一来源，模型不得改写。

`context` 由客户端 `CloudAiService.buildContextJson()` 生成：昵称、今日/本周专注、连续天数、打断原因、待办摘要，以及**真实时段分析** `focusDays` / `focusTotalMinutes` / `focusByHour` / `bestFocusSlots` / `todayBestSlot`（`model/FocusInsight.ets` 按 `FocusRecord.startAt` 近 30 天按小时聚合，连续 2 小时窗口排序）。问「最佳专注时段」时模型只能引用这些字段，客户端离线兜底用同一套计算。

### 3.2 云表（MySQL）

- `users_self`：账号（`id` bigint 自增 PK / `phone`（账号标识，唯一）/ `username`（=昵称）/ `password_hash` + `password_salt` / `avatar_seed` / `bio` / `created_at` / `updated_at`）。当前**只有手机号账号**，`phone` 唯一。为将来支持第三方登录，`phone` / `password_hash` / `password_salt` 已放开为可空，并预留了 `wx_openid` / `wx_unionid` 两列（含唯一索引，当前无写入方）。
- `rooms_self`：房间（`id` bigint 自增 PK / `room_no` 6 位唯一（对外即 `Room.id`）/ `join_code` 8 位唯一加入码 / `daily_min` 每日最低专注分钟（0=不设限）/ name / owner_id / password_* / is_deleted / created_at / updated_at）。**创建时生成 `room_no` 与 `join_code`**。
- `room_members_self`：房间成员（`room_id` VARCHAR(32)=6 位房间号 / user_id / role / joined_at / created_at / updated_at / last_active_at / `focus_minutes`（累计专注，排名用）/ `today_minutes`+`today_date`（当日专注，跨天重置）/ `streak_days`（连续达标天数）/ `total_days`（累计达标天数）/ `focusing`（正在专注中）/ `last_met_date`）。唯一键 `room_id+user_id`。**一人一室**：`room.create` / `room.join` 校验。
- `comments_self`：留言（id/project_id(=房间号)/parent_id/root_id/nickname/content/role/likes/liked_by/created_at/updated_at）。
- `user_data_self`：三端互通的用户数据（`user_id` 唯一 / `tasks`/`stats`/`records`/`profile` 四个 JSON 字符串列，建表用 `LONGTEXT` 存 `JSON.stringify` 结果 / `created_at`/`updated_at`）。**`profile` 走字段级合并**，其余整块覆盖。
- `ai_usage_self`：AI 用量（`user_id` + `usage_date`(北京时间 YYYY-MM-DD) 唯一 / `used` 当日次数 / `last_at` 上次调用毫秒）。**列名用 `used` 而非 `count`**（CloudBase rdb 会把 `count` 当聚合函数，不能与其他字段一起 select）。

> 已实现：`room_members_self` 新增 `focus_minutes` / `today_minutes` / `today_date` / `streak_days` / `total_days` / `focusing`，云函数 `focus.record` 已上线，`room.get` 返回上述字段（鸿蒙端 `Focus.reportToMyRoom()` 完成后上报）。
> 仍待办：`room.get` 的成员列表未 join `users_self.username`，`nickname` 缺失 → 见 `TASKS.md` D5；`schema.sql` 已补齐全部 6 张表，已有库按 `migrate-2026-12-03.sql` 补列（见 `TASKS.md` D11）。

## 4. 校验规则

- 手机号：`^1[3-9]\d{9}$`；密码 ≥ 6 位；用户名 ≥ 2 字符（注册）。
- 注册验证码：已暂时移除（前端不再校验，注册仅校验用户名/手机号/密码/确认密码）。
- 待办时长：预设 15/25/45/60，自定义 1–600 分钟。
- 提前退出：不计番茄；待办保持未完成；记录中断原因（`INTERRUPT_REASONS`）。
- 签到：每日 0 点刷新；连续天数 = 连续满足「当日已签到 且 当日专注 ≥10 分钟」；签到经验：连续≥7 天 +15，否则 +10。
- 番茄园：`harvested = floor(累计番茄 / POMODOROS_PER_TOMATO) + bonus`；等级取 `TOMATO_LEVELS`（0 番茄幼苗 / 10 小番茄园 / 50 茂盛番茄园 / 150 番茄农场）；清除 1 棵枯萎番茄消耗 2 个专注番茄。
- 等级/经验：`expForLevel(level) = 200 + (level - 1) × 100`；`normalizeLevel()` 对旧存档按进度百分比幂等折算（等级不变）。
- 通知栏（专注完成）：仅当 `NotifySettings.focusDone` 为真、且不在免打扰时段（`AppState.inQuietHours()`，支持跨零点）、且系统「允许通知」为真时才发布；完成通知**不携带 `qfPage`**，点通知只把应用切回前台、保持当前页面栈（桌面卡片仍走 `qfPage='pages/Home'`）。
- 昵称 ≤12 字、个性签名 ≤30 字（按 Unicode 码点计数与截断，emoji 只算 1 个字且不被劈开）。

## 5. 身份模型（三端）

三端使用**同一套数据模型与云表**（`rooms_self` / `room_members_self` / `comments_self`），功能一致；本地数据（待办 / 专注统计 / 成长体系）各端按账号隔离存储。

| 端 | 未登录 | 登录后 | 请求携带 |
|---|---|---|---|
| 鸿蒙 | `harmony-guest` | 手机号（`AppState.userKey()`） | 头 `x-user-id` / `x-user-platform: harmony` |
| Web | 设备 UUID（localStorage `qingfan:userId`） | 手机号 | 头 `x-user-id` / `x-user-platform: web` / `x-user-token`；body 带 `token` |
| 小程序 | 微信 OPENID（自动） | OPENID | `wx.cloud.callFunction` 事件体 |

- 云函数优先用 **token** 解析出手机号作为身份（Web/鸿蒙登录后一致）。
- 账号由 `auth.email.register` / `auth.email.login` 签发 `{ token, user }`（旧 `auth.register`/`auth.login` 手机号接口保留）；`user = { id, phone, email, username, nickname, avatarSeed, bio, created_at }`，其中 `phone` 存邮箱。
- 云函数 `buildContext` 用 token 解析出手机号作为身份；`auth.profile` 按手机号查 `users_self`。
- **房间归属**按 `userId` 记录；三端未登录时的身份不同（UUID / guest / OPENID），登录后统一为手机号，因此**登录状态下的自习室归属可跨端一致**。
