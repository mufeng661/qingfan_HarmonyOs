# 青番 · TASKS

> 规则：每次只做一个编号任务；完成后同步 `PROGRESS.md`。

## A. 已完成

- [x] A1 工程脚手架：`Index` 启动分发、`main_pages.json` 注册、主题令牌与 4 套主题
- [x] A2 引导 `Onboarding`：4 页 Swiper 轮播 + 跳过/下一步 + 回放
- [x] A3 登录/注册分离：`Login` 仅「邮箱 + 密码」登录；新增独立 `Register` 页（邮箱验证码 + 密码 + 确认密码 + 昵称），注册成功即登录；登录页「没有账号？立即注册」跳转注册页
- [x] A4 今日 `Home`：概览（带分隔线）、今日挑战（进度+调整）、AI 卡、待办列表
- [x] A5 待办交互：添加（时长预设+自定义）、完成、**长按拖动排序**、**右滑删除（二次确认）**
- [x] A6 专注 `Focus`：圆环 Canvas 倒计时、时长切换、**开始/暂停**、背景（天空/晨雾/夕阳，显示颜色）、白噪音、提前退出（原因）
- [x] A7 完成 `Complete`：番茄收获庆祝 + 经验奖励（支持自定义标题）
- [x] A8 成长体系：等级/经验（`200 + (等级-1)×100`）、签到（0 点刷新）、连续天数（签到且专注≥10min）、番茄园（每 10 番茄收获 1 棵；清除枯萎棵消耗 2 个专注番茄）、徽章、3D 奖章
- [x] A9 统计 `Stats`：数据卡 + AI 洞察 + 时间轴
- [x] A10 我的 `Me`：资料（点等级卡进编辑）/等级卡/签到/番茄园/打卡/徽章墙/主题/小组件/新手指引/设置/退出
- [x] A11 子页：`EditProfile` / `Badges` / `Notify` / `ThemePicker` / `WidgetPicker` / `AIAssistant` / `AIChat` / `About` / `Agreement` / `Feedback`
- [x] A12 桌面小组件：`QfWidgetAbility` + `WidgetCard`（2×2 多邻国式 / 2×4 宽卡；4×4 已下架、内容并入 2×4）
- [x] A13 新手引导：首页高亮目标区域 + 气泡箭头（可回放）
- [x] A14 访客模式：游客可用待办+计时；AI/统计/自习室需登录
- [x] A15 账号按手机号隔离存储；退出登录保留账号数据；登录后重新加载
- [x] A16 导航新增「数据」Tab；原「统计」页改为「时间轴」页（日/周/月真实专注记录）；新增「数据」页（累计/当日专注卡 + 任务占比饼图 + 月度专注统计[年月切换/热力图/每日柱状] + 本月打断原因分布 + AI 洞察）
- [x] A17 三端统一等级经验公式（`200 + (等级-1)×100`，6 段称号 萌新叶/成长苗/繁茂枝/参天木/森林守护/传说之森）；旧存档 `normalizeLevel` 幂等归一
- [x] A18 三端统一徽章口径（b1 连续 7 天 / b2 番茄丰收 / b3 专注达人 / b4 月度冠军 + 稀有度 未解锁/青铜/白银/黄金/钻石）；徽章墙按材质上色、点开看 3D 奖章（`CoinBadge` ±30° 摆动）
- [x] A19 「关于青番 / 用户协议 / 意见反馈」页；编辑资料弹窗加字数计数（昵称 ≤12 / 签名 ≤30，按码点截断，emoji 不会被劈开）
- [x] A20 AI 会话升级：消息支持结构化卡片（工单 / 活动 / 通知）、多会话（新建 / 切换 / 删除）、历史对话搜索（标题 + 正文，命中片段高亮）、旧单会话记录自动迁移
- [x] A21 AI 回复 Markdown 渲染：`model/Markdown.ets` 轻量解析（标题/列表/代码块/引用/分隔线 + 行内加粗斜体代码），`AIChat` 用 `Text/Span` 原生渲染，不引入 RichText
- [x] A22 AI「最佳专注时段」改为真实分析：`model/FocusInsight.ets` 按 `FocusRecord.startAt` 的小时聚合近 30 天专注分布，取连续 2 小时窗口排序出高效时段（含占比/样本天数）；随 `ai.chat` / `ai.insight` 的 `context` 上送，系统提示强制模型只按真实数据作答，样本不足则直说；离线兜底与建议卡片文案同步改为真实计算，删除写死的 14:00–16:00
- [x] A23 专注计时后台可靠性：新增 `model/FocusSession.ets`（会话落盘 `qf_focus_session_*`），计时以 `startAt + durationSec` 为权威时间；返回键离开页面不再丢弃计时，重新进入/冷启动按真实时间恢复；`onPageShow/onPageHide` 记录离开时长，离开 ≥1 分钟回前台弹「继续专注 / 记为中断」；补结算时结束时间按实际到点时刻；专注中通知点击改为直达 `pages/Focus`
- [x] A24 专注可信度校验：到点时若累计离开青番 ≥60 秒，不自动计入番茄，而是弹「这次专注算数吗？」（计入番茄 / 记为中断「离开青番」）；`FocusSession.awayAt` 落盘，进程被杀也能把离开时长补回；`FocusRecord.awaySec` 记录后台时长供后续统计

