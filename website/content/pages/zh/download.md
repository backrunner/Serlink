---
title: "发行与下载"
description: "从 App Store 获取 Serlink，查看系统要求或从源码构建桌面版。"
---

## App Store

[在美区 App Store 查看 Serlink](https://apps.apple.com/us/app/serlink-ssh-sftp-terminal/id6780579821)。能否下载取决于 Apple 账户所在的国家或地区。

iPhone 和 iPad 版 **1.0.1** 改进了终端文字的选择与复制，调整了会话标签页、工具栏和设置。首次使用时，可按[入门指南](/docs)连接第一台主机。

## 系统要求

| 平台 | 系统要求 |
| --- | --- |
| iPhone 和 iPad | iOS 15 或 iPadOS 15 及以上 |
| Mac | macOS 14 及以上 |
| Windows | Windows 10 1809 及以上，x64 |
| Linux | x64 或 arm64，需要 glibc 2.34 及以上、GTK 3.24 和 libsecret |

macOS 独立 DMG、Windows 安装包和便携 ZIP、Linux 的 `.deb` 和 `.tar.gz` 包将通过 [GitHub Releases](https://github.com/backrunner/Serlink/releases) 发布。首次发布前，可从源码构建这些版本。

## macOS 版本区别

**Mac App Store 版**在 macOS 沙盒中运行，支持远程 SSH、SFTP 和 [HTTP 方式的 MCP 访问](/docs/agents)。

如需本地终端标签页、系统 SSH Agent 认证、导入 OpenSSH 配置或使用 MCP stdio 辅助程序，请选择**直接发行版**。

## 从源码构建

在 macOS 上，安装 Xcode 和 `.fvmrc` 指定的 Flutter SDK。

```sh
git clone https://github.com/backrunner/Serlink.git
cd Serlink
flutter pub get --enforce-lockfile
flutter run -d macos
```

打包步骤见 [macOS](https://github.com/backrunner/Serlink/blob/main/docs/macos_release.md)、[Windows](https://github.com/backrunner/Serlink/blob/main/docs/windows_release.md) 和 [Linux](https://github.com/backrunner/Serlink/blob/main/docs/linux_release.md) 构建指南。再发行前请阅读[许可说明](/licenses)。
