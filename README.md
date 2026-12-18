# FZU Assistant

> 福大助手 — 课表、成绩、考试、校历，开箱即用，本地优先。

<p align="center">
  <img src="https://socialify.git.ci/weijianxian/fzu_assistant/image?custom_language=Flutter&custom_description=%e7%a6%8f%e5%a4%a7%e4%b8%80%e7%ab%99%e5%bc%8f%e6%a0%a1%e5%9b%ad%e5%8a%a9%e6%89%8b+%e2%80%94+%e8%af%be%e8%a1%a8%e3%80%81%e6%88%90%e7%bb%a9%e3%80%81%e8%80%83%e8%af%95%e3%80%81%e6%a0%a1%e5%8e%86%ef%bc%8c%e5%bc%80%e7%ae%b1%e5%8d%b3%e7%94%a8%ef%bc%8c%e6%9c%ac%e5%9c%b0%e4%bc%98%e5%85%88%e3%80%82&description=1&font=JetBrains+Mono&forks=1&issues=1&language=1&logo=https%3A%2F%2Favatars.githubusercontent.com%2Fu%2F33548986%3Fv%3D4&name=1&owner=1&pulls=1&stargazers=1&theme=Auto" width="640" height="320" alt="FZU Assistant" />
</p>

<p align="center">
  <a href="https://github.com/weijianxian/fzu_assistant/releases"><img src="https://img.shields.io/github/v/release/weijianxian/fzu_assistant?logo=github&label=release" alt="Release" /></a>
  <img src="https://img.shields.io/badge/Flutter-3.50.3-02569B?logo=flutter&logoColor=white" alt="Flutter 3.50.3" />
  <img src="https://img.shields.io/badge/Android-ready-3DDC84?logo=android&logoColor=white" alt="Android" />
  <img src="https://img.shields.io/badge/Windows-ready-0078D4?logo=windows&logoColor=white" alt="Windows" />
  <img src="https://img.shields.io/badge/Linux-x86__64-FCC624?logo=linux&logoColor=black" alt="Linux" />
  <img src="https://img.shields.io/badge/macOS%20%26%20iOS-unsigned-555555?logo=apple&logoColor=white" alt="macOS and iOS unsigned" />
</p>

<p align="center">
  <a href="https://github.com/weijianxian/fzu_assistant/releases">下载安装包</a>
  ·
  <a href="https://github.com/weijianxian/fzu_assistant/issues">反馈问题</a>
</p>


## 简介

FZU Assistant（福大助手）是面向福州大学学生的开源校园助手，聚合课表、成绩、考试、校历、学习中心等高频校园服务，开箱即用、本地优先。项目基于 Flutter 构建，以一套代码覆盖 Android、Windows、Linux，并提供 macOS 与 iOS 未签名产物。

## ✨ 功能特性

### 课程表

- 按周查看与下拉刷新，自动合并调课、自定义课程和单次隐藏。
- 横屏自动切换为时间轴周课表，默认定位到今天。
- Android 提供 2×1、2×2 和周课表小组件，可跟随系统动态配色。
- Android 支持早课提醒、课程实况、夜间自动更新，以及按重复日程写入系统日历。
- Windows 支持关闭到托盘，并发送明日课程和课程阶段通知。
- 非 Android 平台可导出 ICS，在本地打开、分享或复制路径。

### 学业与考试

| 分组 | 功能 |
| --- | --- |
| 成绩与学分 | 学业动态、绩点、成绩、学分统计、培养计划 |
| 考试与教室 | 统一考试、考场、历年卷、空教室、教室全天占用 |

- 学业动态在成功获取新的官方数据后，记录新成绩、分数变化和考试安排变化。

### 校园服务

- 学习中心可查询并预约晋江楼 4–5 层座位；Android、iOS 和 macOS 支持现场扫码签到、签退。
- 教务通知、招聘会／宣讲会、嘉锡讲坛、一键评议、教务快捷入口、校园服务与水电缴费。

### 一码通与个性化

- 一码通展示消费码和入馆码，亮码时临时提高屏幕亮度。
- 「我的」提供个人资料、校历，以及教务处与统一身份认证的账号管理。
- 支持中文 / English，经典列表、卡片分组和连续卡片三种风格，深浅色独立设置。
- 支持自定义主题、壁纸和课表色卡；手机可使用系统动态配色。