## B. 云端（三端互通）

- [x] B1 接入 CloudBase 云函数 `studyRoomFunctions`（env `cloud1-d5g8q89yd66340db4`），新增 `CloudFnService`
- [x] B2 自习室房间：创建 / 我的房间 / 按房间号加入 / 退出 / 解散（`CloudRoomService`）
- [x] B3 房间留言 + 回复（`CloudCommentService`，按 `parent_id` 组树展示）
- [x] B4 账号打通：登录/注册改走 `auth.login` / `auth.register`（与 Web/小程序同一套账号）
- [x] B5 房间内计时：`Focus` 房间模式（标题=房间名、完成后询问是否继续）；房间成员弹窗
- [x] B6 房间成员排行展示「专注时长」（本人本机累计；上报接口 `focus.record` 已预留）
- [x] B7 接入真实 AI（B 方案）：云函数新增 `ai.chat` / `ai.insight`（OpenAI 兼容，密钥走云函数环境变量 `AI_BASE_URL`/`AI_API_KEY`/`AI_MODEL`）；前端新增 `CloudAiService`，`AIChat`/`Stats`/`Home` 接入并保留离线回退
- [x] B8 AI 用量治理：`ai_usage_self` 表 + 云函数每人每日配额（`AI_DAILY_LIMIT`）+ 频率限制（`AI_MIN_INTERVAL_MS`），超限返回 `AI_QUOTA_EXCEEDED`/`AI_RATE_LIMIT`
- [x] B9 AI 计划联动待办：`ai.chat` 支持 `wantPlan` 返回结构化 `todos`；`AIChat` 自动写入待办列表；聊天记录本地持久化 + 一键清空
- [x] B10 自习室升级：**一人一室**（create/join 校验）、`focus.record` 上报房间专注时长、`room_members_self.focus_minutes` 排名、`room.kick` 房主长按移出、分享邀请（复制文案 + 首页剪贴板弹窗）、房主解散 10s 二次确认
- [x] B11 自习室规则升级：新增 8 位**加入码**与**每日最低专注时长**（`rooms_self.join_code`/`daily_min`）；`focus.start` 标记正在专注、`focus.record` 累加当日；**许愿墙**（留言需当日达标 `NEED_FOCUS`）；**`room.settle` 每日定时结算**（未达标移出、达标累计连续/共专注天数）；房间页按图重设计（加入码/正在专注中/当前排名/成员卡片）
- [x] B13 邮箱密码鉴权：云函数新增 `auth.email.login`（邮箱+密码登录）与 `auth.email.register`（邮箱验证码+密码+昵称注册，成功即签发 token）；兼容旧版「验证码登录」自动创建的无密码账号，注册时可直接补设密码；旧 `auth.email.sendCode/verify` 保留
- [x] B12 AI RAG 规则细化：云函数新增 `knowledge.js`（16 条青番规则 + 中文 bigram 检索，零依赖零成本），`ai.chat` / `ai.insight` 按提问注入命中的规则到 system prompt，并回传 `refs`；`ai.chat` 支持模型输出结构化卡片（`ticket` / `activity` / `notice`），云函数做白名单与长度收敛

## C. Web / 小程序端（功能与鸿蒙一致）

- [x] C1 引导 / 登录注册（手机号+密码，与鸿蒙同一套账号）
- [x] C2 今日待办（概览 / 挑战 / AI 建议 / 增删改 / 拖动排序 / 删除）
- [x] C3 专注计时（圆环 / 时长预设+自定义 / 开始暂停 / 背景三色 / 白噪音 / 提前退出原因 / 完成）
- [x] C4 成长体系（等级 / 经验 / 签到 / 连续 / 番茄园 / 徽章 / 3D 奖章 / 编辑资料）
- [x] C5 统计（日 / 周 / 月、数据卡、AI 洞察、时间轴）
- [x] C6 自习室（房间增删改、按房间号加入/退出、留言+回复、房间内计时、成员排行）
- [x] C7 外观主题（4 套即时切换）与桌面小组件（等价展示）
- [x] C8 AI 助手（对话 + 建议）
- [x] C9 小程序：与 Web 同构（`wx.cloud.callFunction`，OPENID 身份）

## D. 待办 / 后续

