# 青番 · PROGRESS

## 概览

- 阶段：功能开发完成，已接入 CloudBase（三端互通），命令行构建通过。
- 构建：`hvigorw assembleHap --no-daemon` → `BUILD SUCCESSFUL`。
- 产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`。

## 进度记录

### 2026-12-09

- **主题「深夜墨」改为「薄暮紫」**：`Types.ets` 的 `dark` 主题改为紫色系（与小程序一致）——`name: 薄暮紫`，`bg #F5F2F9 / surface #FFFFFF / surface2 #ECE6F4 / ink #38304A / ink2 #8B7FA0 / ink3 #BEB3CE / leaf #8E7CC3 / leafDeep #6E5CA6 / leafSoft #E6DEF3 / line #E8E1F0` 等；`key` 仍为 `dark`，旧存档主题选择不受影响。文档 `DESIGN.md` / `PRD.md` 同步。
- **Web 端与三端原型同步「薄暮紫」**：`qingfan(web)` 的 `store.js` / `app.css` / `app.html` / `README.md`，以及 `design/{index,web,miniprogram}.html` + `design/README.md` 的 dark 主题名称与配色全部改为紫色系，与鸿蒙 / 小程序一致。
- **修复首页「回到专注」点击无反应**：`Home.onHomeTop()` 原先只认 `router.getState().path === 'pages/Home'`，path 形态不同/取状态异常时静默返回。改为兼容 `pages/Home`、`Home`、`/Home` 结尾；用户主动点击时不再做 path 判断，直接 `pushUrl`，失败才 Toast。
- 构建：`assembleHap` → **BUILD SUCCESSFUL**。

### 2026-12-08

- **D7 免打扰时段可自定义**：`Notify.ets` 的「开始时间 / 结束时间」由空回调改为 `TimePickerDialog`（24 小时制），选择后写回 `quietStart/quietEnd` 并 `commit()` 持久化（`qf_notify`），`AppState.inQuietHours()` 据此抑制通知；选择后弹 Toast 回显。
- **D2 孤儿页清理**：删除 `pages/AddTask.ets`、`pages/AIAssistant.ets`（全项目零引用）并从 `main_pages.json` 移除；`Rank`/`StudyRoomFocus` 此前已删，当前注册页与目录一致（19 个）。
- 文档校正：`TASKS.md` 按实勾选 D7/D5/D12/D2，D4 标注「已由邮箱验证码替代」；`REVIEW.md` 更新成员昵称、schema、孤儿页、身份（邮箱）；`PROGRESS.md` 补本条目。
- 构建：`assembleHap` → **BUILD SUCCESSFUL**（24s）。

- **登录 / 注册分离（邮箱 + 密码）**：
  - 云函数 `auth.js` 新增 `emailLogin`（邮箱+密码校验，`NO_ACCOUNT`/`NO_PASSWORD`/`BAD_CREDENTIALS`）与 `emailRegister`（6 位验证码 + 密码≥6 + 昵称≤12，`EMAIL_EXISTS`/`CODE_*`；兼容旧验证码登录自动创建的无密码账号，可直接补设密码）；`index.js` 注册 `auth.email.login` / `auth.email.register`，已部署并实测（`NO_ACCOUNT` / `NO_CODE` 正常）。
  - 鸿蒙端 `Login.ets` 改为仅「邮箱 + 密码」登录；新增 `pages/Register.ets`（邮箱、验证码(60s)、昵称、密码、确认密码、协议），注册成功即登录；登录页「没有账号？立即注册」`pushUrl` 到注册页；`Login.onPageShow` 检测到已登录自动退出，注册后连带回到发起登录的页面。
  - `CloudAuthService` 新增 `loginEmail` / `registerEmail`；`main_pages.json` 注册 `pages/Register`。
  - 构建：`assembleHap` → **BUILD SUCCESSFUL**。
- 白噪音（雨声 / 森林）接入：小程序 `InnerAudioContext` 播放 `audio/{rain,forest}.mp3`（同一上下文切源、循环、音量 0.6、切后台暂停、来电中断、音频异常不影响计时）；鸿蒙 `AVPlayer` 播放 `rawfile/{rain,forest}.mp3`（单实例锁、切源释放重建、`prepared` 后设置 loop/volume）。素材用 ffmpeg 压缩：雨声 64kbps 单声道约 78KB；森林裁剪 30 秒（64kbps 单声道）约 240KB；小程序主包约 1.75MB。其它音效（海浪）暂无素材。
- 小程序端专注「离开检测」：`pages/focus` 增加 `onHide/onShow` 累计离开时长（`awaySec`，以 `startTs` 为准追平计时，后台挂起不影响剩余时间）；离开 ≥60s 回前台弹「这段时间算专注吗」（继续专注 / 记为中断）；到点时若累计离开 ≥60s 不再自动计入番茄，改为「计入番茄 / 记为中断（离开青番）」；专注中 `wx.setKeepScreenOn` 降低锁屏挂起。`FocusRecord` 增加 `awaySec`。平台限制：小程序无法读取其它 App 使用情况，只能基于前后台时长让用户自证。

### 2026-12-04

- 数据库补齐（`cloudfunctions/studyRoomFunctions`）：
  - `schema.sql` 重写为与线上完全一致的 **7 张表**：新增 `email_codes_self`；`users_self.phone` 改 `VARCHAR(128) NOT NULL`（邮箱登录复用）；`rooms_self.room_no` 去掉默认值、`join_code` 加 `UNIQUE`、`daily_min` 默认 30；`room_members_self.room_id` 统一 `VARCHAR(32)` 并补 `nickname`/`focus_days`；`user_data_self` 改为 `user_id` 主键 + LONGTEXT。
  - `migrate-2026-12-03.sql` 修正第 3 节 `user_data_self` 结构，并新增第 6 节补齐：`phone` 放宽、建 `email_codes_self`、成员昵称/专注日历列、`daily_min` 默认值、`room_no` 去默认、user_data 转 LONGTEXT；另加 1.3a join_code 去重语句（防建唯一索引时报 1062）。
  - 本环境 `cloud1-d5g8q89yd66340db4` 已执行：加 `uk_rooms_join_code`、`room_members_self.room_id`→`VARCHAR(32)`、`rooms_self.room_no` 去默认、`user_data_self` 四列转 LONGTEXT；新脚本对现有表执行 `CREATE IF NOT EXISTS` 语法校验通过。

### 2026-12-03

- D11：重写云端建表脚本，新环境可一键还原线上结构。
  - `schema.sql`：由 4 张表（`users_self` / `rooms_self` / `room_members_self` / `comments_self`）补成 6 张——`rooms_self` 加 `join_code`(CHAR(8), UNIQUE) 与 `daily_min`；`room_members_self` 加 `focus_minutes`/`today_minutes`/`today_date`/`streak_days`/`total_days`/`last_met_date`/`focusing`/`last_active_at`/`updated_at`，`room_id` 改 `VARCHAR(32)`；新增 `user_data_self`（tasks/records/stats/profile 用 LONGTEXT，避免个别脏字段导致整次保存失败）与 `ai_usage_self`（`used` 列，唯一键 `user_id+usage_date`）。
  - 新增 `migrate-2026-12-03.sql`：供已有库逐条补列（每条独立语句，1060/1061 可忽略），含旧 `room_id CHAR(36)` → `VARCHAR(32)` 与旧房间 `join_code` 回填（MD5 前 8 位，幂等）。
  - 脚本与 `index.js` / `auth.js` / `data.js` / `ai.js` 实际读写的表、列、唯一键逐项核对过；未改云函数逻辑。迁移脚本需在各环境执行一次（运维动作）。
  - 实测坑：CloudBase「SQL 编辑器」一次只向服务端提交一条语句，整段粘贴会在第二条 `ALTER` 处报 `1064 near 'ALTER TABLE ...'`。`migrate-2026-12-03.sql` 已改为逐条编号（去掉 `AFTER` 子句），`schema.sql` 头部也注明「逐个 CREATE TABLE 执行」。
- 文档同步（只改文档，不动代码），消除「文档说没做、其实已做」与「代码已改、文档还写老行为」两类偏差：
  - `TASKS.md`：D 区原 C1–C6 与 §C 编号冲突，统一改为 D6–D1；据实勾选 C1（`focus.record` + 成员专注时长已上线）、C4（专注统计已上云），C2/C3/C5 分别降为 D5/D4/D2；D8/D7 补现状说明；新增 D11（`schema.sql` 补齐 `join_code`/`daily_min`/成员统计列/`user_data_self`/`ai_usage_self`）与 D12（重新部署 `studyRoomFunctions`）。
  - `PRD.md`：FR-4 与验收 3.1 的「点通知回今日」改为「点通知保持当前页面栈、冷启动补到成果页」；页面清单标注 `Rank` / `StudyRoomFocus` 已无入口。
  - `ARCHITECTURE.md`：补齐首屏分发（`index > 1` 时 `back()` 回恢复页 + 1.2s 兜底）、待办模式完成卡流程、`qf_complete_pending_<userKey>` 落盘、完成通知不带 `qfPage`、`EntryAbility.routeTo` 的完成页保护；组件表新增 `model/CompletePending.ets`。
  - `DATA_MODEL.md`：`RoomMember` 注明专注时长已返回、仅 `nickname` 待补；§3.2 云表待办改为「已实现 + 仍缺 nickname / schema 列」；存储表新增 `qf_complete_pending_<userKey>`。
  - `DESIGN.md`：专注页补充「完成卡（再来一轮 / 完成）」与首页状态条交互。
  - `REVIEW.md`：P1 收窄为「成员昵称」；P2「专注统计未上云」标记已解决；新增 `schema.sql` 落后、死页面两项并指向 D11/D2；三端存储说明改为鸿蒙已通过 `data.*` 云备份。

### 2026-10-19

- 修复「后台到点后点通知回 App，完成页被待办顶掉」：
  - 根因：`NotifyService.publishFocusDone` 的通知 wantAgent 带 `qfPage=pages/Home`，点通知 → `EntryAbility.onNewWant` → `routeTo` → `pushUrl(Home)`，直接把刚弹出的 Complete 盖住，用户看到的就是待办页。
  - 通知不再跳页：`publish` 增加目标页参数，完成通知传空串（只把应用切回前台、保持当前页面栈），「发送测试通知」仍回首页；`EntryAbility.routeTo` 再加一道保护——栈顶是 `pages/Complete` 时忽略任何外部跳转。
  - 冷启动兜底：新增 `model/CompletePending.ets`，`finishFocus(true)`（任务模式）把结算结果（任务/时长/离开时长/经验）落盘；点「完成」、点「再来一轮」、记为中断时清除。`Index` 启动时若有待展示结果就直接进 `pages/Complete`，`Complete` 再从盘里补参数（router 参数在进程回收后会丢），返回键统一回首页。
- 修复「完成页（Complete）闪一下就回首页」：根因是 **鸿蒙默认开启页面栈恢复**（router 的 `recoverable`）。在 App 外到点、进程被系统回收后重进，系统会把上次的 `[Home, Complete]` 栈恢复回来，同时 `loadContent` 又把 `pages/Index` 压在最上面；Index 400ms 后的 `router.replaceUrl(goTo)` 替换的正是栈顶，于是完成页被顶成首页。
  - 第一版用 `getState().path` 判断，遇到 path 拿不到时会直接跳过跳转 → 卡在品牌页。
  - 现在改看 `getState().index`（从 1 起算）：`>1` 说明下面还有恢复的页面，直接 `router.back()` 退回去（卡片有目标页则 `replaceUrl(target)`）；`=1` 才按首屏分发。另加 1.2 秒最终兜底：还停在 Index 就强制 `replaceUrl(goTo)`，不可能再卡死；启动时打 `Index launch: stackIndex=…` 的 HiLog 便于复核。
- 修复「完成专注后直接跳首页」：任务模式完成时不再 `router.replaceUrl(Complete)` 自动导航，改为在本页弹完成卡（🎉 专注完成 / 本次 X 分钟 · 番茄 +1 · 经验 +20），按钮「再来一轮」（重置本轮并允许重新持久化）/「完成」（进成果页，路由失败兜底回首页）；完成卡上按返回键等同「完成」。
- 顺手修结算写盘竞态：`finishFocus` 原来先 `pauseTimer()`（内部 `persistSession()` 写回 active）再 `clear()`，两个 Preferences 写入抢执行顺序，慢一步就会把刚结完的会话「复活」成待确认。现在 `finishFocus` 直接停表、不走 `persistSession`，并给 `persistSession` 加 `settled` 保护。
- 修复「完成提示弹出后没点按钮就回首页、且没有离开提示」：
  - 根因一：首页 `onPageShow` 又 `pushUrl(Focus)` 一次，与冷启动的自动恢复叠成两层专注页；被覆盖/销毁的那一层在 `aboutToDisappear` 里走 `running=false` 分支把会话 `clear()` 掉，上层再恢复就只剩空白专注页，用户一返回就是首页且看不到任何提示。
  - 对策：首页不再二次自动跳转，改为底部「专注状态条」（专注进行中 · 剩余 / 已暂停 · 剩余 / 已到点，点这里确认），点击才进 `pages/Focus`；30 秒随首页定时器刷新。
  - 根因二：`Focus.aboutToDisappear` 只要 `running=false` 就清会话，到点待确认（`showFinishCheck`）和暂停都会被误清。改为新增 `settled` 标记，只有 `finishFocus` 真正结算后才清；暂停/待确认会话保留，重进仍能恢复。
  - `awayPanel` 的「记为中断」直接按「离开青番」结算，不再绕到退出面板（那里的主按钮是「后台继续」，容易点错）。
