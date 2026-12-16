---
title: "Downloads"
description: "Get Serlink on the App Store, check system requirements or build the desktop app from source."
---

## App Store

[Get Serlink on the App Store](https://apps.apple.com/us/app/serlink-ssh-sftp-terminal/id6780579821). Availability depends on your country or region.

On iPhone and iPad, **1.0.1** improves text selection and copying in the terminal and makes session tabs, toolbar actions and settings easier to use. Follow the [getting started guide](/docs) to connect your first host.

## System requirements

| Platform | Requirements |
| --- | --- |
| iPhone and iPad | iOS 15 or iPadOS 15 or later |
| Mac | macOS 14 or later |
| Windows | Windows 10 version 1809 or later, x64 |
| Linux | x64 or arm64, glibc 2.34 or later, GTK 3.24 and libsecret |

The standalone macOS DMG, Windows installer and portable ZIP, and Linux `.deb` and `.tar.gz` packages will appear on [GitHub Releases](https://github.com/backrunner/Serlink/releases). Until the first release, build these versions from source.

## macOS editions

The **Mac App Store** edition runs in the macOS sandbox. It supports remote SSH, SFTP and [MCP over HTTP](/docs/agents).

Choose the **direct build** for local terminal tabs, system SSH agent authentication, OpenSSH configuration import and the MCP stdio helper.

## Build from source

For macOS, install Xcode and the Flutter SDK pinned in `.fvmrc`.

```sh
git clone https://github.com/backrunner/Serlink.git
cd Serlink
flutter pub get --enforce-lockfile
flutter run -d macos
```

For desktop packaging, follow the [macOS](https://github.com/backrunner/Serlink/blob/main/docs/macos_release.md), [Windows](https://github.com/backrunner/Serlink/blob/main/docs/windows_release.md) or [Linux](https://github.com/backrunner/Serlink/blob/main/docs/linux_release.md) build guide. Review the [licenses](/licenses) before redistributing.
