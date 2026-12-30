<div align="center">
  <img src="Assets/AppIcon.png" width="132" height="132" alt="眺眺 Eyes Caller 图标">

# 眺眺 · Eyes Caller

**把目光放远一点，也把一天过得柔和一点。**

一款遵循 20–20–20 原则的原生 macOS 远眺提醒工具。

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-7EAE8A?style=flat-square&logo=apple&logoColor=white)
![Swift 6](https://img.shields.io/badge/Swift-6-F4A261?style=flat-square&logo=swift&logoColor=white)
![Local First](https://img.shields.io/badge/data-local%20only-8EC8CE?style=flat-square)
![Release](https://img.shields.io/badge/release-0.1.5-7EAE8A?style=flat-square)

</div>

---

## 为什么做「眺眺」

长时间盯着电脑时，我们常常不是不知道应该休息，而是不想被一个强硬的警报打断。

眺眺采用 **20–20–20 原则**：每使用电脑 20 分钟，看向约 6 米外至少 20 秒。它不会用红色警告催促你，也不会连续弹出通知；它只是把一次休息变成一扇安静的小窗。

> 设计目标不是让你完成更多任务，而是让眼睛在任务之间得到一点空间。

| 20 分钟 | 约 6 米 | 20 秒 |
|:---:|:---:|:---:|
| 安心专注 | 把目光放远 | 给眼睛放松 |

## 设计理念

### 温柔，而不是强制

每轮专注结束时提醒一次。若一直没有处理，眺眺会等到下次「白天开始」时再提醒一次。

### 动画应该帮助理解

专注计时中，小芽沿着进度条前进。窗台上的孩子会眨眼、抬头、轻轻晃脚，围巾随风摆动。远眺时，孩子举起望远镜，动作也慢下来。完成后，孩子放下望远镜闭眼微笑。开启系统的“减少动态效果”后，场景直接显示对应的静态画面。

### 白天明快，夜晚护眼

白天的暖白墙面衬着绿色梯田。入夜时太阳落到山后，月亮升起，星点、农舍的灯光和萤火依次亮起。

### 数据属于用户

远眺次数和主题偏好只保存在当前 Mac 的 UserDefaults 中。没有账号、服务器、追踪器或云端上传。

## 功能一览

- **20 分钟专注计时**：完成远眺后开始下一轮；
- **20 秒远眺引导**：环形倒计时结束后以明显变色提示完成；
- **两种提醒方式**：仅系统通知，或系统通知 + 轻量弹窗；
- **后台提醒**：关闭主窗口后继续计时，菜单栏图标可在设置中隐藏；
- **昼夜模式**：支持手动切换，以及自定义时间自动切换；
- **窗外风景**支持昼夜过渡、云朵飘动和鼠标视差。
- **远眺足迹**可横向浏览全部历史，同时查看今日次数、累计次数与陪伴天数。
- **本地优先**：统计和偏好不离开你的电脑；
- **辅助功能**：支持 macOS“减少动态效果”和较大字体。

## 一次完整的远眺

```text
专注 20 分钟
      ↓
收到一次轻柔提醒
      ↓
点击「开始远眺」
      ↓
看向约 6 米外 20 秒
      ↓
画面变色，完成本轮
      ↓
自动开始下一个 20 分钟
```

## 安装

> [!IMPORTANT]
> 正式版下载：[GitHub Releases](https://github.com/Nu1sance/Eyes-Caller/releases/latest)。v0.1.5 提供 Developer ID 签名并经 Apple 公证的 Apple Silicon（arm64）ZIP，要求 macOS 13+。Intel 安装包尚未提供。

下载 ZIP 并解压，将眺眺拖入 Applications。首次打开仍可能出现 macOS 的正常下载来源确认。下面的源码构建默认使用 ad-hoc 签名，与正式下载包不同。

### 升级并保留远眺历史

先从菜单栏退出眺眺，或在主窗口按 ⌘Q。解压新版 ZIP，把 `EyesCaller.app` 拖到旧版的安装目录，在访达选择“替换”，再打开新版。若过去一直从仓库的 `dist` 目录运行，可以把新版安装到 Applications，并退役旧的开发和发布副本。

远眺历史和偏好保存在当前 macOS 用户的本地设置里。用同一个 macOS 账户替换 App 即可保留它们，无需导入。当前这一轮倒计时会在新版打开时重新开始。

### 从源码构建 macOS App

环境要求：

- macOS 13 或更高版本；
- Swift 6；
- Xcode Command Line Tools 或完整 Xcode。

```bash
git clone git@github.com:Nu1sance/Eyes-Caller.git
cd Eyes-Caller
./Scripts/build-app.sh release
open dist/EyesCaller.app
```

构建结果位于：

```text
dist/EyesCaller.app
```

安装到当前用户的应用目录：

```bash
mkdir -p ~/Applications
rm -rf ~/Applications/EyesCaller.app
ditto dist/EyesCaller.app ~/Applications/EyesCaller.app
open ~/Applications/EyesCaller.app
```

安装后可以在 Finder 的“应用程序”或 Spotlight 中搜索 **EyesCaller** / **眺眺**。

### 快速开发运行

```bash
swift run EyesCaller
```

这种方式适合开发，但它启动的是裸可执行文件：

- macOS 不会为它提供正式 App 身份；
- 系统通知不可注册，眺眺会自动使用小弹窗兜底；
- Dock 可能先把进程显示为 `exec`。

若要验证通知、图标和正常安装体验，请使用 `dist/EyesCaller.app`。

## 使用方法

### 开始与完成远眺

1. 打开眺眺，20 分钟计时自动开始；
2. 到时后点击系统通知或小弹窗；
3. 点击 **开始远眺**，将视线移向约 6 米外；
4. 20 秒结束后，页面会明显变色并播放可选提示音；
5. 下一轮专注计时自动开始。

### 在后台运行

- 点击左上角红叉：隐藏主窗口和 Dock 图标，但不退出；
- 点击顶部菜单栏的双筒望远镜图标即可打开眺眺菜单。
- 选择 **显示眺眺**：恢复主窗口；
- 选择 **立即远眺**：随时开始一次 20 秒远眺；
- 选择 **退出眺眺**：真正结束程序。

在设置中关闭 **在菜单栏显示图标** 后，眺眺会记住这个选择。若主窗口也已隐藏，可从访达或聚焦搜索再次打开眺眺，恢复原窗口并继续当前计时。要重新显示图标，只需打开同一个开关。

### 设置提醒

设置面板提供：

- **仅系统通知**：更安静，提醒保留在通知中心；
- **通知 + 小弹窗**：更容易被注意到；
- **完成提示音**：20 秒结束时播放轻柔声音。

如果通知权限被拒绝或系统通知不可用，眺眺会自动使用小弹窗，避免完全错过提醒。

小弹窗里有一扇木框拱窗。白天，云朵飘过梯田上空。入夜后，月亮和远处的农舍灯火亮起。你可以选择「开始远眺」或「5 分钟后」，也可以点右上角的箭头打开主窗口。

如果昨晚只点了箭头，尚未开始远眺，眺眺会在「白天开始」时按原来的提醒方式再提醒一次。默认时间是 08:00，关闭定时切换昼夜后仍沿用已设时间。手动切换主题不触发提醒，正常计时和预览提醒也不受影响。

### 昼夜模式

- 顶部按钮在白天显示太阳，夜晚显示月亮。点击即可切换。
- 设置中可开启自动切换；
- 默认 `08:00` 进入白天，`20:00` 进入夜晚；
- 点击白天或夜晚开始时间的小时、分钟数字，分别选择新值；
- 自动模式下手动切换会临时保持到下一个计划时间点；
- 主窗口隐藏后，定时切换仍然有效。

### 远眺足迹

点击主界面顶部的格子按钮打开统计。只有完整完成 20 秒的远眺才计入当天。

- 每列是一周，周一在上。默认显示最近 18 周，第一次使用前和未来的日期留空。
- 用触控板横滑或拖动滚动条浏览更早的记录。左右箭头每次翻四周，点击日期范围可跳到指定月份，点击“今天”回到最新记录。
- 悬停查看日期和次数，点击固定。聚焦日历后，方向键可逐日或逐周移动，回车固定，Esc 取消。
- 零次有独立底色。其余日期按全部历史中的单日最高次数连续着色，次数越多，白天的绿色越深，夜晚的绿色越亮。翻页不会改变色阶。

## 隐私

眺眺不包含账号系统，也不会上传使用记录。

本地保存内容：

| 内容 | 存储位置 |
|---|---|
| 远眺统计 | `com.eyescaller.statistics` UserDefaults suite |
| 昼夜偏好 | `com.eyescaller.preferences` UserDefaults suite |
| 提醒方式、声音和菜单栏图标显示偏好 | 当前 App 的 UserDefaults |

## 常见问题

<details>
<summary><strong>按下红叉后，程序是不是退出了？</strong></summary>

没有。红叉会隐藏主窗口和 Dock 图标。即使关闭了菜单栏图标，计时和提醒也会继续。要结束进程，可在主窗口按 ⌘Q，或从菜单栏选择“退出眺眺”。

</details>

<details>
<summary><strong>用户不在电脑前时，提醒会反复弹出吗？</strong></summary>

到时提醒后，眺眺会等待你处理。等待期间每天最多补发一次晨间提醒。如果 Mac 在休眠中错过提醒，唤醒后只提醒一次，即使睡眠跨越了多天。

</details>

<details>
<summary><strong>为什么使用 swift run 时没有系统通知？</strong></summary>

UserNotifications 需要正式 `.app` 的 Bundle Identifier。请使用 `./Scripts/build-app.sh release` 构建并打开 `dist/EyesCaller.app`。

</details>

<details>
<summary><strong>为什么下载到另一台 Mac 后出现安全提示？</strong></summary>

源码默认构建只有 ad-hoc 签名。请下载 GitHub Releases 中已签名、公证的正式安装包；首次打开仍可能出现正常的下载来源确认。

</details>

## 开发

```bash
# Debug
swift build

# Release
swift build -c release

# 本地 App Bundle
./Scripts/build-app.sh release
```

项目结构和不可破坏的行为约束请阅读 [AGENTS.md](AGENTS.md)。

应用图标源稿是 `Assets/AppIcon.svg`，已包含圆角底板和 macOS 图标留白。菜单栏的单色图标源稿是 `Assets/MenuBarIcon.svg`。修改源稿后，在 macOS 上运行 `swift Scripts/generate-icons.swift`，即可重新生成 README 图标、全套 iconset 和应用使用的 ICNS 与菜单栏 PNG。重新构建 App 后生效。

主页与足迹页左上角的 `Views/BrandMark.swift` 和 Dock 共用同一份水薄荷望远镜图标，昼夜模式均保留原色。小弹窗由 `Views/ReminderWindow.swift` 绘制，与主页共用 `Resources/WindowGarden/` 下的木窗、梯田、云朵和盆栽。

## 当前状态

正式分发流程见 [发布指南](Docs/Release.md)。目前尚未包含：

- 登录时自动启动；
- 自动更新；
- 账号、云同步和跨设备统计。

默认的 `dist/EyesCaller.app` 仍是本地开发包；正式产物由 `Scripts/release-app.sh` 单独生成并验证。

---

<div align="center">

愿每一次抬头，都能看见一点更远的地方。 🌿

</div>