- 专注回访与防丢（用户反馈三连修）：
  - 重进 app 落回首页、看不到完成/离开提示：新增 `Home.resumeFocusOnLaunch()`（冷启动）/ `checkFocusOnReturn()`（回前台），检测到 `FocusSession` 仍在跑就自动回 `pages/Focus`，由 `applySession` 走同一套 `onDue(true)` 到点确认；未到点但本次离开 ≥1 分钟也回专注页弹「欢迎回来」。离开提示用 `AppStorage qfFocusAwayPrompted` 去重，避免从专注页返回首页被反复弹。
  - 返回键 / 侧滑返回无提示、计时却还在后台跑：`Focus` 新增 `onBackPress()`，专注已开始就先弹确认；面板改为「后台继续（保留计时 + 通知栏倒计时）」/「提前退出（记一次中断）」，结算跳转用 `allowBack` 放行，避免二次拦截。
  - 点其它任务却进入正在进行的任务：`restoreSession()` 抽出 `applySession()`，并在恢复前比对本次传入的 taskId/roomId；不一致且旧会话有剩余时间时弹「保留原专注 / 放弃并开始」，不再静默覆盖。
- 专注可信度：到点时不盲目计入番茄——`onDue()` 先看本轮累计 `awaySec`，≥60 秒就弹「这次专注算数吗？」（计入番茄 / 记为中断「离开青番」）。`FocusSession.awayAt` 落盘，进程被杀也能补回离开时长；`FocusRecord.awaySec` 随记录保存，后续可做「后台占比」统计。平台限制：鸿蒙不开放查询其它应用使用情况，所以无法直接判断用户在刷抖音，只能基于前后台时间 + 用户自证。

- 专注后台可靠性：
  - 新增 `model/FocusSession.ets`：会话写入 `qf_focus_session_<user>`，剩余时间永远由 `startAt + durationSec` 计算，JS 定时器只负责刷新界面。
  - `Focus.aboutToDisappear` 不再 `stopTimer()`：返回键离开后计时继续（通知栏实况窗由系统走时），再次进入/冷启动自动恢复并追平。
  - `onPageHide/onPageShow` 记录离开青番的时长，≥60 秒回前台弹「欢迎回来：继续专注 / 记为中断」，不再假装能监控抖音等第三方应用（鸿蒙不开放该能力）。
  - 后台补结算时 `endAt` 取 `startAt + elapsed`（到点时刻），不会记成回前台的时间；结算后不会再把已清空的会话写回。
  - 专注中通知的点击目标改为 `pages/Focus`，从其它应用一键回到计时页。

- 修复首页新手引导高亮错位（第二处）：`toRect()` 之前把「测量当时的 rootX/rootY」直接减进坐标里，先完成测量的卡片（今日挑战）在根容器偏移还没量到时被永久写死，镂空比实际卡片低约一个状态栏。改为 `onAreaChange` 只存窗口全局坐标，`spot()` 渲染时再用 `@State rootX/rootY` 换算成页面坐标，偏移晚到也会自动重算。

- 修复首页新手引导遮罩错位：原方案用「1000 宽 border」在目标处挖洞，ArkUI 会裁掉超大 border，只剩右侧一条竖向暗带。改为上下左右 4 块矩形拼镂空（`restH/restW` 防负值），目标未量到尺寸时退化为整屏压暗 + 气泡居中，不再出现 (0,0) 错位。

- 引导页按钮：右上角「跳过」改为「下一步」（逐页推进，不再一键跳过），最后一页隐藏；底部主按钮统一为非末页「下一步」、末页「完成」（回放模式同样如此，原回放模式每页都显示「完成」）。

- 「最佳专注时段」改为真实分析：新增 `model/FocusInsight.ets`（按 `FocusRecord.startAt` 的小时聚合近 30 天，连续 2 小时窗口排序，给出时段/占比/样本天数/今日最佳窗口）；`CloudAiService` 把 `focusDays`/`focusTotalMinutes`/`focusByHour`/`bestFocusSlots`/`todayBestSlot` 一并上送（补上了此前缺失的 `weekFocusMinutes`）。
- 云函数 `ai.js`：`contextText` 输出真实时段分布，system prompt 强制「时段类问题只按真实数据作答、样本不足直说」；`knowledge.js` 增加「专注时段分析口径」规则（16 条）。
- `AIChat` 离线兜底 `focusSlotReply()` 用同一套分析，建议卡片提问改为「我最容易专注的时段是什么时候？请按我的真实专注记录分析」，删除写死的 14:00–16:00。
- AI 会话升级：
  - 新增 `model/ChatModel.ets`（消息/卡片/会话类型 + 标题/时间/搜索片段/本地工单卡）与 `service/ChatSessionService.ets`（多会话持久化、当前会话、旧 `qf_ai_chat_*` 记录迁移）。
  - `AIChat` 顶栏加「＋ 新建」「🕘 历史」，历史面板支持关键词搜索（标题 + 全部消息，命中处截片段）、点切换、× 删除；清空按钮只清当前对话。
  - 消息支持 `ticket` / `activity` / `notice` 三种结构化卡片，卡片渲染在气泡内（角标 + 标题 + 键值行 + 操作条）；云端没给卡片但用户报障时本地补工单卡。
- 云函数 RAG：新增 `knowledge.js`（15 条青番规则 + 中文 bigram 检索），`ai.chat` 命中 top3、`ai.insight` 命中 top2 注入 system prompt 并回传 `refs`；`ai.chat` 解析模型输出 `todos` / `card` 两类 JSON 块并做白名单收敛。
- ⚠️ 云函数改动需在 CloudBase 重新部署 `studyRoomFunctions` 才生效；客户端未部署时会走本地 fallback（无卡片/规则的普通回复）。
- 加宽 AI 消息气泡：`bubbleMaxW()` 由 `min((屏宽-66)*0.76, 320)` 改为 `min(屏宽-72, 340)`，长回复基本占满内容区，短消息仍按内容收窄。
- 修复 AI 长回复溢出气泡/被屏幕裁切：气泡是自适应宽度，内部 `width('100%')` 会以祖先 Row 宽度（整行）为基准，导致气泡被撑到「整行 + 头像」宽。改为 `bubbleMaxW()` 计算具体 vp 上限（`min((屏宽-66)*0.76, 320)`）并传给 `constraintSize`，块级嵌套去掉百分比宽度（代码块/分隔线用具体宽度），文本加 `WordBreak.BREAK_WORD` 兜住长串英文。
- 新增 `model/Markdown.ets` 轻量 Markdown 解析器（无三方依赖）：块级 标题/段落/无序列表/有序列表/代码块/引用/分隔线，行内 `**加粗**`、`*斜体*`、`` `代码` ``；未闭合围栏、空行后的有序列表计数、列表缩进层级都做了兜底。
- `AIChat.ets` 的 AI 气泡由 `Text(m.text)` 改为 `mdBody()` 按块渲染（`ForEach` + `Text/Span`），标题分级、列表圆点/序号缩进、代码块等宽 + `surface2` 底色、引用左侧竖线、分隔线；解析结果按文本缓存在 `mdCache`，避免输入时整屏重解析。
- 构建报错 `Error Code: 00308018 Unknown Error` 排查：不是 ArkTS 代码问题——`ArkCompile.beforeTask` 用 `fs-extra.removeSync` 清旧产物，被 CodeBuddy 的 safe-delete 垫片劫持到 `genie-trash\win32-x64.exe`，该进程 `ETIMEDOUT` 后异常被 hvigor 包成 00308018。规避：构建前设 `CODEBUDDY_SAFE_DELETE_ENABLED=0`（已写入 `AGENTS.md` 构建命令）。
- 修 `service/ScreenState.ets` 真实编译错误：`commonEventManager.unsubscribe()` 返回 `void`，没有 Promise 重载，`.catch()` 报 `Property 'catch' does not exist on type 'void'`；改为 `unsubscribe(sub, (err: BusinessError) => {})`。
- 构建：`assembleHap` → BUILD SUCCESSFUL。

- 修复徽章图标不显示：BadgeIcon 的 SVG path 令牌化有误——一段数字串（如 0-6-2.5）被当成单数字 parseFloat，坐标全乱只剩小短线；新增 splitNumbers 按负号/小数点拆分为单数字令牌，离线仿真验证全部图标坐标范围正确（0~24 内）。
- 3D 金币弹窗恢复：抽成公共组件 components/CoinBadge.ets（Canvas 柱面 + PanGesture 拖动旋转，@Prop glyph 显示徽章 emoji），“我的”页徽章弹窗与 Badges 独立页详情弹窗共用；弹窗宽度统一 300。
- 构建：assembleHap → BUILD SUCCESSFUL。

- 徽章弹窗改为视频样式的 3D 彩虹奖章（CoinBadge.ets 重写，后于同日改为稀有度配色）：正面 16 段彩虹风车环（红橙黄绿蓝紫，内外弧错开 twist 形成漩涡）+ 白色币心 + 徽章 emoji + 左上高光；侧面 12 条暗色彩带随倾斜露出；自动摆动 ±30°（setInterval 33ms，angle=30·sin(t)），拖动检视同样限制 ±30°，拖动时暂停自动摆动；两个弹窗文案改为「徽章自动旋转 · 可拖动检视」。Python 离线渲染预览确认视觉效果后构建通过。

### 2026-10-11

- 徽章样式对齐小程序端（design/miniprogram.html）：
  - 新增 `components/BadgeIcon.ets`：Canvas 重绘小程序 const I 的线性描边图标（flame/leaf/star/trophy/lock），24×24 viewBox 坐标 + stroke 随尺寸缩放 + 圆角端点，替代 emoji。
  - `BadgeItem` 新增 `iconKey` 字段；`BADGE_CATALOG` b2 由「番茄丰收/🍅」改为小程序的「森林新芽/🍃 · 种下第 1 棵树解锁」；`AppState.copyBadges` 同步该字段，新增 `reconcileBadges` 兼容旧存档（补 iconKey、校正 b2 名称，不触碰解锁进度）。
  - `Me.ets` 徽章条：24px 图标、未解锁卡片整体 0.5 透明度 + 右下角 12px 锁标；徽章弹窗由「旋转金币 Canvas」改为小程序样式的 56×56 圆角 18 图标块（goldSoft/surface2）+ 状态胶囊 + 知道了按钮，删除金币绘制代码。
  - `Badges.ets` 独立页同步：卡片对齐小程序（圆角 16 / 间距 12 / 锁标 / 已获得 flame→tomato 其余→leafDeep、未解锁 ink3），新增详情弹窗；解锁条件保持不变。
  - 构建：`assembleHap` → BUILD SUCCESSFUL（注意：组件属性不能命名为 `size`，与内置通用属性冲突，已用 `iconSize`）。
  - 解锁条件按描述语义重排：b1 连续 7 天 → streak≥7；b2 森林新芽 → 累计番茄≥10（种下第 1 棵树）；b3 专注达人 → 累计专注≥100 小时（新增 totalFocusMinutes()）；b4 月度冠军 → 暂无排行系统，沿用「今日完成挑战目标」。

### 2026-09-19

- 引导页改为横向滑动轮播（Swiper + 动画 + 可点圆点）。
- 登录页补叶子背景装饰、Logo 摇摆动画；后续加入注册。
- 修复 `Focus` 倒计时未启动的 bug；切换时长重置计时基准。
- `WidgetPicker` 按原型重写为整屏预览；修复切换尺寸错位。
- 次级页（ThemePicker/Badges/Notify/EditProfile/AIAssistant）统一主题令牌（原写死浅色，深色主题穿帮）。

### 2026-09-20 ~ 09-21

- 首页待办：`List + onItemDragStart/onItemDrop` 实现长按拖动排序；`@State tasks` 驱动刷新。
- 专注背景改为「天空 / 晨雾 / 夕阳」，色块显示对应颜色；新增开始/暂停。
- 待办支持添加时长（预设 + 自定义）。
- 签到规则：文案与实际奖励一致；点击即时刷新；连续 = 签到且专注≥10min；森林 = 每 10 番茄 1 棵树；提前退出记录原因。
- 新增新手引导（启动引导回放 + 首页高亮气泡）。
- 桌面小组件：修复 4×4 溢出、删除图标网格、修复切换尺寸错位；「添加到桌面」改走 `formProvider.openFormManager`。
- 项目推送到 GitHub：`https://github.com/mufeng661/qingfan_HarmonyOs`。

### 2026-09-22 ~ 09-23

- 接入 CloudBase：写入 `.opencode.json`（MCP）、安装 `@cloudbase/cli`、登录并设置环境。
- 访客模式：游客可用待办+计时；AI/统计/自习室需登录；自习室曾设「专注满 25 分钟」后取消。
- 自习室改为对接三端共用云函数 `studyRoomFunctions`：房间列表/创建/按房间号加入/退出/解散、房间留言+回复、房间内计时、房间成员弹窗。
- 登录/注册改走云函数 `auth.login`/`auth.register`（与 Web/小程序同一套账号）。
- 业务数据按手机号隔离存储；退出登录保留账号数据，登录后 `loadBusinessData()` 恢复（番茄/时长/已加入自习室）。
- 底部导航删除「排行」标签（排行移入自习室计时界面的「房间成员」）。
- 房间成员排行展示专注时长（本人本机累计；`focus.record` 上报已预留，云函数未支持时自动忽略）。

### 2026-09-30

- 修复云函数 `room.create` 失败：线上 `rooms_self` 实为 `id`(bigint 自增 PK) + `room_no`(varchar 唯一非空) 双列结构，旧代码只写 `id`、漏写 `room_no`，触发 `Field 'room_no' doesn't have a default value` / `Duplicate entry '' for key 'uk_rooms_room_no'`。改为**生成唯一 6 位 `room_no` 写入**，并让 `room.get` / `room.listMine` / `room.join` 以 `room_no` 作为 `id` 下发（房间号语义由 UUID 改为 6 位数字）。
- 修复 `room.listMine` 的 `member_count` 恒为 1：`.in("room_id", …)` 只选 `room_id` 时，同房间多行内容完全相同被整行去重；改为 `select("room_id,user_id")` 后计数正确（App 端 `room.get` 兜底可移除，暂留无害）。
- 云函数 `studyRoomFunctions` 源码纳入本地管理（`index/cloudbase/auth/token/password/utils` + `schema.sql`）；确认该环境（`cloud1-d5g8q89yd66340db4`）当前账号**已可访问与部署**。
- 部署要点：`tcb fn code update` 需在函数目录内执行（否则按 `functionRootPath`=当前目录打包），`--deployMode zip` 在含依赖时超 1.5MB 上限，改用**不含 `node_modules` 的源码包**走 ZIP base64（云端按 `InstallDependency` 安装依赖）。
- 联调通过：`room.create → room.get → room.join → comment.add → comment.list → room.listMine → room.delete` 全链路正常，中文名/留言入库与回读无误；联调数据已清理。
- 自习室房间号支持复制：房间卡片与留言弹窗均加复制入口（`@kit.BasicServicesKit` 剪贴板 + Toast）；创建成功后自动复制房间号；加入弹窗文案改为「6 位数字」。
- 自习室房间卡片重排：文字（房间名/房间号/人数/开始自习）左对齐、图标（💬 标题行右、📋 房间号行右）右对齐；删除/退出由卡片按钮改为**列表左滑**（`List + ListItem.swipeAction`，露出「解散 / 退出」后走二次确认弹窗）。

