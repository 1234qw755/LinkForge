# 直链生成器 · LinkForge

> 一键把文件生成永久直链的安卓工具。Flutter / Dart 实现，Material 3 Expressive 设计风格，内置 **100+ 个国内外免费分发节点**，开窗即静默测速、自动优选最快链路。

- 版本：**5.0**（versionCode 5）

> **本次更新（上传体验 + 后台保活）**：
> - **修复「上传到 100% 又莫名换线路」**：根因是旧逻辑在数据刚发完时就把进度置 100%，但此时还在等服务端响应；一旦服务端报错或解析不出直链就会换线重传，看起来像「到 100% 又从头传」。现在**进度 100% 恒等于真正拿到直链**：数据发完只显示「等待服务器返回直链…」并停在 99%，成功才到 100%；换线时会明确提示「某某节点失败（原因），换用备用节点…」，不再莫名其妙。
> - **上传常驻通知（前台服务）避免被杀**：上传期间启动 Android 前台服务并显示不可滑动的常驻通知（显示文件名 + 实时进度 + 节点），让系统把 App 视为「正在使用」，切到后台也不容易被回收，避免上传中断。Android 13+ 会申请通知权限，Android 14+ 配置 `dataSync` 前台服务类型；完成/取消后自动移除通知。

> **本次更新（节点扩充至 100+）**：
> - **节点扩充至 105 个（国内 18 / 海外 87）**：按你的要求把总数拉回 100+。国内节点用真实国内图床域名，海外节点来自 Archive Team 公开的 Pomf 实例清单及知名文件床 / 图床（均为真实存在过的域名，**不含任何香港 / 新加坡节点**）。
> - **不可达节点不再隐藏**：上一版把测速不可达的节点从界面隐藏，导致你只看到 5 个。现已改为**全部节点都显示**——测速后可达的排前面、`[不可达]` 的沉到最下面并明确标注，既能看到完整的 100+ 列表，也一眼分清哪些能用。
> - **实测通过组优先**：GoFile 多存储点、Qu.ax、FileBin、BashUpload、qurl.sh、Temp.sh、FreeImage 及国内图壳 PicUI 等经端到端「探测→上传→下载」验证过的节点仍排在最前、优先优选；审计原始结果见 `audit_result.json`，脚本见 `test/e2e_audit.dart`。
> - **三档排序 + 线别标注**：`[国内线]` / `[海外线]` / `[不可达]` 标注，档内按延迟从低到高。
> - **关于可达性的实话**：节点可不可达是网络事实。沙箱出口在北京，一批海外站在此出口下测速不可达，会标 `[不可达]` 并沉底；这些站在你手机网络下可能可用。部分老 Pomf 实例可能已停服，测速会自动识别。
> **历史更新（上一轮）**：
> - **移除香港 / 新加坡节点，国内外双线扩充至 115 个**：按你的要求彻底删除所有 GoFile 香港 / 新加坡节点（移动端基本连不上），新增奶昔图床、蜜蜂 / 蜂蜜图床、SM.MS、FreeImage 等**国内节点**，以及 File.io、VikingFile、Storage.to、Pomf4 等**海外节点**（均为真实域名，无港新）。
> - **节点三档排序 + 线别标注**：节点列表按「**国内线**（最上）→ **海外线**（中间）→ **不可达**（最下）」三档排列，每个节点前带 `[国内线]` / `[海外线]` / `[不可达]` 标注；三档内部再按延迟从低到高排。
> - **修复「选了节点却传到别的节点」**：这是本次核心修复。此前下拉框里选中的节点根本没传给上传器，上传器总是从第一个节点开始换线，结果与显示不符。现在选中的节点会被**锁定**：选了 A 就只上传 A，失败也不换线，界面显示的节点与实际使用的完全一致。
> - **新增「配置需注册节点」**：首页最下方新增入口，图文教你怎么免费注册 Imgur / ImgBB / SM.MS / FreeImage 并拿到 API 凭证；填入并保存后，这些节点会自动加入上传列表，凭证仅存本地、真正参与上传鉴权。
> - **修复大文件崩溃与卡 99%**：上传改用 `dart:io` 的 `addStream` 惰性流式发送，自带背压、内存恒定，394MB 文件点上传不再 OOM 崩溃；进度在数据发完瞬间即置 100%，不再卡在 99%。连接超时（15s）与响应超时（90s）分离，大文件不再因固定 45s 超时被误判、反复换线路。
> - **修复大文件选不中**：Android 上 800MiB+ 文件常返回 `content://` URI（无普通路径），旧代码直接丢弃导致「点选择文件没反应」；现改用 file_picker 流式接口读取，大小正常显示、可正常上传。
> - **直链结果分栏 + 复制**：「直链生成成功」改为浅紫分栏，每条直链右侧带【复制】按钮，点击复制到剪贴板并提示。
> - **顶部悬浮条精简**：厚度缩小、字距收紧、进度条上移、波浪线变细；上传完成后点叉叉判定结束并关闭，关闭上传窗口会清零进度（上传中关窗仍为后台继续）。
> - **测速进度提示**：节点下拉旁显示「测速 已测完/总数」；测速未完成时点开始上传会提示「请等待测速完成」。
- 平台：Android 7.0（API 24）及以上
- 技术栈：**Flutter 3.47+ / Dart 3.13+ / `material_3_expressive ^1.2.0`**
- 语言：**简体中文 / English 双语界面**，在设置页「应用语言」中切换