## 🖥️ 平台支持

| 能力 | Android | Windows | Linux | macOS | iOS |
| --- | --- | --- | --- | --- | --- |
| 课表、学业与校园服务 | ✓ | ✓ | ✓ | ✓ | ✓ |
| 桌面小组件 | ✓ | — | — | — | — |
| 夜间自动更新 | ✓ | — | — | — | — |
| 系统日历写入 | ✓ | — | — | — | — |
| 日历文件导出 | — | ✓ | ✓ | ✓ | ✓ |
| 早课提醒、课程实况 | ✓ | — | — | — | — |
| 明日课程、课程阶段通知 | — | ✓ | — | — | — |
| 现场扫码 | ✓ | — | — | ✓ | ✓ |

## 📦 安装

安装包发布于 [Releases](https://github.com/weijianxian/fzu_assistant/releases)，文件名遵循以下格式：

```text
FZU-assistant-v<版本号>-<平台>-<架构>[-<备注>].<扩展名>
```

| 平台 | 文件 | 说明 |
| --- | --- | --- |
| Android | `android-arm64-v8a.apk` | 另有 `armeabi-v7a`、`x86_64` 和 `universal` |
| Windows | `windows-x86_64-installer.exe` | 便携版为 `windows-x86_64-portable.zip`，需要 WebView2 |
| Linux | `linux-x86_64.deb` | 另有 `.tar.gz`，仅 x86_64 |
| macOS | `macos-universal-unsigned.dmg` | 未签名 |
| iOS | `ios-arm64-unsigned.ipa` | 未签名，不能从 App Store 安装 |

### Linux

```bash
sudo apt install ./FZU-assistant-v<版本号>-linux-x86_64.deb
fzu-assistant
```

安装后可从应用菜单打开「福大校园助手」。卸载：

```bash
sudo apt remove fzu-assistant
```

> [!IMPORTANT]
> 安装包在 Debian forky 上构建，需要兼容的 glibc、GTK 和 WPE WebKit 2.50 及以上。较旧的 Ubuntu / Debian 可能无法安装。登录信息依赖 Secret Service，建议安装 GNOME Keyring。

使用 `.tar.gz` 时请完整解压，保留同目录的 `lib/` 和 `data/`，再执行 `./fzu_assistant`。

> [!WARNING]
> macOS 和 iOS 产物未签名。macOS 首次打开需在系统设置中确认来源；iOS 需自行安装。

## 🚀 快速开始

### 使用者

前往 [Releases](https://github.com/weijianxian/fzu_assistant/releases) 下载对应平台安装包，并按上方的平台说明完成安装。

### 开发者

```bash
git clone https://github.com/weijianxian/fzu_assistant.git
cd fzu_assistant
flutter pub get
flutter run
```

环境要求、目录结构、架构说明、构建与 CI、发布流程等完整技术指南统一维护在 [agents/AGENTS.md](./agents/AGENTS.md)；界面设计规范见 [agents/DESIGN.md](./agents/DESIGN.md)。

## 🧭 项目导航

| 文件 | 说明 |
| --- | --- |
| [README.md](./README.md) | 面向使用者的功能概览、下载与安装说明 |
| [AGENTS.md](./AGENTS.md) | 编码代理的项目规则入口 |
| [agents/AGENTS.md](./agents/AGENTS.md) | 开发技术指南：环境、结构、架构、构建、CI 与发布流程 |
| [agents/DESIGN.md](./agents/DESIGN.md) | Material 3 界面设计与组件规范 |

## 🤝 参与贡献

欢迎提交 Issue 与 Pull Request。开发前请先阅读 [agents/AGENTS.md](./agents/AGENTS.md) 了解项目结构、提交规范与平台差异：

1. Fork 本仓库并新建分支。
2. 提交说明使用一行中文：`<emoji> <type>: <描述>`，例如 `✨ feat: 增加招聘会月历`。
3. 推送分支并提交 Pull Request。

## 🙏 致谢

- [west2-online/jwch](https://github.com/west2-online/jwch)
- [west2-online/fzuhelper-server](https://github.com/west2-online/fzuhelper-server)