### 2026-10-01

- **AI 接入真实大模型（B 方案）**：云函数新增 `ai.chat` / `ai.insight`（`ai.js`，OpenAI 兼容 `/chat/completions`，Node 内置 `https`；密钥只存云函数环境变量 `AI_BASE_URL` / `AI_API_KEY` / `AI_MODEL`，客户端零密钥）。
- 前端新增 `service/CloudAiService.ets`（组装真实上下文：昵称/今日专注/番茄/连续/打断原因/待办），`CloudFnService.call` 支持自定义 `readTimeout`（AI 用 60s）。
- `AIChat`（对话 + 建议卡）、`Stats`（AI 洞察）、`Home`（AI 建议卡）接入真实模型，**未登录或调用失败时回退本地文案**；删除原先写死的假洞察/假建议。
- 已在云函数配置 AI 环境变量（DeepSeek：`AI_BASE_URL`/`AI_MODEL=deepseek-chat`/`AI_API_KEY`/`AI_TIMEOUT_MS`）、函数超时提到 **60s** 并部署；联调通过：`ai.chat` 与 `ai.insight` 均返回真实模型回复（含用户数据上下文），未登录返回 `NO_USER`。
- **AI 用量治理**：新增 `ai_usage_self` 表（`user_id`+北京时间日期唯一，列名 `used` 避开 rdb 的 `count` 聚合冲突），云函数 `ai.js` 加**每人每日配额**（`AI_DAILY_LIMIT`，默认 50）+ **频率限制**（`AI_MIN_INTERVAL_MS`，默认 8s），超限返回 `AI_QUOTA_EXCEEDED` / `AI_RATE_LIMIT`；前端 `AIChat` 直接提示，`Stats`/`Home` 静默回退。DB 异常 fail-open。已部署并实测通过。
- **AI 聊天记录**：`AIChat` 对话（问 + 答）本地持久化（`Store`，按账号 `qf_ai_chat_<userKey>`，保留最近 200 条），进入页面自动恢复；顶栏「🗑」可一键**清空记录**（`promptAction.showDialog` 二次确认）。
- **AI 计划 → 待办联动**：`ai.chat` 支持 `wantPlan`（用户消息含「计划/规划/安排/清单/制定」等触发），云函数要求模型在回复末尾输出 ```json``` 计划块并解析为 `todos`（title/durationMin/difficulty）；`AIChat` 收到后**自动写入待办列表**并提示「已添加 N 个待办」，建议卡新增「制定今日计划」。
- **统计时间轴改真实数据**：`Stats` 的「今日完成时间轴」只取当日真实专注记录（`AppState.records`），移除写死的演示时间轴；无记录时显示空状态「今天还没有完成记录」。
- **导航与统计改版**：底部导航由 4 项改为 5 项（今日/自习室/**时间轴**/**数据**/我的）；原「统计」页改为**时间轴页**（`Stats`，日/周/月切换，展示真实专注记录，空状态提示）；新增**数据页**（`DataStats`）：累计专注卡（次数/累计时长/日均时长）、当日专注卡（实时日期/次数/时长）、**专注时长分布（饼图，按任务占比，日/周/月切换）**、**月度专注统计卡（标题带年月 + `🗓`/`‹`/`›`；折线/面积图：纵轴多级刻度用 Text、横轴列出每一天并可横向滑动；`🗓` 打开**居中热力图弹窗**[真实日历排布、空白格留空、绝对色阶、<1h 标注 `<1h`]）**、本月打断原因分布（横向条）、AI 洞察。图表文字一律用 ArkUI `Text`（Canvas 的 `fillText` 不渲染），Canvas 只画图形；数据取本地真实统计（按账号隔离）。
- **首次引导优化**：首页新手引导按登录状态自适应——游客不显示需登录的「签到/挑战」，只讲「待办 / AI / 底部导航」；修正底部导航过时文案（排行 → 时间轴 / 数据）；引导延迟到布局测量后再弹出，修复高亮/气泡错位。
- **新账号引导待办**：新账号（含游客）首次进入待办页种入 4 条引导待办（作用 / 添加 / 删除 / 开始），登录账号只种一次（`qf_tasks_seeded`）。
- **自习室升级**：后端「一人一室」（`room.create`/`room.join` 校验，返回 `ALREADY_IN_ROOM`）、新增 `focus.record`（房间模式完成番茄累加 `room_members_self.focus_minutes`，成员按此排名）与 `room.kick`（房主移除成员）；前端房间卡片显示「我的专注 X 分」并支持分享（复制含加入码文案）、`Focus` 成员榜按专注时长排名且房主可长按成员移出（二次确认）、房主解散需二次确认 + 10s 倒计时、`Home` 读剪贴板命中分享文案弹出邀请加入弹窗（加入预填房间号）。
- **自习室页改版**：`StudyRoom` 按状态切换——无房间时只显示「加入 / 创建」卡片；有房间时直接内联显示房间信息与**成员专注排行**；待办模式完成的专注时长也计入本人所在自习室（`Focus.reportToMyRoom`，一人一室取当前房间）。
- **自习室规则升级（按图）**：新增 **8 位加入码**（`rooms_self.join_code`）与**每日最低专注时长**（`daily_min`，默认 30、0=不设限，`room.join` 房间号/加入码皆可）；`focus.start` 标记「正在专注中」、`focus.record` 累加当日；留言需当日达标（`NEED_FOCUS`）；**`room.settle` 每日定时结算**（云函数定时触发器 `dailySettle` 每天 00:05：达标累计 `streak_days`/`total_days`，未达标移出、房主除外）。房间页按图重设计：房间名 + 加入码、正在专注中人数、当前排名、成员专注卡片（今日已专注/连续/共专注/累计分钟），并删除「开始专注」按钮、留言入口由「许愿墙」改回「留言」。已部署并联调（含定时结算验证）。

### 2026-10-12

- **等级经验体系升级（三端同步）**：每升一级所需经验递增——公式 `expForLevel(n) = 200 + (n-1) * 100`（L1→L2: 200, L2→L3: 300, L5→L6: 600, L10→L11: 1100…），替代原来固定 3000 × 1.5^(n-1)。
  - 新增 6 段等级阶段名（`LEVEL_TIERS`）：萌新叶(L1) / 成长苗(L6) / 繁茂枝(L11) / 参天木(L21) / 森林守护(L31) / 传说之森(L51)，每段有独立配色与渐变背景色。
  - **ArkTS 端**：`Types.ets` 新增 `expForLevel()` / `tierOfLevel()` / `LevelTier` / `LEVEL_TIERS`；`AppState.signInToday()`、`Focus`、`Home`、`StudyRoomFocus` 升级逻辑全部改用 `expForLevel(u.level + 1)`；`guestUser()` / `Login` 初始 `nextLevelExp` 改为 `expForLevel(1)`。
  - **Web / 小程序端**（`design/index.html`、`web.html`、`miniprogram.html`）：移除硬编码 `expMax = 3000`，改用 `expForLevel(level)` 动态计算；`handleSign` / `handleToggleDone` / `handleComplete` 新增 level-up 逻辑（`while` 循环扣减经验并 `setLevel`）；初始演示状态从 `level=12 exp=2450` 改为 `level=3 exp=150`。
- **等级卡片 UI 优化（仿小黑盒）**：三端统一将原来分散的「个人信息卡 + 经验值卡」合并为单张渐变等级卡片——深色渐变背景（按等级阶段配色）、头像 + `Lv.X` 徽章（徽章底色随阶段变化）、阶段名 pill 标签、白色经验进度条、半透明文字层级。ArkTS 端 `Me.profileHeader()` 重写（删除原 `expCard`），Web / 小程序端 `ScreenMe` 同步重写。

### 2026-10-10

- **修复徽章弹窗不显示奖章样式（小程序移植兼容）**：`Me.badgePanel` 的 3D 硬币用 `translate/scale + arc(r=1)` 画椭圆且在 `fill()` 前 `restore()`——小程序端（路径添加时烘焙矩阵）正常，鸿蒙 ArkUI Canvas（Skia，绘制时才应用矩阵）画出来只有 1px 点。改为 `ellipse()` 直接定义椭圆路径（`Me.coinPath`），不依赖 save/restore 语义。
- **修复 Home 编译错误**：`regenerateTodos` 用到 `Msg` 接口（`Store.getArr<Msg>`）但该接口是 `AIChat.ets` 页面私有定义，在 `Home.ets` 补同构本地接口。

### Web / 小程序端（`qingfan(web)` 及同构小程序）

- **功能与鸿蒙端一致**：引导、登录注册、今日待办、专注计时、成长（我的）、统计、自习室、主题、AI 助手。
- 自习室已实现：`index.html`（我的自习室/自习动态/留言板/好友的自习室）、`login.html`、`create.html`、`join.html`、`room.html`（成员 + 交流/回复/点赞/删除/分页）。
- 登录/注册与鸿蒙同一套账号（`auth.login` / `auth.register`），token 存 localStorage。
- 小程序：与 Web 同构（`wx.cloud.callFunction`），身份为微信 OPENID。
- 三端共用云函数 `studyRoomFunctions` 与同一套账号，房间/留言互通。

## 已知问题 / 依赖后端

- （已解决 09-30）云函数 `focus.record` 与成员 `focus_minutes/today_minutes/streak_days/total_days/focusing` 均已上线，真实时长排行可用。
- 仍未解决：`room.get` 的成员列表未 join `users_self.username`，成员 `nickname` 缺失，非本人显示「用户 …末6位」（见 `TASKS.md` D5）。
- （已解决 09-30）`room.create` 的 `room_no` 唯一约束冲突、`room.listMine` 的 `member_count` 恒为 1、该环境不可访问。

- 徽章配色改为稀有度阶段色（用户反馈：要视频的样式而非彩虹色）：BadgeItem 新增 tier 字段（0未解锁/1青铜/2白银/3黄金/4钻石），BADGE_TIER_GOALS 定义各徽章升阶阈值（b1 streak 7/14/30/60；b2 累计番茄 10/50/200/500；b3 专注分钟 6000/12000/30000/60000；b4 今日数÷目标倍数 1/2/3/5）；Badges.ets recalcBadges 计算并持久化；CoinBadge.ets 彩虹风车改为阶段主色/亮色交替纹路 + 阶段暗色侧面，币心图案色随阶段；弹窗胶囊显示「已获得 · 阶段名」；AppState copyBadges/reconcileBadges 同步 tier（旧存档默认按已获得=青铜）。构建 BUILD SUCCESSFUL。

- 修复徽章只向一侧转：厚度带原先固定画在币面右侧且角度取绝对值，正负角渲染相同；改为按 angle 符号镜像厚度带方向（dir=±1），厚度改为 thickness·|sin|（正对时 0），±30° 观感一致。币心美化：抽 BadgeIcon.ets 导出 drawGlyphCentered()，CoinBadge 币心改为白色渐变 + 阶段色装饰双环 + 线性描边图标（未解锁自动绘 lock），CoinBadge 的 glyph(emoji) 属性由 iconKey 取代，两个弹窗调用同步更新。构建 BUILD SUCCESSFUL（1m12s）。

- 币心图标优化：删除未解锁显示锁形的逻辑（始终显示徽章自身图案，未解锁以灰色阶段区分），图标放大至 rIn 全径，新增阶段色淡色底衬圆盘（12% 透明 face2）与柔和投影（shadowBlur 8 / offsetY 2.5）提升立体感与视觉层次。HTML 预览同步更新。构建 BUILD SUCCESSFUL（1m17s）。

- b2 徽章由「森林新芽/🍃」改为番茄主题「番茄丰收/🍅」：BadgeIcon 新增 tomato 线性图标（果身+果梗+双萼叶），badgeIconKey(b2)→tomato，条目配色 flame/tomato→番茄红；升阶阈值不变（累计番茄 10/50/200/500）。徽章弹窗新增右上角「下一等级 · X」按钮（已解锁且未满级时显示）：点击后奖章切换为下一稀有度配色预览、状态胶囊显示「下一等级 · X」，再点「返回当前等级」复原；Me.ets 与 Badges.ets 共用该交互（badgePreviewNext/previewNext 状态，打开弹窗时重置）。当前等级徽章展示保持不变（奖章颜色始终为当前 tier）。构建 BUILD SUCCESSFUL（40s）。

- 修复番茄图标乱线 + 「已获得·未解锁」矛盾文案 + 右上角按钮不显示：①tomato 果身 path 用了 s（平滑三次曲线）命令，解析器只支持 M/L/H/V/C/A/Z，s 被跳过导致果身丢失只剩萼叶乱线；重写果身为 4 段 C 命令（隐式重复）并新增左侧高光弧。②tierOf 兜底修正：旧存档 unlocked=true 但 tier=0 时返回 0 拼出「已获得·未解锁」且奖章误显灰色、按钮被 tier≥1 条件卡住；改为 unlocked ⇒ tier 夹到 1~4、未解锁 ⇒ 0。构建 BUILD SUCCESSFUL（36s）。

### 2026-10-12 · 三端等级经验体系对齐（测试 + Web 端补齐）