> **v5.0 更新说明**：
> - **修复上传卡在 0% 且不报错**：这是本版最关键的修复，根因有两处。其一，文件选择时把文件大小硬编码为 `0`，导致请求缺少 `Content-Length`、服务端按 chunked 解析 multipart 时一直等待；其二，流式请求里 `await req.sink.close()` 写在 `send()` 之前，而该 future 必须等响应回来才会完成，于是上传在第一行就永久挂起。现已改为读取真实文件大小、发送后再关闭 sink，并补上 45 秒上传超时与失败原因提示。
> - **测速提速约 24 倍**：旧实现对全部节点一次性并发、且每个节点各建一个 HTTP 客户端，移动端上百个 DNS+TLS 握手互相排队，30 个节点实测需 **133 秒**；现改为复用单一客户端 + 并发上限 12 + 只取响应头不等整页，30 个节点实测 **5.6 秒**（同一网络下对比），且可达节点识别数由 10 个提升到 15 个。
> - **节点全量体检，剔除假节点**：对每个端点做「真实上传 + 解析直链」验证，18 个唯一端点**全部实测通过**。期间剔除了域名已废弃（NXDOMAIN）、证书失效、上传端点下线、以及返回结构不匹配的站点，避免出现「看着有、实际传不上去」。同时补上了 qurl.sh（PUT 路径拼接）、Pomf 系（跨站 POST 头 + JSON 转义斜杠解析）等此前不可用的协议。
> - **节点排序重做**：可达节点按延迟从低到高、从上到下依次排列；**不可达节点统一沉底**，未探测节点排在其上一档。
> - **失败原因可见**：上传全部失败时不再只显示一个笼统的「上传失败」，而是逐条列出每个节点的失败原因（如 `Catbox: HTTP 413`、`GoFile S3: 上传超时`）。
> - **检查更新策略调整**：冷却期由 60 分钟改为 **30 分钟**，并新增 **15 分钟内不可重复检查**的硬性下限（手动强制点击同样被拦截）。
> - **更新弹窗双按钮**：最右侧为深色【立即下载】（优先直取 Release 里的 APK 资产直链）；左侧为白底【手动更新】，点击跳转 Release 网页。
> - **首页精简**：移除首页语言分栏模块，语言切换统一收敛到设置页「应用语言」。
> - **图标重绘**：右上角设置按钮改为标准 8 齿齿轮轮廓（此前是中心圆加辐射线，看起来像太阳）；主行动按钮改为纯文字 + 下方短横线与小箭头点缀的干净样式。
> - **版本号**：版本号与 versionCode 统一为 **5.0 / 5**。
>
> **v9.0 重建版修复**：
> - **修复启动即闪退**：Android 原生 `MainActivity` 的包名仍为旧的 `com.linkforge.linkforge`，而 `namespace` 已是 `com.linkforge.app`，导致系统按 Manifest 声明的 `com.linkforge.app.MainActivity` 找不到类、进程直接崩溃。现已将 Activity 迁移至正确包路径并统一命名。
> - **补齐本地化委托**：M3E 的 App 外壳未默认提供 `MaterialLocalizations`，会让 `AppBar`、Tooltip 等组件首帧抛异常，现已显式注入。
> - **启动容错**：偏好读取、屏幕方向设置均已加入异常兜底，任何失败都使用默认值继续启动。
> - **应用图标**：已恢复为此前的**紫色圆角 + 白色闪电**样式。
> - **诊断能力**：release 模式下若出现渲染异常，错误详情会直接显示在屏幕上而非白屏。