- [x] D12 重新部署云函数 `studyRoomFunctions`：已部署（函数 `ModTime = 2026-12-03 15:12`，晚于本地 `index.js/ai.js/package.json/auth.js`），`data.saveProfile` 字段级合并、`knowledge.js`、AI 结构化卡片、`auth.email.*`、`room.get` 昵称均已生效
- [x] D11 云端建表脚本补齐（2026-12-03）：`cloudfunctions/studyRoomFunctions/schema.sql` 重写为完整 6 张表（新增 `rooms_self.join_code`(UNIQUE)/`daily_min`、`room_members_self` 的 `focus_minutes`/`today_minutes`/`today_date`/`streak_days`/`total_days`/`last_met_date`/`focusing`/`last_active_at`/`updated_at`、`user_data_self`、`ai_usage_self`）；已有库按 `migrate-2026-12-03.sql` 逐条补列（含旧 `room_id CHAR(36)` → `VARCHAR(32)`、旧房间加入码回填）。本环境已应用（2026-12-04）：`schema.sql` 已与线上完全一致（7 张表，含 `email_codes_self`；`users_self.phone` VARCHAR(128) NOT NULL；`rooms_self.room_no` 无默认、`join_code` UNIQUE、`daily_min` 默认 30；`room_members_self.room_id` VARCHAR(32) 且含 `nickname`/`focus_days`；`user_data_self` 以 `user_id` 为主键、LONGTEXT）；`migrate-2026-12-03.sql` 新增第 6 节补齐；其它环境按迁移脚本逐条执行
- [~] D10 微信一键登录（已实现后移除）：曾完成鸿蒙端 `@tencent/wechat_open_sdk` 取 code + `EntryAbility` 回调 + 云函数 `auth.wechat` 换 openid/unionid 自动建号 + `users_self` 迁移脚本。**因无「移动应用」AppID 而整体移除**（手上的 `wx9c484b1a94cd76ba` 是**小程序** AppID：微信只允许移动应用 AppID 拉起授权页，`sns/oauth2/access_token` 也不接受小程序 AppID）。恢复要点：重新 `ohpm i @tencent/wechat_open_sdk`、`module.json5` 加 `querySchemes: ["weixin"]`、登录页加入口、云函数加 `auth.wechat` + `WECHAT_APP_ID`/`WECHAT_APP_SECRET`。**数据库的 `wx_openid`/`wx_unionid` 列与 `phone`/`password_*` 可空已保留**，无需重做迁移
- [x] D9 暂时移除注册验证码：`Login` 去掉验证码输入行/获取验证码按钮/`startCountdown()` 及 `code`/`sending`/`countdown` 状态，`doRegister()` 不再校验演示码；恢复时见 D4
- [ ] D8 专注中实况窗（灵动岛）：`NotifyService.updateFocusLiveView()` 已落地，待办——① 在 AGC 申请「实况窗」权益（未开通会自动降级为普通倒计时通知）② 后台被冻结时结束检测（需 `reminderAgentManager` 或后台长时任务）。**现状**：`FocusSession` + 首页状态条 + 冷启动补结算已覆盖「回到前台/重进 App 补算」，但「进程被杀时仍准点发完成通知」仍未解决
- [x] D7 专注完成通知栏通知：`NotifyService`（发布/取消/系统授权）+ `Notify` 页开关持久化 + 免打扰时段；已完成——`Notify.ets` 的「开始/结束时间」接入 `TimePickerDialog`（24 小时制），选择后写回 `quietStart/quietEnd` 并 `commit()` 持久化，`AppState.inQuietHours()` 据此判断
- [x] D6 【原 C1】云函数 `focus.record` 与成员专注时长：`room.get` 已返回 `focus_minutes` / `today_minutes` / `streak_days` / `total_days` / `focusing`，`room_members_self` 相关列已在线上库使用。**仅剩 `nickname`，见 D5**
- [x] D5 【原 C2】房间成员真实昵称：云函数 `room.get` 已按 `user_id` join `users_self.username` 回填 `members[].nickname`（已随 2026-12-03 部署上线）；客户端 `Focus.loadRank()` 继续兼容，缺失才回退「用户 …末6位」
- [~] D4 【原 C3】注册验证码：已被**邮箱验证码登录**替代（三端上线，`auth.email.sendCode/verify`，真实 SMTP 发信）；如仍要手机号短信验证码再单独恢复（微信登录见 D10）
- [x] D3 【原 C4】专注统计上云：`service/CloudDataService.ets`（`data.pull` / `saveTasks` / `saveRecords` / `saveStats` / `saveProfile`）已接通，`AppState.syncFromCloud()` / `saveStats()` 已在用
- [x] D2 【原 C5】清理无入口页面：`pages/Rank.ets`、`pages/StudyRoomFocus.ets` 已删除并从 `main_pages.json` 移除；同一轮清理了另外两个零引用孤儿页 `pages/AddTask.ets`、`pages/AIAssistant.ets`（文件与注册均已删除），当前注册页与目录一致
- [x] D1 【原 C6】云函数 `listMine` 的 `member_count` 修正（改为 `select("room_id,user_id")` 避免整行去重）；同时修复 `room.create` 的 `room_no` 唯一冲突（生成唯一 6 位房间号）