- 测试结论：小程序端（design/miniprogram.html）与鸿蒙端（Types.ets/Me.ets）早已完成「递进经验 + 小黑盒式等级卡片」，Web 端（qingfan(web)）仅有文字行+细进度条，为唯一缺口。
- Web 端修复：store.js nextLevelExp 由 level*300 改为 200+(level-1)*100（对齐三端，旧存档兼容）；新增 LEVEL_TIERS(6段)/tierOfLevel()/levelInfo()；defaultProfile 加 nextLevelExp 字段；app.js screenMe() 等级区由文字行改为 level-card 结构（渐变卡+头像Lv徽标+段位标签+经验条+升级提示）；styles.css 追加 .level-card* 样式。
- 三端一致性测试全通过：公式三者均为 200+(level-1)*100；6 段段名与 minLevel=[1,6,11,21,31,51] 完全一致；卡片关键元素各 6 项全部命中；离线渲染 4 场景（Lv1/7/25/游客）文案与进度宽度断言 PASS；鸿蒙端 assembleHap BUILD SUCCESSFUL 未受影响。

### 2026-10-12 · Web「我的」等级卡片修复 + 底色跟随主题

- **根因**：`app.html` 只引用 `app.css`，而上一步把 `.level-card*` 样式误写进了 `styles.css`（仅 login/room/studyroom 等页引用）。结果「我的」页等级卡片零样式渲染——正是用户截图里的深绿块 + 黑字 + 元素纵排散架。规则实际使用方只有 `app.js`，故为死代码，已从 `styles.css` 移除并落到 `app.css`。
- **底色改为跟随主题**：app.css 四套主题令牌各新增 `--lv-from / --lv-to / --lv-shadow`（青番绿 #4c7a3e→#2b4022 / 深夜墨 #36452f→#131a12 / 晨光暖 #b8804a→#5a3a1c / 静谧蓝 #5c8ba6→#1f3746）；`.level-card` 背景改为 `radial-gradient(--lv-accent-soft) + linear-gradient(140deg, var(--lv-from), var(--lv-to))`，切换主题即时改变卡片背景。
- **段位色保留为点缀**：`app.js` 移除写死的 `linear-gradient(tier.bgFrom, tier.bgTo)` 内联背景，改为注入 `--lv-accent-soft: hexA(tier.color, .34)`（新增 `hexA()` 工具）作右上角柔和光晕；Lv 徽标底色仍为 `tier.color`，段位名标签/等级信息不丢失。
- **顺带优化**：昵称包 `<span class="level-card__nick">`，`nowrap + ellipsis`，超长昵称不再把段位标签挤出卡片（原先会换行撑高）；补 `@media (max-width:430px)` 小屏压缩（头像 50 / 字号 16 / 内边距 16）；统一卡阴影 `--lv-shadow`。
- **验证**（非 mockup，跑真实页面）：临时 seed 页写入 `qingfan:onboarded/theme/profile` 后跳转 `app.html#/me`，用 Chrome headless 分别截 4 套主题的真实渲染 → `.workbuddy/theme_switch_verify_2026-10-12.png`，四色一一对应且白字可读；另出交互预览 `.workbuddy/theme_level_card_preview.html`（内联线上 app.css，含 6 段位点缀色与超长昵称用例）→ `.workbuddy/theme_level_card_preview.png`。校验脚本确认 app.css 有 24 条 `.level-card*` 规则、花括号平衡、无未定义类名。
- **未改动**：小程序端设计稿（design/*.html）与鸿蒙端（Types.ets/Me.ets）仍按段位色渲染卡片；如需三端一致可再同步（本次用户仅指向该界面）。

### 2026-10-12 · Web 端开发热刷新（LiveReload）

- `serve.js`（无依赖本地静态服务器）内置热刷新，改文件后浏览器自动更新：`fs.watch` 递归监听 `.html/.css/.js/.json/.svg`，80ms 去抖合并同批事件；页面经 SSE `/__livereload` 长连接接收。
- 分流策略：**仅 CSS 变更 → 免刷新热替换样式表**（清掉旧 `__lr` 时间戳再追加，保留滚动/表单/正在计时的专注状态）；JS/HTML 变更 → 整页 `location.reload()`（`#/` 路由与登录态保留）。右下角角标提示 1.5s 淡出，`pointer-events:none` 不拦截点击。
- 服务端自动注入客户端脚本（HTML 纯追加，已逐字节校验：磁盘 2968 → 服务 5146 → 去掉注入 2968 完全一致）；`QF_LIVE=0` 全服务关闭，`?nolive=1` 单页关闭。
- **踩坑（已修）**：①SSE 清理必须监听 `res.on('close')` 而非 `req.on('close')` —— 无 body 的 GET 在收到请求头时即算完成，`req` 会立刻 close，把刚加入的客户端马上移除，表现为事件「推送至 0 个页面」；②长连接需 `res.socket.setTimeout(0) + setKeepAlive(true)`，避免 Node 默认 `keepAliveTimeout(5s)` 掐断 SSE；③20s 心跳防中间层回收。
- **验证**：Node SSE 客户端实测收到 `css → reload` 两个事件且流不掉线；注入脚本在 vm 沙箱 + 假 DOM 中单测（热替换/不误刷新/`__lr` 不累积/角标）全 PASS；真实 Chrome 加载时服务端日志出现「页面已连接」，证明注入脚本在浏览器中确实执行。调试脚本留存 `.workbuddy/_sse_test.js`、`_client_logic_test.js`、`_inject_diff_test.js`。

### 2026-10-12 · Web 端「我的」页：移除段位标签 + 修复主题选中态不更新

- **需求①**：删掉等级卡片昵称右侧的段位药丸（截图中的「萌新叶」）。`app.js` 的 `screenMe()` 只保留 `<span class="level-card__nick">`；`app.css` 删除 `.level-card__tier` 规则并把 `__nick` 改为 `flex: 1 1 auto`（昵称独占整行、超长仍省略号截断）；段位信息仍由 Lv 徽标底色与右上角 `--lv-accent-soft` 光晕承载，未丢失。`.workbuddy/gen_theme_preview.js` 同步去掉该药丸。
- **需求②（真 bug）**：切换主题时页面配色已变，但主题按钮高亮「卡」在原主题不动。**根因**：处理器原为 `D.setTheme(th); go('me')`，`go()` 仅改 `location.hash`；当前已在 `#/me` 时 hash 不变 → 不触发 `hashchange` → `route()`/重渲染不执行 → 依赖重渲染刷新的 `.pill.is-on` 永远停留在旧主题。而 `setTheme()` 内部直接 `applyTheme()` 改 `<html data-theme>`，故配色能变、高亮不变 —— 正是用户截图（高亮在「静谧蓝」而底色是「晨光暖」）。
- **修复**：`paintThemeDots()`（原只选 `#themeDots [data-th]`）升级为 `paintThemeUI()`，选择器放宽为 `[data-th]`，一处同时覆盖侧栏圆点与「我的」页按钮；主题按钮点击处理器改为 `setTheme + paintThemeUI()` 并去掉 `go('me')`，**顺带免掉整页重渲染**（不闪屏、保留滚动位置）。`renderRoute()` 与侧栏圆点处理器同步改名。
- **验证**（跑真实 `app.html#/me`，非 mockup）：临时 `_theme_test.html` 以同源 iframe 驱动真实页面，**25 项断言全 PASS** —— 段位药丸 0 个、卡片内无段位名残留、昵称仅 1 个子元素、`ellipsis` 生效、超长昵称不再撑高/撑破卡片、初始高亮正确、点击后 hash 不变但 `data-theme` 与按钮+圆点高亮同步、连续切换 `is-on` 恒为 2、侧栏圆点反向同步、localStorage 持久化。
- **产出**：对比图 `.workbuddy/theme_fix_verify_2026-10-12.png`（初始态 vs 点击「晨光暖」后）。临时文件 `_theme_test.html` / `_shot_me.html` / `_shot_a.png` / `_shot_b.png` / `_compare.html` 均已清理。
- **未改动（范围提示）**：小程序设计稿与鸿蒙端 `Me.ets` 仍显示段位名，如需三端一致需另同步（本次用户仅指向 Web 端截图）。

### 2026-10-12 · 撤销 Web 端热刷新（LiveReload）

- 用户要求「将刚才添加的热刷新取消」。因 `serve.js` 与 `README.md` 的未提交改动 100% 属热刷新功能（已用 `git diff` 逐段确认无其它内容），直接 `git checkout -- serve.js README.md` 干净还原：`serve.js` 259 → 50 行（回到无依赖静态服务器），`README.md` 回到原版（热刷新章节整段移除）。
- 还原后 Web 目录仅剩 `app.css` / `app.js` / `store.js` 三处改动，即等级卡片与主题选中态修复，予以保留。
- **验证**：`node --check serve.js` 通过；启动服务后 ①`app.html` 不再含 `data-qf-live` / `__livereload`（计数 0）；②`/__livereload` 返回 404；③服务端返回的 `app.html` 与磁盘文件逐字节一致（3092 = 3092，确认服务端零注入）；④`app.css` 正常 200 `text/css`；⑤启动日志回到原始的「青番留言板已启动」。
- **清理**：删除 `.workbuddy` 下热刷新的 3 个调试脚本（`_sse_test.js` / `_client_logic_test.js` / `_inject_diff_test.js`）及验证截图 `live_reload_page_check.png`。
- **影响**：改完文件需手动刷新浏览器（F5）；`serve.js` 恢复为最初的无依赖 50 行版本。

### 2026-10-12 · 三端「更改昵称 / 个性签名」功能完善

**统一规格**（三端一致）：昵称必填、去首尾空格、最长 **12** 字；个性签名可空、去首尾空格、最长 **30** 字；实时字数计数（满格变红）；超限按**码点**截断；昵称为空拦截保存并提示；保存后卡片即时更新、头像跟随昵称首字、本地持久化、登录态云端同步。

- **鸿蒙端**：`Types.ets` 新增共享常量与工具 `MAX_NICK=12 / MAX_BIO=30 / cpLen() / cpCut() / firstCp()`（按码点计数与截断，emoji 算 1 个字且不会被劈成半个代理对）。`EditProfile.ets` 重写表单区：昵称/签名各加 `maxLength` + 实时计数 Row（满格转 `t.tomato`）+ `onChange` 兜底截断、`Scroll` 包裹防小屏溢出、签名 placeholder 统一为「写一句鼓励自己的话」；新增 `avatarTouched`，未手动挑头像时 `avatarSeed` 跟随新昵称首字（挑过则保留 emoji）。`Me.ets` 的 `firstChar()` 改为优先取 `avatarSeed`、退回昵称首字（按码点），让此前形同虚设的头像选择器真正生效。
- **小程序设计稿** `design/miniprogram.html`：`ScreenMe` 新增 `showToast` 通道；弹窗补头像预览、字数计数（满格变红）、输入即时按码点截断；`saveProfile` 补空昵称拦截 + 保存 toast（原实现是静默保留旧值，点了没反应）；`name/signature` 落 `localStorage`（`qf:mp:nick` / `qf:mp:bio`）实现刷新后保留；默认签名文案由「把专注，种成一片森林」统一为「把专注，种成一片番茄园」；头像 `{name[0]}` 改 `{firstCp(name)}` 按码点取。
- **Web 端** `qingfan(web)`（此前**完全没有**该功能）：等级卡片加 `id="lvCard"` + `cursor:pointer` 并绑定点击 → 新增 `editProfileModal()`（复用既有 `openModal`），含头像首字预览、昵称/签名输入、`n / 12` / `n / 30` 实时计数、空昵称拦截、回车保存、保存 toast；新增 `MAX_NICK/MAX_BIO` 与 `cpArr/cpLen/cpCut/firstCp` 工具。保存写 `profile` + 登录态 `auth.setNickname()` + `D.saveProfile()`（本地 + `data.saveProfile` 云同步），随后调 `renderRoute()` 重渲染。
- **连带修掉的 3 个真 bug**：
  1. `auth.getNickname()` 优先读会话用户对象，而 `setNickname()` 只写 `NICK_KEY` → 登录用户改完昵称界面不变。改为 `setNickname()` 同时 `patchUser({nickname})`。
  2. `screenMe()` 里游客昵称硬编码 `'游客'`，而档案里存的是「专注的你」，导致弹窗预填名与卡片显示不一致。统一为档案里的 `nickname`（`defaultProfile` 兜底改 `'游客'`，并对旧数据做一次性归一迁移）。
  3. 「退出登录」按钮用 `go('me')`，而 hash 已是 `#/me` → 不重渲染，退登后界面不更新（与主题选中态是同一类 bug）。改用 `renderRoute()`。
- **验证**（跑真实运行页面，非 mockup）：
  - Web 端：同源 iframe 驱动 `app.html#/me`，**42 项断言全 PASS**（弹窗结构/预填/计数/12 字截断/满格变色/emoji 计 1 个且不被劈开/空昵称拦截 + toast/保存后卡片与本地档案更新/刷新持久化/登录态改昵称生效且不被旧登录昵称盖住/账号档案与游客档案隔离/回车保存/退登重渲染）。
  - 小程序端：同源 iframe 驱动 `design/miniprogram.html`（点「跳过」→ 登录 → 我的 → 卡片），**33 项断言全 PASS**（含 Babel 编译 + React 渲染、计数、截断、警示色、空值拦截、保存落 localStorage、重挂载后仍保留、默认文案已统一）。
  - 鸿蒙端：`assembleHap` **BUILD SUCCESSFUL**（2m3s），产出新的 `entry-default-signed.hap`（21:31），改动文件无 WARN/ERROR。
  - 产出对比图 `.workbuddy/profile_edit_verify_2026-10-12.png`。临时测试/截图文件已全部清理。
- **遗留提示**：小程序设计稿里「把专注，种成一片森林」仍作为品牌标语出现在未登录门户与引导页文案中（属营销文案，非资料字段），未改动。

---

## 修复「三端改名 / 改签名不同步」+ 鸿蒙端改完需刷新才显示（2026-10-12 晚）

用户实测反馈 4 条：①小程序端无法修改名称与个性签名 ②鸿蒙端改完要点刷新才显示 ③Web 端同一账号的名称签名不同步 ④Web 端改完，鸿蒙端与小程序端不同步。逐条排查后**全部确认为真实缺陷**，根因如下：

**① 鸿蒙端「拉不到别人的改动」** — `AppState.pullCloud()` 只接收 `level/exp/nextLevelExp/streak/lastSignDate/signDates`，**唯独漏了 `nickname / avatarSeed / bio`**：别的端改了名字，鸿蒙端拉云端也当没看见，而且下一次 `saveUser()` 还会把自己的旧名字推回去，形成互相覆盖。已补上这三个字段的接收，并加「本地 4 秒内刚推过就以本地为准」（`AppState.lastProfilePushAt`）的回声保护；只在值真的不同时才覆盖并广播。

**② 鸿蒙端资料卡不刷新** — 两层原因叠加：
- `@State uiTick` 一直在 `+= 1`，但**从未被 `build()` 读取过**。ArkUI 只重绘「读到了该状态」的节点，不读就等于空转；
- `Text(AppState.instance.user?.nickname)` 读的是普通对象的属性，本身不可观察。
修法：`Me.ets` / `Home.ets` 各加 `@StorageLink('qfProfileTick') @Watch(...)`，并把资料抄成 `@State` 镜像（`pNick/pBio/pAvatar/pLevel/pExp/pNextExp`、`greetName`）供 UI 读取；`EditProfile.save()` 保存后调 `AppState.notifyProfileChanged()` 广播。**坑：`saveUser()` 里绝不能广播**，否则 `onProfileTick → syncUserState → saveUser → 广播` 会死循环。

**③ Web 端「同账号名称不同步」** — `auth.getNickname()` 读的是**登录那一刻**写进 localStorage 的会话快照，而它优先级高于刚拉下来的 `p.nickname`，于是把云端新名字又盖了回去。修法：`screenMe()` / `refreshUserChip()` 一律以本地档案为准（`p.nickname || auth.getNickname()`）；`store.cloudPull()` 合并完远端资料后把昵称回写登录态；另加 `focus` / `visibilitychange` 时强制拉取一次（开着弹窗或正在输入时跳过，避免刷掉用户输入）。

**④ 小程序端「无法修改」** — 登录态没持久化（`useState(false)`），原型一刷新就掉登录，「我的」页只剩登录门户，**连点卡片改资料的入口都不存在**。修法：登录态与账号落 `localStorage`（`qf:mp:login` / `qf:mp:acct`）；昵称/签名提升到 App 级，改完首页问候语也立刻跟着变。

**⑤ 小程序端真正接上同一套云端** — 原型原先纯 localStorage，天然不可能与另两端同步。新增模块级 `QF_CLOUD` / `QF_LS` / `qfCloudCall()`（与 `web/api.js` 同构：`POST {action,userId,platform,...}` → `{success,data}`，6 秒超时，失败一律返回 `null` 静默降级）；登录后 `data.pull` 拉资料，保存时「先拉 → 合并 → 再推」`data.saveProfile`；身份统一用手机号，三端落在 `user_data_self` 同一行。离线时提示「仅本机生效」而非静默无反馈。

**⑥ 云函数 `data.js` 的 `saveProfile` 改为字段级合并** — 原来是整体覆盖，而小程序端只推昵称/签名，会把另两端写进去的等级/经验等字段抹掉；改为 `Object.assign(旧值, 新值)`。**此项需重新部署 `studyRoomFunctions` 才生效**（未部署也不影响：客户端已做「先拉后合并再推」）。

**验证**（均驱动真实运行页面）：
| 端 | 方式 | 结果 |
|---|---|---|
| 小程序端 | 同源 iframe + 受控 fetch 桩（云端有值 / 离线两套副本） | **27/27 PASS**：云端拉取生效、编辑后推送含字段保全（level/exp 未被抹）、localStorage 落盘、刷新后仍登录、离线降级提示、首页问候语跟随 |
| Web 端 | 受控 fetch 桩 + 预置「会话里是旧昵称」 | **20/20 PASS**：卡片与首页都显示云端新昵称、登录态昵称被回写、自己改完推送且未把等级抹空、本地档案持久化 |
| 鸿蒙端 | `assembleHap` 命令行构建 | **BUILD SUCCESSFUL**，产出新 HAP；仅剩既有的 `replaceUrl/px2vp/pushUrl/showToast` 弃用告警，改动文件无 WARN/ERROR |
| 云函数 | Node 桩验证 merge 语义 | 只推昵称+签名时，`level:7 / exp:320` 未被抹掉 |

产出对比图 `.workbuddy/profile_sync_verify_2026-10-12.png`（Web 端与小程序端「我的」页均显示云端同步过来的昵称/签名）。临时测试文件与副本已全部清理。

---

## 小程序端「点头像即改资料」（2026-10-13）

用户要求：小程序端改昵称 / 个性签名，在「我的」页**点一下头像**就能改。

- 排查结论：原实现是「点整张等级卡」触发编辑弹窗——头像虽在卡内、点它其实也生效，但没有独立的可点语义，也没有任何「这里能点」的提示。
- 本轮改动（`design/miniprogram.html` 的 `ScreenMe`）：
  1. 头像单独包一层 `.qf-avatar-tap` 容器并显式绑定 `onClick`（先 `e.stopPropagation()` 再调 `openEdit()`），补 `role=button` / `tabIndex` / `title` 提示；Lv 徽章与新增角标均设 `pointerEvents:none`，不抢点击。
  2. 头像**右上角新增 20px 白底铅笔角标**（沿用 Lv 徽章的 2px 白边风格），让「头像可点」一眼可见；Lv 徽章仍在右下角，两者不重叠。
  3. `<style>` 补 `.qf-avatar-tap:active { transform: scale(0.93) }`——触屏没有 hover，按下要有即时反馈。
  4. 整卡点击入口**保留**（点昵称 / 经验条同样可进编辑），头像只是新增的更明确的入口。
- **验证**：同源 iframe 驱动真实页面（跳过引导 → 我的 → 点头像），**21/21 PASS**：头像被可点容器包裹、角标与 `title` 就位、点头像弹出「编辑资料」、弹窗内两个输入框 + `n / 12`、`n / 30` 计数、改名改签名保存后弹窗关闭且等级卡即时更新、写入 localStorage、二次点击仍可打开、取消关闭、点昵称同样可开、空昵称拦截提示。测试用 `--host-resolver-rules` 把云函数域名指到 `127.0.0.1`，**全程零云端写入**。
- 产出对比图 `.workbuddy/avatar_edit_verify_2026-10-13.png`（左：带铅笔角标的「我的」页；右：点头像后弹出的编辑弹窗）。
- **遗留提示**：鸿蒙原型 `design/index.html`、Web 原型 `design/web.html`、鸿蒙端 `Me.ets` 目前仍是「点整卡」入口，未加头像角标——本轮按用户只提「小程序端」的范围未动，待确认是否同步。

---

## 三端统一：升级经验公式 + 徽章口径（2026-10-13 下午）

用户要求：**三端「升级所需经验」统一**；**Web 端徽章功能仿照鸿蒙端与小程序端改善**。

### 统一后的唯一口径（三端改动前先看这里）

- **升级所需经验**：`expForLevel(level) = 200 + (level - 1) * 100`。参数 = **当前等级**，返回 = **当前等级 → 下一级所需经验**（L1→L2 = 200，L7→L8 = 800，L10→L11 = 1100）。三处同式：鸿蒙 `Types.ets` / 小程序 `utils/state.js` / Web `store.js:nextLevelExp`。
- **旧档归一** `normalizeLevel()`：等级保留，`exp` 按进度百分比折算（`exp / oldNext * newNext`，仅在 `exp <= oldNext` 时折算），再 while 进位；**幂等**，可反复调用。
- **徽章四类进度与阈值**：b1 连续签到天数 `7/14/30/60`；b2 累计番茄**个数** `10/50/200/500`；b3 累计专注**分钟** `6000/12000/30000/60000`；b4 月度冠军**次数** `1/2/3/5`。阶段名统一 `未解锁/青铜/白银/黄金/钻石`，**解锁条件统一为「达到第一档」**，四枚徽章统一命名 `连续 7 天 / 番茄丰收 / 专注达人 / 月度冠军`。

### 各端改动

| 端 | 文件 | 改动 |
|---|---|---|
| 鸿蒙 | `model/Types.ets` | `expForLevel` 语义注释；新增 `gainExp(u,n)` 与 `normalizeLevel(u)` |
| 鸿蒙 | `model/AppState.ets` | 读档 / 云端同步后归一经验；`signInToday` 改用 `gainExp`；**新增 `static recalcBadges(): boolean`**（仅变化时落盘） |
| 鸿蒙 | `pages/Home.ets` / `pages/Focus.ets` | 修掉 `u.exp += 20` 后按 `expForLevel(level + 1)` 写门槛的 **off-by-one**（多算 100） |
| 鸿蒙 | `pages/Badges.ets` | 重算委托 `AppState.recalcBadges()`，消除两处口径漂移 |
| 鸿蒙 | `pages/Me.ets` | `syncUserState()` 增加 `AppState.recalcBadges()`；`ForEach` key 并入 `tier/unlocked`（原 key 只有 `b.id`，状态变化不重绘） |
| Web | `store.js` | 新增材质/阶段常量与 `badgeProgress/badgeValueText/badgePct/badgeList`；`getProfile()` 按公式**现算**并写回 `nextLevelExp` |
| Web | `app.js` | 新增 `badgeSection()`；`openBadgeCoin()` 重写为按材质绘制 3D 奖章（厚度带 + 径向渐变 + 阶段胶囊 + 下一等级预览 + 进度条），自动摆动改 `setInterval(33ms)` 并自清理 |
| Web | `app.css` | 徽章卡 / 五级材质令牌 / 弹窗阶段与进度条样式；**徽章改为一行 4 张等宽**（对齐鸿蒙 `Row(layoutWeight 1)`、小程序 `.badge-item{flex:1}`） |
| 小程序 | `utils/state.js` | 旧标尺（`3000` + `×1.5`）改统一公式 + `normalizeLevel` 归一；`addExp` 改 while 进位 |
| 小程序 | `pages/me/index.js` | `BADGE_CATALOG` 改统一口径；阶段名走 `BADGE_LEVEL_NAMES` |

### 验证

| 端 | 方式 | 结果 |
|---|---|---|
| Web | 同源 iframe 驱动真实页面（`_badge_test.html`） | **43/43 PASS**（经验公式、残留值校正、徽章进度/阶段/文案/进度条、卡片着色、3D 奖章材质冷暖与自动摆动、下一等级预览、未解锁态） |
| Web | 无头 Chrome CDP 播种后真实渲染截图 | 徽章 `黄金/白银/青铜/未解锁`、`已获得 3 / 4`、等级卡 `320 / 800` |
| 小程序 | `wx`/`Page` 桩驱动真实页面对象 | **ALL PASS** |
| 鸿蒙 | `assembleHap` 命令行构建 | **BUILD SUCCESSFUL**，产出 `entry-default-signed.hap`（仅剩既有弃用告警） |

验证图：`.workbuddy/web_badge_verify_2026-10-13.png`。

**遗留提示**：`cloudfunctions/studyRoomFunctions/data.js` 的 `saveProfile` 字段级合并**需重新部署云函数才生效**。

---

## 2026-10-16 · 修复：切换主题后当前页不刷新，要切页才生效

### 现象

切换外观主题后当前页面颜色不变，切到其他界面（tab）再回来才生效。

### 根因（两个问题叠加）

1. **`t` 不是响应式变量**：22 个页面统一写成 `private t: ThemeDef = themeOf(...)`
   （`About` / `AddTask` / `Home` / `Me` / …），普通成员变量赋值不会让 ArkUI 重绘。
2. **`uiTick += 1` 是无效触发器**：`Me.ets` 里 `this.uiTick` 出现 7 次，**全部是 `+= 1` 赋值，
   `build` 里从未读取**。ArkUI 只重绘「读到了变化状态」的节点，所以自增 `uiTick` 不起任何作用
   （项目里那句「uiTick 从没被 build 读过」的注释其实早就点出了这个坑）。
3. 之所以「切到其他界面就对了」：`TabBar` 用 **`router.replaceUrl`** 切 tab，页面会**重建**，
   重建时 `aboutToAppear` 重新算了一次 `t`，主题于是生效 —— 这正是用户观察到的现象。

### 修复

| 文件 | 改动 |
|---|---|
| `pages/Me.ets` | `t` 改为 **`@State`**；`onPageShow()` 补 `this.t = themeOf(AppState.instance.themeKey)`（覆盖从其他页返回的场景） |
| `pages/ThemePicker.ets` | `t` 改为 **`@State`**（选中后本页立刻换色） |

- 主题切换入口只有两处（`Me` 设置弹层里的主题列表、`ThemePicker`），均已覆盖。
- `themeOf()` 返回的是 `THEMES` 里的**常量对象引用**，所以切到不同主题时引用必然不同，`@State` 能检测到；
  重复赋同一主题则引用相同、自动跳过，不会产生无谓重绘。

验证：`assembleHap` → **BUILD SUCCESSFUL**。

> **遗留隐患**（本次未动）：其他页面里的 `uiTick += 1` 同样是无效自增。它们目前「能用」是因为
> 真正的刷新来自同一个函数里被赋值的 `@State`（如 `loggedIn`、`signedToday`）。
> 新增状态时**不要**依赖 `uiTick` 触发刷新，直接用 `@State`。

---

## 2026-10-15 · 修复：登录成功后「我的」页先显示未登录，几秒后才刷新

### 现象

登录成功 `router.back()` 回到「我的」页，页面先渲染成未登录（游客视图），约几秒后才跳变成登录态。

### 根因

`Me.onPageShow()` 把状态同步整个塞进了云端请求的回调里：

```ts
onPageShow() {
  AppState.syncFromCloud().then(() => {   // 已登录时这是真实的云端往返
    this.syncUserState();                 // loggedIn / 昵称等在这里才被赋值
    this.uiTick += 1;
  });
}
```

`AppState.syncFromCloud()` 开头是 `if (!AppState.isLoggedIn()) return;` —— **未登录时会立即返回**，
所以平时根本看不出问题；而登录成功后它变成真实网络请求，要等几秒回来才执行 `syncUserState()`，
这期间 `loggedIn` 仍是 false，于是先渲染「未登录」再跳变。

### 修复

两处页面统一改成「**先用本地状态渲染，再拉云端覆盖**」：

| 文件 | 改动 |
|---|---|
| `pages/Me.ets` | `onPageShow()` 先 `syncUserState()` + `uiTick += 1`，再 `syncFromCloud().then(...)` 刷新一次 |
| `pages/Home.ets` | 同理：先本地刷新（`refreshTodayStats` / `refreshTasks` / `syncUserState` / `syncGreetName`），再拉云端覆盖 |

两个注意点：

1. **有副作用的逻辑仍只放在云端回调之后** —— `Home` 的 `checkInvite()` / `maybeTodoRefresh()`（会弹窗）保持原位，避免本地那次也触发导致重复弹窗。
2. **写入顺序是安全的** —— `syncUserState()` 里的 `saveUser()` 会先记下 `lastProfilePushAt`，紧接着的 `pullCloud()` 据此避免用云端旧值覆盖刚保存的资料（这套防抖机制本来就在）。

验证：`assembleHap` → **BUILD SUCCESSFUL**，无 lint 报错。

---

## 2026-10-15 · 登录页：去掉演示账号 + 协议改为勾选确认

### 去掉演示账号

删除 `pages/Login.ets` 里的「演示账号：13800008888 · 密码 123456」提示。
同时把手机号输入框的预填值 `138 0000 8888` 一并清空 —— 这行预填本来就是配合那行提示做演示用的，
提示删掉后留着预填反而误导（用户并不知道密码）。

### 协议改为勾选确认

| 位置 | 改动 |
|---|---|
| `@State agreed` | 新增，登录/注册共用 |
| `agreementRow()` | 新增 Builder：勾选框 + 「我已阅读并同意《用户协议》与《隐私政策》」，替换原来那句「登录即代表同意…」 |
| `openAgreement(type)` | 新增，`router.pushUrl` 到 `pages/Agreement`（复用「关于」里的协议页，`params: { type: 'user' \| 'privacy' }`） |
| `doLogin()` / `doRegister()` | 第一步校验 `agreed`，未勾选直接 toast 拦下 |

两个实现细节：

1. **用 `Text() { Span(...) }` 而不是 `Row + 多个 Text`**：Span 各自绑定 `onClick` 做跳转，
   长文案能自动换行，小屏或系统字体放大时不会被截断。
2. **勾选状态不会被跳转打断**：`pushUrl` 是压栈，Login 页不销毁，从协议页返回后 `agreed` 仍在。

验证：`assembleHap` → **BUILD SUCCESSFUL**，无 lint 报错。

> 顺带发现两处演示残留（本次未动，待你决定）：`AppState.seedStats()` 的演示统计、
> `Focus.ets` 的「演示：快进到完成」按钮。

### 修复：手机号前缀「+86」折行

现象：登录/注册的手机号输入框里，`+86` 被折成 `+8` / `6` 两行。

原因：`Text('+86')` 被写死 `.width(22)`，13 号字三个字符实际需要约 22-24vp，宽度不够就折行
（系统字体放大时更明显）。

改法：去掉固定宽度，让 Text 按内容自适应，并加 `.maxLines(1)` 兜底 + `.margin({ right: 6 })` 保持与输入框的间距。
登录表单与注册表单两处已同步修正。

---

## 2026-10-15 · 移除微信登录（保持手机号登录）

需求变更：微信开放平台账号下**没有「移动应用」**（`wx9c484b1a94cd76ba` 是小程序 AppID），
鸿蒙端拿不到可用的微信登录凭据，决定暂时移除该功能。

### 为什么小程序 AppID 不行

| 层面 | 原因 |
|---|---|
| 客户端 | 微信只允许注册为「移动应用」的 AppID 拉起授权页，小程序 AppID 走 `sendReq` 拉不起来 |
| 服务端 | `sns/oauth2/access_token` 是移动应用/网站应用接口，小程序走的是 `jscode2session`；用小程序 AppID 调会返回 `40013 invalid appid` |
| 根因 | 创建移动应用要求开放平台账号完成**开发者资质认证**（企业主体） |

### 移除内容

| 文件 | 处理 |
|---|---|
| `service/WeChatAuthService.ets` | 删除文件 |
| `pages/Login.ets` | 删除 `wechatSection` 按钮、「或」分隔线、`doWechatLogin` / `wechatLoginWithCode` / `consumeWxResult` / `onPageShow` / `ctx`、相关 import 与 `wxUnionId` 赋值 |
| `entryability/EntryAbility.ets` | 删除 `init` / `handleWant` 两处调用（`onCreate` 与 `onNewWant`）与 import |
| `module.json5` | 删除 `querySchemes: ["weixin"]` |
| `entry/oh-package.json5` | 移除 `@tencent/wechat_open_sdk` 依赖（已 `ohpm uninstall`，`oh_modules` 中同步清除） |
| `service/CloudAuthService.ets` | 删除 `wechatLogin()` 与 `AuthUser.wxUnionId` |
| `model/Types.ets` | 删除 `UserProfile.wxUnionId` |
| `model/AppState.ets` | `accountId()` 去掉 `wx_` 分支（**保留这层抽象**，内部只处理手机号） |
| `pages/Me.ets` | 删除「绑定微信」行与 `wxBound()`，`loginHint()` 不再出现微信字样 |
| `cloudfunctions/.../wechat.js` | 删除文件 |
| `cloudfunctions/.../auth.js` | 删除 `wechatLogin()` / `findUserByWx()` / `findUserByKey()` / `require("./wechat")`；`publicUser()` 去掉 `wxUnionId`；`profile()` 回到 `findUser()` |
| `cloudfunctions/.../index.js` | 删除 `"auth.wechat"` handler |
| `cloudbaserc.json` | 删除 `WECHAT_APP_ID` / `WECHAT_APP_SECRET` 槽位 |

> 提醒：客户端 `/cloudbaserc.json` 一直是 `dependencies: {}` 的干净状态，`Login.ets` 也回到了
> 「仅手机号+密码 / 用户名+手机号+密码+确认密码」的原始形态。

### 刻意保留的东西（都不是微信专属逻辑）

- **数据库列**：`wx_openid` / `wx_unionid`，以及 `phone` / `password_hash` / `password_salt` 放开为可空，
  **全部保留** —— 删列有数据风险，且将来恢复时不必重做迁移。
  迁移脚本 `cloudbase/migrations/20261015120000_users_wechat_login.sql` 留作变更记录。
- **`AppState.accountId()` 抽象**：把原先散落的 `phone !== ''` 判断收敛到一处，恢复第三方登录时只改这里。
- **`publicUser()` 的 `phone: row.phone || ""` 归一化**：避免 NULL 传到客户端破坏 `!== ''` 判断，与微信无关，保留。
- 云函数里剩下的 `"wechat"` 字样是小程序端的 **platform 标识**（三端体系的一部分），不是微信登录，勿删。

### 验证

`assembleHap` → **BUILD SUCCESSFUL**；`node --check` 云函数全部通过；
`entry/src` 与 `cloudfunctions` 全文检索 `WeChat|wx_openid|querySchemes|weixin` 已无残留引用（仅剩上表的语义保留项）。

恢复步骤见 `TASKS.md` D10。

---

## 2026-10-15 · 微信一键登录（真实开放平台）

### 接入前的两个硬约束

1. **鸿蒙端拿不到 OPENID**：鸿蒙调云函数走的是**免鉴权 HTTP 访问服务**，事件里没有微信上下文，
   `cloud.getWXContext()`（小程序端那套）在这里不可用。所以必须走移动应用 OAuth：
   **客户端 SDK 取 code → 云函数用 code + AppSecret 换 openid/unionid**。
2. **AppSecret 不能进客户端**：换取动作只能在云函数里做，靠环境变量 `WECHAT_APP_ID` / `WECHAT_APP_SECRET`。

### 客户端（entry）

| 文件 | 改动 |
|---|---|
| `entry/oh-package.json5` | 新增依赖 `@tencent/wechat_open_sdk@^1.0.23`（腾讯官方，需 `ohpm install`） |
| `module.json5` | `"querySchemes": ["weixin"]` —— SDK 用 `bundleManager.canOpenLink('weixin://')` 判断是否装微信，缺了会抛 `17700056` |
| `service/WeChatAuthService.ets` | 新增。`init` / `isInstalled` / `sendAuth` / `handleWant` / `takeCode` / `takeError`；顶部 `WX_APP_ID` 待填 |
| `entryability/EntryAbility.ets` | `onCreate` 先 `init` 再 `handleWant`；`onNewWant` 优先让微信 SDK 消费 want（`BaseReq.callbackAbility` 缺省就是 `EntryAbility`），避免被当成卡片跳转 |
| `pages/Login.ets` | 「微信一键登录」入口（微信绿按钮 + 「或」分隔线）；`onPageShow` 消费授权结果（微信回前台走的是 `onPageShow`） |
| `service/CloudAuthService.ets` | `wechatLogin(code)` → `auth.wechat`；`AuthUser` 加 `wxUnionId` |
| `model/Types.ets` | `UserProfile` 加 `wxUnionId?` |
| `model/AppState.ets` | 新增 `accountId()`：手机号 → 手机号；微信 → `wx_<unionid>`。`owner()` / `userKey()` / `isLoggedIn()` 全部改走它 |
| `pages/Me.ets` | 「账号与安全」原来硬编码 `手机号 138****6688`，改为 `accountHint()`（脱敏手机号 / 微信登录 / 未登录） |

### 云端（cloudfunctions/studyRoomFunctions）

| 文件 | 改动 |
|---|---|
| `wechat.js` | 新增。`exchangeCode()`（`sns/oauth2/access_token`）+ `fetchUserInfo()`（昵称头像，失败不阻断）+ 错误码转中文提示 |
| `auth.js` | 新增 `wechatLogin()`（首次自动建号）、`findUserByWx()`、`findUserByKey()`；`publicUser()` 补 `wxUnionId`，并把 `phone` 归一成 `''` |
| `index.js` | handlers 注册 `"auth.wechat": auth.wechatLogin` |

### 账号标识：为什么不加新字段

原本身份链路（`signToken(phone)` → `buildContext` 解析 → `user_data_self.user_id`）**本来就是通用字符串**，
只有客户端 `owner()/userKey()/isLoggedIn()` 写死了 `phone`。所以只需抽出 `accountId()`：
- 手机号账号标识不变 → **老用户本地数据键 `qf_tasks_<手机号>` 完全不受影响，无需迁移**；
- 微信账号标识 = `wx_<unionid>`，与云函数 `accountKey` 严格一致。

### 上线还需三步（代码之外）

1. **建表变更**（CloudBase 控制台 → 数据库 → SQL 执行；迁移脚本 `cloudbase/migrations/20261015120000_users_wechat_login.sql`）：
   ```sql
   -- 关键：原表 phone / password_hash / password_salt 都是 NOT NULL，
   -- 微信账号既无手机号也无密码，不改这三列建号必失败（INSERT 报 NOT NULL 约束）
   ALTER TABLE users_self
     MODIFY COLUMN phone         VARCHAR(20)  NULL,
     MODIFY COLUMN password_hash VARCHAR(255) NULL,
     MODIFY COLUMN password_salt VARCHAR(64)  NULL,
     ADD COLUMN    wx_openid     VARCHAR(64)  NULL,
     ADD COLUMN    wx_unionid    VARCHAR(64)  NULL,
     ADD UNIQUE KEY uk_users_wx_openid  (wx_openid),
     ADD UNIQUE KEY uk_users_wx_unionid (wx_unionid);
   -- uk_users_phone 保留：MySQL 唯一索引允许多个 NULL，两种账号可共存
   ```
   `schema.sql` 已同步为权威定义。

   **踩坑记录 1**：最初的实现漏了 `password_hash` / `password_salt` 的 NOT NULL，复查 `schema.sql` 时才发现。
   **踩坑记录 2**：CloudBase 控制台 SQL 执行**一次只接受一条语句**。写成 7 条分号分隔的 ALTER 会被拼接成
   `... NULL, ALTER TABLE ...` 去解析，报 `1064 ... near '..., ALTER TAB'`（错误信息里的逗号就是证据）。
   因此迁移脚本合并为**单条 ALTER**，一次粘贴即可。
2. **云函数环境变量**（`cloudbaserc.json` → `envVariables`；该文件已在 `.gitignore`，密钥不会入库）：
   填 `WECHAT_APP_ID` / `WECHAT_APP_SECRET` 后**重新部署**才生效（环境变量在部署时写入）。
3. **填 AppID**：`service/WeChatAuthService.ets` 顶部 `WX_APP_ID`（纯前端常量，非密钥）。
   同时核对开放平台登记信息：应用是否包含**鸿蒙平台**、包名是否 `com.example.myapplication`、
   签名指纹是否与实际打包证书一致。DevEco 自动签名每次会变，正式联调务必用固定证书，
   否则微信会以签名不匹配拒绝拉起（表现为授权页一闪而过或无反应）。

### 阻塞：手上的 AppID 是小程序的，不是移动应用的

`wx9c484b1a94cd76ba` 经确认是**小程序** AppID（开放平台「移动应用」分组为空），不能用于鸿蒙端，两层都不通：

- **客户端**：微信只允许注册为「移动应用」的 AppID 拉起授权页，小程序 AppID `sendReq` 拉不起来；
- **服务端**：`sns/oauth2/access_token` 是移动应用/网站应用接口，小程序走 `jscode2session`，
  用小程序 AppID 调会返回 `40013 invalid appid`。

**结论**：本方案必须拿到「移动应用」AppID，而创建移动应用要求开放平台账号完成**开发者资质认证**（企业主体）。
在拿到之前，`WX_APP_ID` 与 `WECHAT_APP_ID` 保持空串（曾误填小程序 AppID 做过一次回退），
此时点「微信一键登录」会提示「未配置微信 AppID」，不影响手机号登录。

替代路线见 `TASKS.md`（华为账号一键登录 / 保持手机号登录）。

### 降级与安全

- 未填 `WX_APP_ID` → 点按钮提示「未配置微信 AppID」，不发请求、不崩；未装微信 → 提示「未检测到微信客户端」。
- 未配服务端环境变量 → 云函数返回 `WECHAT_NOT_CONFIGURED`，前端 toast 展示。
- 授权 code 是**一次性**的（`40163` 表示已被使用），客户端 `takeCode()` 读后即清空，避免重复提交。

### 验证

- `hvigor assembleHap` → **BUILD SUCCESSFUL**；`node --check` 三个云函数文件 → 全部通过。
- 真机联调需要上面三步配置，**当前无 AppID 时走的是提示分支**，不会影响手机号登录。

---

## 2026-10-15 · 暂时移除注册验证码

需求：把注册流程里的「获取验证码」暂时删掉。

原实现是纯前端演示：`startCountdown()` 起 60s 倒计时、`code` 固定校验 `1234`，服务端
`CloudAuthService.register(name, phone, password)` 本来就不收验证码参数，所以**只动 UI 层**即可。

| 文件 | 改动 |
|---|---|
| `pages/Login.ets` | 删除验证码输入行 + 「获取验证码」按钮、底部「演示验证码：1234」提示、`startCountdown()`、`doRegister()` 里的演示码校验；清掉 `code` / `sending` / `countdown` 状态与 `timerId`（`swayTimerId` 保留） |

保留未动：`CloudAuthService.register()` 签名、`aboutToDisappear()` 里的 sway 动画定时器。

恢复入口记在 `TASKS.md` D4（顺带接真实短信 SDK）。

验证：`assembleHap` → **BUILD SUCCESSFUL**（41s）。

---

## 2026-10-14 · 专注中实况窗（灵动岛）+ 通知栏倒计时

需求：专注计时时用户切到别的应用，希望**在其他页面/桌面看到计时小窗口**，且**下拉通知栏也在倒计时**。

### 技术选型：实况窗 = HarmonyOS 的灵动岛

鸿蒙没有「灵动岛」这个 API，等价能力是 **Live View（实况窗）**：

| 能力 | 形态 |
|---|---|
| 状态栏胶囊 | `NotificationSystemLiveViewContent.capsule`（就是需求里的「计时小窗口」） |
| 锁屏 / 通知中心卡片 | `title` / `text` / `progress` |
| 系统渲染倒计时 | `time.isCountDown` + `time.initialTime`（结束时间戳） |

关键取舍：**倒计时交给系统渲染，而不是 App 每秒 publish**。原因是 App 退到后台后 JS 定时器会被冻结，
纯靠 `setInterval` + `publish` 的方案在后台会停摆；而 `time.isCountDown` 由系统侧走时，冻结后依然在走。
App 存活时仍按 `LIVE_MIN_INTERVAL=900ms` 节流刷新文本（tick 是 250ms 一次），双保险。

### 改动

| 文件 | 改动 |
|---|---|
| `service/NotifyService.ets` | `updateFocusLiveView(名称, 剩余秒, 总秒, 暂停, 强制)` / `cancelFocusLiveView()`；`liveViewSupported` 降级开关；`mmss()` 格式化 |
| `pages/Focus.ets` | `startTimer()` 发布、`tick` 节流更新、`pauseTimer()` 置 `isPaused`、`stopTimer()`/`finishFocus()` 取消 |
| `model/Types.ets` / `AppState.ets` | `NotifySettings.liveView`（默认开），`DEFAULT_NOTIFY` 同步 |
| `pages/Notify.ets` | 新增「专注中实况窗」开关（关闭时立即取消胶囊） |

### 降级设计

三方应用使用实况窗**需在 AGC 申请权益**。未开通时 `publish` 会失败，
此时 `liveViewSupported` 置 false，自动降级为 `SOCIAL_COMMUNICATION` 普通通知显示 `mm:ss`
（带 `isAlertOnce` 防止每秒响铃/弹横幅），保证「通知栏倒计时」这个核心诉求不落空。

### 已知限制

- 应用被完全冻结后，`setInterval` 停摆 → **专注「结束」那一瞬间不会自动记番茄/发完成通知**
  （倒计时显示仍正常，因为由系统渲染）。要彻底解决需 `reminderAgentManager` 或后台长时任务，已记入 `TASKS.md` D8。
- `NotificationRequest.isOngoing` 在 SDK 中标注「Not supported currently」，常驻性依赖实况窗自身的生命周期。

### 验证

`assembleHap` → **BUILD SUCCESSFUL**（57s）；新增告警与既有 `getContext/showToast/back/replaceUrl` 弃用告警同类。

---

## 2026-10-14 · 专注完成后发通知栏通知

用户反馈：**完成专注后没有任何通知栏提醒**。核查确认属实——`pages/Notify.ets` 只有三个本地 `@State` 开关，
从没调用过任何通知 API；全工程除该页文件名含 `Notif` 外无一处系统通知调用，`module.json5` 也未做相关配置。

### 实现

| 文件 | 改动 |
|---|---|
| `model/Types.ets` | 新增 `NotifySettings` 与 `DEFAULT_NOTIFY`（`focusDone=true`、`quietStart='22:00'` / `quietEnd='08:00'`）；ArkTS 禁止对象展开，默认值逐字段写明 |
| `model/AppState.ets` | 新增 `notify` 字段与key `qf_notify`；`loadAll()` 读档、`saveNotify()` 落盘；新增 `hhmmToMin()` / `inQuietHours()`（支持跨零点，起止相同视为不启用） |
| `service/NotifyService.ets`（新增） | 通知栏唯一出口：`systemEnabled()` / `requestPermission(ctx)` / `publishFocusDone()` / `cancelFocusDone()` |
| `pages/Focus.ets` | `finishFocus(success=true)` 后调 `publishFocusDone(任务名, 分钟, 今日番茄数)`；`startTimer()` 时 `cancelFocusDone()` 清掉上一条 |
| `pages/Notify.ets` | 开关改为读写 `AppState.notify` 并持久化；「专注结束提醒」打开时自动申请系统授权；新增「系统通知权限」状态行（`onPageShow` 刷新）；`weekly` 改名 `focusDone` |
| `EntryAbility.ets` | 未改 —— 通知的 want 复用桌面卡片协议 `qfPage='pages/Home'`，冷热启动两条链路已具备 |

### 关键决策

- **不用 `reminderAgentManager`**：其 `publishReminder` 需 `ohos.permission.PUBLISH_AGENT_REMINDER`，
  而 `notificationManager.publish` 在 API 声明里无 `@permission`（SDK `@ohos.notificationManager.d.ts` 已核对），故选后者。
- **三重门禁**，任一不满足静默返回 `false`，绝不影响专注完成后的正常跳转/庆祝流程：
  `AppState.notify.focusDone` → `AppState.inQuietHours()` → `notificationManager.isNotificationEnabledSync()`。
- **点通知落地**复用卡片协议（`want.parameters.qfPage`），因此 `EntryAbility` 零改动；
  通知 id 固定 `1001`，重复发布只更新内容，不会堆叠。

### 已知限制

- 免打扰时间行暂不可选（仍展示默认 22:00 / 08:00），已记入 `TASKS.md` D7 待办。
- 倒计时依赖页面内的 `setInterval`，App 被完全杀掉后不再触发通知（既有限制，本次未改）。

### 验证

- `assembleHap` → **BUILD SUCCESSFUL**（1m2s），产物 `entry/build/default/outputs/default/entry-default-signed.hap`；
  定向筛选本次改动的 5 个文件，**零 WARN / 零 ERROR**（其余告警均为既有的 `pushUrl/back/showToast` 弃用提示）。

### 修复：用户实测「下拉通知栏没有通知」（同日）

**根因（自查结论）**：上一版把「系统是否允许通知」当成了**事前拦截**——
`isNotificationEnabledSync()` 为 false 时直接 `return false` 静默跳过。
而三方应用默认未必被允许发送通知（SDK 中 `publish` 明确会抛
`1600004 通知关闭` / `1600020 应用未被允许发送通知`，见 `@ohos.notificationManager.d.ts` 的 `@throws`）。
结果是：功能写了、代码没报错、**用户什么都看不到**，且无从判断是哪一步被拦下。

**改法（三条）**：

1. **去掉事前拦截**：`publishFocusDone()` 只保留「开关关闭」与「免打扰时段」两个静默门禁；
   系统权限**不再拦截**，直接尝试 `publish`，失败把错误码写进 `NotifyService.lastErrorCode`。
2. **提前授权**：`Focus.startTimer()` 里调 `NotifyService.requestPermission()`（已授权则立即返回），
   未授权弹系统授权框，失败 toast「未开启通知权限，专注结束时不会提醒」。
3. **可自查**：新增「通知设置 → 发送测试通知」，点一下立即发一条并 toast 结果；
   失败且错误码为 `1600004 / 1600020` 时自动走 `openNotificationSettings` 直达系统设置页。
   全流程用 `hilog`（tag `QfNotify`）打印门禁与错误码，便于 HiLog 定位。

**构建**：`clean` + `assembleHap` → **BUILD SUCCESSFUL**（2m11s / 52s）；
新增告警仅 `NotifyService.ets:113` 一条 `Function may throw exceptions`（`await publish`），
与工程内既有的 `showToast/replaceUrl/back/getContext` 弃用告警同类，调用处已在 `try/catch` 中。

---

## 桌面卡片空白修复（2026-10-13 下午）

用户反馈：**鸿蒙端添加桌面卡片后，卡片只有空白、不显示内容。**

### 根因

**① 致命：`WidgetCard.ets` 在 `@Component struct` 里写了 `private get theme()`。**
ArkTS 编译器会**静默丢弃** struct 中的 `get`/`set` 访问器——生成的 `WidgetCard` 类里没有 `theme` 成员，
而 `initialRender()` 第一句就是 `Column.backgroundColor(this.theme.cardBg)`，
运行时 `this.theme` 为 `undefined` → 抛 `TypeError` → `initialRender()` 中断 → **整块卡片空白**。
全程 **BUILD SUCCESSFUL、零报错零告警**（官方口径：「ArkTS 自定义组件 struct 中不支持成员变量的 get/set 方法，
编译构建后不会生成对应逻辑，运行会报错」）。项目内**仅此一处**用了 getter，其余页面都写 `private t: ThemeDef = themeOf(...)`。
→ 修复：改为普通字段 `private theme: ThemeDef = themeOf('green');`。

**② 尺寸全错：`QfWidgetAbility.dimensionOf()` 在等字符串 `'2*2'`，而系统下发的是数字。**
key 为 `ohos.extra.param.key.form_dimension`，值是 `FormDimension` 枚举
（`Dimension_1_2=1 / 2_2=2 / 2_4=3 / 4_4=4`，SDK 注释即 `DIMENSION_KEY: FormDimension.Dimension_1_2`）；
`WidgetPicker.addToDesktop()` 经 `openFormManager` 传的同样是数字。
→ 数字永远匹配不上字符串分支，**永远回退 `'2*2'`**，2×4 / 4×4 卡片全按 2×2 布局渲染。
→ 修复：加 `typeof d === 'number'` 分支 + `dimNameOf(code)` 枚举映射，保留字符串容错。

**③ 载荷按尺寸少发 key**：原来只有 4×4 才下发 `min / streak / trees / progressPct`，
其余尺寸下卡片页对应的 `@LocalStorageProp` 只能退回声明处的默认值 `'0'`（假数据）。
→ 修复：改为**全量下发** 8 个 key。

**④ 刷新时尺寸缓存丢失**：`onUpdateForm(formId)` 不携带尺寸，且系统定时刷新（`updateDuration: 1`，每 30 分钟）
时 FormExtensionAbility 可能已被回收重建、内存 `dimMap` 为空 → 4×4 卡片半小时后悄悄变回 2×2。
→ 修复：改为「内存 Map → Preferences(`this.context`, `qf_widget_dims`) → 2*2」逐级回退，`onAddForm` 落盘、`onRemoveForm` 清理。

### 改动的文件

| 文件 | 改动 |
|---|---|
| `entry/src/main/ets/widget/pages/WidgetCard.ets` | `get theme()` → 普通字段 `private theme: ThemeDef = themeOf('green');`（附排查说明注释） |
| `entry/src/main/ets/widget/QfWidgetAbility.ets` | 尺寸改按 `FormDimension` 数字映射 + 字符串容错；载荷全量下发；`formId→尺寸` 用 Preferences 持久化；`onUpdateForm` 逐级回退 |

### 验证

- `assembleHap` → **BUILD SUCCESSFUL**，产出 `entry-default-signed.hap`。
- 新增自检脚本 **`.workbuddy/check_widget_card.js`**：扫描生成产物里所有 `this.X` 引用，
  比对「已声明成员 + ViewPU 继承成员」，专抓「声明了但被编译器静默丢弃」的成员；
  同时校验 `@Entry` 是否绑定 `new LocalStorage()`。
  结果：`undeclaredThisRefs: []`、8 个 `LocalStorageProp` key 齐全、`@Entry` 绑定正常 → **PASS**。
- **反向验证**（证明自检非空跑）：抹掉生成产物里的 `theme` 声明再跑 → 正确报出 `{"name":"theme","line":114}` ✅。
- 尺寸映射逐项核对 **10/10 PASS**（数字 2/3/4 → 2*2/2*4/4*4；1 → 回退；字符串 `'2*4'` 容错；缺参 → 2*2）。

### 用户需知

需重新安装 `entry-default-signed.hap`，并**把已添加的卡片删掉重新添加一次**——
旧卡片是在修复前的代码下创建的、尺寸没被记录，刷新时只能回退 2×2。

---

## 2026-10-13 · 桌面卡片形态改版（2×2 多邻国风 / 4×4 并入 2×4）

**需求**：① 2×2 卡片改成类似多邻国（Duolingo）小组件的样式；② 4×4 卡片缩小成 2×4，但内容一项都不能删。

**参照物**：多邻国的 streak 小组件只讲一件事 —— 一个突出的吉祥物（猫头鹰 Duo）+ 一个大号数字 + 一句状态文案，
且表情随打卡进度变化（鼓励 → 催促）。2×2 据此重做骨架，不再堆小指标。

### 改动的文件

| 文件 | 改动 |
|---|---|
| `resources/base/profile/form_config.json` | `supportDimensions`：`["2*2","2*4","4*4"]` → `["2*2","2*4"]`（4×4 下架）；`defaultDimension` 仍为 `2*2` |
| `widget/pages/WidgetCard.ets` | 2×2 → 多邻国式（吉祥物 emoji + 大数字 + 状态文案 + 细完成度条）；2×4 → 左右两栏，承接原 4×4 全部信息；`2*4/4*2/4*4` 统一走 `wideLayout()`（**4×4 分支刻意保留**，防桌面残留旧卡片掉进窄卡丢内容） |
| `widget/QfWidgetAbility.ets` | 仅更新注释（规格说明 + 为何保留 4×4 映射），逻辑未动 |
| `pages/WidgetPicker.ets` | `sizes` 去掉 4×4；2×2 / 2×4 预览与真实卡片对齐；新增 `todayMinutes/streakDays/moodEmoji/moodText`，**预览与卡片共用同一套判据** |

### 2×2 的多邻国式状态机

`moodEmoji()` / `moodText()` 随今日进度切换：`🌱 今天还没开始`（0）→ `🍅 继续加油`（进行中）→ `🎉 今日目标达成`（达标）。
同一套判据在 `WidgetCard.ets` 与 `WidgetPicker.ets` 各有一份，两边必须同步。

### 内容映射（原 4×4 → 新 2×4，一项未删）

`🌿 青番` / `xx 分钟` / `🌳 n 棵树`（左栏）＋ `🍅 done/goal` / `🔥 连签 天` / 完成度条 / `日期` / `查看待办 ›`（右栏）。
`date` 此前下发但无布局使用，本次落到右栏左下角 —— 8 个下发 key 现已全部有落点。

### 验证

- `assembleHap` → **BUILD SUCCESSFUL**，产出 `entry-default-signed.hap`。
- `node .workbuddy/check_widget_card.js <生成产物>`：`undeclaredThisRefs: []`；生成类成员含
  `theme / compactLayout / wideLayout / moodEmoji / moodText`；`@Entry` 绑定 LocalStorage 正常；8 个 `@LocalStorageProp` key 齐全。
- 打包核对：`intermediates/res/default/resources/base/profile/form_config.json` 的 `supportDimensions` 只剩 `2*2 / 2*4`。
- 预览图 `.workbuddy/card_preview_2026-10-13.png`：按 2 倍渲染真实 vp 比例（2×2 = 155×155、2×4 = 329×155），含 2×2 三种状态。

### 用户需知

重新安装 HAP，并**把桌面上原有的 4×4 卡片删掉**（该规格已下架；重新添加时只能选 2×2 / 2×4）。

---

## 卡片点击 → 直达「今日待办」

### 交互链路

整张卡片即按钮：根 `Stack.onClick` → `postCardAction(this, { action: 'router', abilityName: 'EntryAbility',
params: { qfPage: 'pages/Home' } })`（官方约束：`postCardAction` 只能在卡片控件的点击事件里调用）。

两条落地路径都在 `EntryAbility.ets`：

| 场景 | 生命周期 | 做法 |
|---|---|---|
| 应用未运行 | `onCreate` | 写 `AppStorage('qfLaunchTarget')` → `pages/Index` 首屏优先采用（读后即删） |
| 应用已在运行 | `onNewWant` | `getMainWindowSync().getUIContext().getRouter().pushUrl()`；`getState().path` 已是目标页则跳过 |

`launchPageOf()` 兼容「参数平铺在 `want.parameters` 顶层」与「收纳在 `want.parameters.params`（JSON 字符串 / 对象）」
两种形态，且只放行 `pages/` 前缀，避免外部传参越权跳转。宽卡右下角文案改为 `查看待办 ›`，与点击落点一致。

### 验证

- `.workbuddy/check_card_click.js` → **23/23 PASS**（参数解析 12 例 + 卡片页静态 5 项 + 跨文件常量 4 项 + 目标页注册 2 项）。
  参数解析是**从 `EntryAbility.ets` 源码正则抽取方法、剥类型注解后执行**，测的是源码本身。
- `assembleHap` → **BUILD SUCCESSFUL**；生成产物含 `openTodo` 成员与 `Stack.onClick(...)`；
  `check_widget_card.js` → `undeclaredThisRefs: []`。
- 预览图 `.workbuddy/card_click_preview_2026-10-13.png`。

### 用户需知

重新安装 `entry-default-signed.hap` 即可，**卡片无需删除重加**（点击行为属于卡片 UI，与尺寸记录无关）。

---

## 19:5x 应用图标：奶油底 + 扁平番茄（分层图标）

参照用户给的截图（奶油色圆角方 + 扁平番茄）重做应用图标。截图里图标区只有 44px，
直接放大必糊，所以是**逐像素测量后用 PIL 重绘**（不是抠图）。

### 几何与配色（`.workbuddy/make_app_icon.py`，可调 `CONTENT_H` / `N_BODY`）

| 元素 | 参数（参考图单位，图标方框 = 42） | 色值 |
|---|---|---|
| 主体 | 超椭圆 n=2.5，中心 (22.5, 25.5)，半径 (13.5, 10.5) | `#C9536C` |
| 高光 | 柔边椭圆，中心 (15.8, 21.0)，半径 (4.5, 2.6) | `#D66F86` |
| 茎 | 细叶，尖端 (22.5, 4.0) → 底 (22.5, 14.6)，半宽 1.55 | `#7BAD51` |
| 左 / 右叶 | 尖端 (11.2 / 33.8, 10.4) → 底 (21.6 / 23.4, 14.0)，半宽 1.35 | `#8EC05D` |
| 背景 | 实色铺满整张画布，不裁圆角、不加内边距 | `#EEE8D8` |

绘制顺序：叶 → 茎 → 主体 → 高光（叶茎根部被主体压住，接缝自然）。

### 产出文件

- `AppScope/resources/base/media/background.png` / `foreground.png` —— 应用图标（`app.json5`）
- `entry/src/main/resources/base/media/background.png` / `foreground.png` —— EntryAbility 图标（`module.json5`）
- `entry/src/main/resources/base/media/startIcon.png` —— 启动页图标（奶油圆角方 + 番茄，144×144）

前景内容占画布 **71.8%**（参考图为 76%，刻意收 6% 给「系统若缩放前景层」留余量，蒙版只取中央 2/3 也不裁到番茄）。
背景 alpha 最小值 255，符合「背景不得含透明像素」；原图标备份于 `.workbuddy/icon_backup_2026-10-13/`。

### 验证

- `assembleHap` → **BUILD SUCCESSFUL**；解包 HAP 复核：3 个 PNG + `layered_image.json` 均在，
  前景内容 bbox 占比 0.719、主色与设计一致。
- 构建期会将 `media` 下大图压缩到 512×512（1024→512），属平台正常行为，源文件仍保持规范要求的 1024。
- 预览图 `.workbuddy/app_icon_preview_2026-10-13.png`（合成 4 档尺寸 / 浅深壁纸 / 两层源文件 / 启动页图标 / 两种蒙版口径）。

### 踩坑记录

小图取形不能只看像素数值：44px 截图的边缘有 1~1.5px 抗锯齿，会把轮廓极值处的宽度撑大，
按逐行宽度硬算得到 n≈3.1（渲染出来像圆角矩形）；用**同尺度并排对比图**复核后改为 n=2.5 才与参考图一致。

### 用户需知

重新安装 `entry-default-signed.hap` 后，桌面图标即为新样式。

---

## 22:0x 图标修正：图形源改为 Web 端 `favicon.svg`

上面 19:5x 那版是「按截图用 PIL 逐像素重绘」。后来核对发现**那张截图就是 Web 端 logo 的模糊截图**：
把 `qingfan(web)/favicon.svg` 的番茄渲染到 44px 与截图逐行比对 —— 主体行范围、最大宽、各相对宽度序列完全一致。

于是 `.workbuddy/make_app_icon.py` 改为「无头 Chrome 栅格化 `favicon.svg` 的番茄（`viewBox="2 2 60 60"`）→
按 `CONTENT_H` / `CONTENT_CY` 摆到 1024 画布」，`N_BODY` 等自绘参数废弃。**三端 logo 从此同源**。

| 项 | 自绘版（作废） | 现在 |
|---|---|---|
| 背景 | `#EEE8D8` | `#EFE8D6` |
| 主体 / 高光 | `#C9536C` / `#D66F86` | `#D9486B` / `#EE7C98` |
| 叶 / 茎 | `#8EC05D` / `#7BAD51` | `#7FC24D` / `#6BAF42` |
| 前景占比 | 71.8% | 76.8% |

重新 `assembleHap` → **BUILD SUCCESSFUL**；解包 HAP 复核：`foreground.png` 512×512（内容高占 0.771）、
`background.png` 512×512（alpha 最低 254）、`startIcon.png` 144×144、`layered_image.json` 在位。

---

## 22:0x 原型与文档同步（三端「我的」页大改版）

代码侧「我的」页已从「森林 + 旧徽章」换成「番茄园 + b1-b4 稀有度徽章 + 3D 奖章」，
本轮把三端高保真原型与 `memory-bank` 文档补齐到与代码一致。

### 三端原型 `design/{index,web,miniprogram}.html`

| 项 | 改前 | 改后 |
|---|---|---|
| 我的森林 | 小树苗 / 青葱密林 / 古老森林 / 梦幻森林（按 5/15/30 棵） | **我的番茄园**：番茄幼苗 / 小番茄园 / 茂盛番茄园 / 番茄农场（按 10/50/150 棵）；🍅 网格；枯萎格角标 `×2`；提示「再收获 N 个番茄，升级到「X」」+「点击枯萎番茄消耗 2 个专注番茄清除」 |
| 徽章 | 4 张（连续 7 天 / 森林新芽 / 专注达人 / 月度冠军；`got` 布尔 + 整体 50% 透明） | **b1-b4 口径**（连续 7 天 / 番茄丰收 / 专注达人 / 月度冠军）+ **稀有度材质**（未解锁灰 / 青铜 / 白银 / 黄金 / 钻石）+ 阶段名胶囊 + 锁角标；标题栏加「已解锁 N / 4」 |
| 徽章详情 | 方形图标 + 「已获得 / 未解锁」 | **3D 奖章**：风车纹圆环 + 白色币心 + 中心图标，`@keyframes coinSwing` ±30°、3.5s 摆动；阶段名胶囊 + 升阶进度条 + 「再积累 N，升到「X」」 |
| 编辑资料 | 无字数提示 | 昵称 / 签名右上角**实时字数计数**（满格转番茄红），输入按码点截断（emoji 不被劈开） |
| 设置 | 账号 / 提醒 / 隐私 / 关于 | 加 **意见反馈**（textarea + 联系方式 + 提交按钮）；关于页加 **用户协议 / 隐私政策** 入口与新页；品牌语「种成一片森林」→「种成一片番茄园」 |

- 三端保持同构（仅外壳不同）：`index`=手机框、`web`=桌面浏览器框 + 左侧导航、`miniprogram`=微信小程序框。
- 顺带清掉原型里所有旧「森林 / 种树」文案（侧栏模块名、引导页标语、小组件标签、中断 toast、操作提示等），
  仅保留 **等级名「森林守护」** 与 **白噪音「森林」**（与代码一致）。
- **验证**：无头 Chrome 渲染三端「我的」页 + 3D 奖章弹窗，均正常（截图 `.workbuddy/proto_me_2026-10-13.png` / `proto_badge_2026-10-13.png`）。
- **踩坑**：批量脚本替换时 3D 奖章弹窗的收尾少写了一个 `}`（写成 `})()` 而非 `})()}`），
  导致 web / miniprogram 两端 Babel 编译失败、整页白屏（index 是手工改的，没问题）。
  用 `--enable-logging=stderr --v=1` 抓到 `Unexpected token, expected "}"` 后定位修复。

### 文档 `memory-bank/`

- `PRD.md`：FR-5 补等级公式 / 6 段称号 / 番茄园等级 / 徽章稀有度 / 编辑资料；FR-8 补整卡点击跳转；
  页面清单加 `About` / `Agreement` / `Feedback`；验收标准 5、8 修正；6.1 与 6.2 表格同步。
- `DESIGN.md`：组件规范新增「等级卡（仿小黑盒）/ 徽章墙 / 3D 奖章 / 番茄园 / 编辑资料弹窗」；
  「我的」页结构改为番茄园 + 徽章墙；小组件 2×4 描述里的「森林」改「番茄园」。
- `ARCHITECTURE.md`：分层补 `BadgeIcon` / `CoinBadge`；路由补三个新页与卡片点击两条落地链路；
  关键机制补 `tomatoStats()` / `expForLevel` / `recalcBadges`；组件职责表与 actions 列表更新。
- `DATA_MODEL.md`：`BadgeItem` 加 `iconKey` / `tier`、新增 `TomatoStats`；常量表补成长体系常量；
  存储 key 补 `qf_feedback_<userKey>`；action 表补 `data.*`（含 `saveProfile` 字段级合并）；云表补 `user_data_self`；校验规则「森林」改番茄园。
- `TASKS.md`：A7 / A8 / A10 / A11 / C4 措辞更新；新增 A17（等级经验公式统一）/ A18（徽章稀有度 + 3D 奖章）/ A19（关于 / 协议 / 反馈 + 编辑资料计数）。