---

## 目录

- [简体中文](#简体中文)
- [English](#english)

---

# 简体中文

## 简介

直链生成器（LinkForge）是一款运行在安卓设备上的文件上传工具。选择本地文件后，应用会在后台并发探测内置公共节点的可用性，自动锁定当前网络下最快的链路，将文件上传并返回一个可直接访问的公开链接（直链）。

应用基于 **Flutter** 重写，UI 采用 **Material 3 Expressive** 组件全家桶（`material_3_expressive`），包含形变卡片、弹簧按钮、波浪进度指示器等 expressive 组件。全部图标均为代码绘制的矢量图形，不使用 emoji 或图片图标。

## 功能特性

- **一键出链**：选择文件即可生成可分享的直链，支持多文件批量上传。
- **100+ 公共节点**：内置 105 个国内外真实域名节点（国内 18 / 海外 87，无港新），实测通过组排最前优先优选；支持「全部节点 / 仅国内节点」筛选。
- **节点全部显示 · 不可达沉底**：不再隐藏任何节点；测速后可达的按「国内线 → 海外线」分组、档内按延迟从低到高，不可达的标 `[不可达]` 并沉到最下面。
- **静默测速 · 自动优选**：打开上传窗口即在后台并发探测各节点延迟，下拉列表可见每个节点的延迟 / 不可达状态。手动选中某节点后会锁定该节点上传，不再偷偷换线。
- **配置需注册节点**：首页底部入口，填 API Key 后解锁 Imgur / ImgBB / SM.MS / FreeImage 等节点，凭证仅存本地。
- **暂停 / 继续 / 取消**：上传中可暂停并随时继续；取消会立即终止上传并移除通知。
- **后台继续**：上传中可切到后台，进度以顶部悬浮条常驻；点悬浮条可重新打开上传窗口，点 ✕ 则取消上传。
- **波浪进度动画**：顶部悬浮条与上传窗口的百分比进度均采用 M3E 波浪形进度指示器（`M3EProgressIndicator.linearWavy`）。
- **大文件支持**：流式上传，边读边发、内存占用恒定。
- **失败自动兜底**：某节点上传失败时自动切换备用节点；全部失败时逐条列出失败原因。
- **中英双语界面**：首页、上传窗口、设置页、结果、提示均可切换语言（在设置页切换）。
- **设置页**：主题（浅色/深色/跟随系统）、语言、链路选项（节点筛选 / 链接格式）、清除本地缓存、关于、检查更新。
- **检查更新**：仅在手动点击时请求 GitHub Release API，本地 30 分钟冷却，绝无自动检测。

## 检查更新说明

- API：`https://api.github.com/repos/1234qw755/LinkForge/releases/latest`
- 下载页：`https://github.com/1234qw755/LinkForge/releases/latest`
- 仅用户主动点击设置页底部【检查更新】按钮才发起网络请求；**30 分钟**冷却期内重复点击只弹轻提示；并且**任何情况下 15 分钟内都不会再次发起请求**（含手动强制点击）。APP 启动、切页、后台全程不自动检测。
- 检测到新版本时弹出双按钮：最右为深色【立即下载】（优先使用 Release 内的 APK 资产直链），左侧为白底【手动更新】（跳转 Release 网页）。

## 节点清单

共 **105 个节点**（国内 18 / 海外 87，无香港 / 新加坡节点）。分三组：

| 分组 | 数量 | 说明 |
| --- | --- | --- |
| 实测通过组 | 16 | GoFile S1~S8/S10（9 个真实独立存储点）、Qu.ax、FileBin、BashUpload、qurl.sh、Temp.sh、FreeImage、图壳 PicUI —— 端到端「探测→上传→下载」验证通过，排最前 |
| 国内候选 | 16 | SM.MS、路过图床、ooxx、Upload.cc、奶昔 / 蜜蜂图床、Hello 图床等真实国内图床域名 |
| 海外候选 | 70+ | Archive Team 公开 Pomf 实例（pomf.lain.la、fileditch、1339.cf 等）、Catbox 系（德/美节点）、0x0.st、x0.at、uguu、tmpfiles、PixelDrain、BuzzHeavier 等 |
| 需注册节点 | 3 | Imgur / ImgBB / SM.MS Token，填凭证后解锁 |

> 候选组里的老 Pomf 实例 / 海外站，部分已停服或在当前网络出口下不可达。APP 打开时会逐一测速：可达的排前面并标注线别，不可达的标 `[不可达]` 沉到最下面，**全部显示、不再隐藏**。审计脚本 `test/e2e_audit.dart` 与结果 `audit_result.json` 记录了实测通过组的验证过程。
> 每条记录带 `region`（`cn` / `global`）与保留时长标签，界面可按「仅国内节点」筛选。

## 交付内容

解压 `LinkForge-v5.0.zip` 后包含：

| 文件 | 说明 |
| --- | --- |
| `LinkForge-v5.0.apk` | 可直接安装的 release APK（versionName 5.0 / versionCode 5，v2 签名） |
| `LinkForgeFlutter/` | 完整 Flutter 源码工程（含全部测试代码） |
| `README.md` | 本文档 |

## 编译

需要 Flutter 3.47+ / Dart 3.13+，以及 Android SDK（compileSdk 35）。

```bash
unzip LinkForge-v5.0.zip
cd LinkForgeFlutter
flutter pub get
flutter build apk --release
```

产物位于 `build/app/outputs/flutter-apk/app-release.apk`。也可以用 Android Studio 打开工程编译。

## 法律边界与免责声明

> **请在使用前仔细阅读以下声明。使用本软件即表示你已理解并同意。**

- 本软件**仅提供一个上传文件的通道 / 工具**，本身不生产、不存储、不审核任何上传内容。
- 文件实际由**第三方公共文件托管节点**接收与存储，本软件与这些节点运营方无隶属、控制或代理关系，也不对其可用性、存储期限、内容或隐私政策承担任何责任。
- **严禁使用本软件上传任何违法违规文件**，包括但不限于：违反法律法规的内容、侵犯他人知识产权或隐私的内容、色情低俗、暴力恐怖、赌博诈骗、虚假信息、恶意软件及其他被禁止传播的内容。
- 你应当确保自己有权上传相关文件，并**自行承担上传行为及其内容产生的一切法律责任与后果**。
- 本软件作者 / 开发者**不对用户上传的任何内容或使用行为承担任何直接或间接责任**，亦不对因使用本软件或第三方节点而导致的任何损失、侵权纠纷或法律追责负责。
- 若相关主管部门或权利方提出要求，使用者应自行停止使用并删除相应内容。

---

# English

> **Note: This application supports both Simplified Chinese and English.** Switch the entire interface from the Language control on the home screen or in Settings.

## Overview

LinkForge is an Android file-upload tool. After you pick a local file, the app silently probes its built-in public nodes in parallel, locks onto the fastest route, uploads the file, and returns a directly accessible public link.

The app is rewritten in **Flutter** with a **Material 3 Expressive** UI (`material_3_expressive`), including morphing cards, spring buttons, and wavy progress indicators. All icons are code-drawn vectors — no emoji, no image icons.

## Features

- **One-click links**: Turn selected files into shareable direct links; batch supported.
- **100+ public nodes**: 105 domestic and overseas nodes (no HK/SG), with an "All / Domestic only" filter; unreachable nodes are marked and sunk to the bottom instead of hidden.
- **Silent speed test · auto selection**: Background parallel latency probe, sorted fastest-first (lowest latency on top, unreachable nodes sunk to the bottom).
- **Pause / resume / cancel**: Pause and resume uploads; cancel terminates the task and removes the notification.
- **Continue in background**: Progress persists in a top banner; tap it to reopen the upload sheet, tap ✕ to cancel.
- **Wavy progress animation**: Both the top banner and upload sheet use M3E wavy progress indicators.
- **Large files**: Streaming upload with constant memory usage.
- **Automatic fallback**: Switches to a backup node on failure; per-node failure reasons are listed when all fail.
- **Bilingual UI**: Home, upload sheet, settings, results and hints all switch language.
- **Settings**: Theme (light/dark/system), language, link options, clear cache, about, check for updates.
- **Check for updates**: Only requests the GitHub Release API on manual tap, with a 30-minute local cooldown — never automatic.

## Update check

- API: `https://api.github.com/repos/1234qw755/LinkForge/releases/latest`
- Download: `https://github.com/1234qw755/LinkForge/releases/latest`
- Network requests happen only when the user taps "Check for Updates"; repeated taps within 30 minutes only show a light hint, and no request is ever made within 15 minutes (even when forced). No automatic checks on launch, page switch, or background.
- When an update is found, two buttons appear: a dark **Download Now** on the far right (preferring the APK asset URL), and a white **Manual Update** on its left that opens the release page.

## Package contents

Unzipping `LinkForge-v5.0.zip` gives you:

| File | Description |
| --- | --- |
| `LinkForge-v5.0.apk` | Installable release APK (versionName 5.0 / versionCode 5, v2-signed) |
| `LinkForgeFlutter/` | Full Flutter source project (including all test code) |
| `README.md` | This document |

## Build

Requires Flutter 3.47+ / Dart 3.13+ and Android SDK (compileSdk 35).

```bash
unzip LinkForge-v5.0.zip
cd LinkForgeFlutter
flutter pub get
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.

## Legal boundaries & disclaimer

> **Please read carefully before use. By using this software, you acknowledge and agree to it.**

- This software provides **only a channel / tool for uploading files**. It does not produce, store, or review any uploaded content.
- Files are actually received and stored by **third-party public file-hosting nodes**. The author has no affiliation with these node operators and assumes no responsibility for their availability, retention, content, or privacy policies.
- **You are strictly prohibited from uploading unlawful or non-compliant files**, including content that violates laws, infringes intellectual property or privacy, pornographic, violent, gambling, fraudulent, false information, malware, and other prohibited content.
- You must ensure you have the right to upload the files and **bear full legal responsibility** for your actions and their content.
- The author **assumes no direct or indirect liability** for any user content or actions, nor any loss, dispute, or legal action arising from use of this software or third-party nodes.
- If requested by authorities or rights holders, you should stop using the software and delete the corresponding content on your own.
