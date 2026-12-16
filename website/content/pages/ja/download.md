---
title: "ダウンロード"
description: "App Store からの入手方法、システム要件、デスクトップ版のビルド手順を確認できます。"
---

## App Store

[App Store で Serlink を見る](https://apps.apple.com/jp/app/serlink-ssh接続とsftp転送/id6780579821)。配信状況は国や地域によって異なります。

iPhone と iPad 向けの **1.0.1** では、ターミナルでのテキスト選択とコピーを改善し、セッションタブ、ツールバー、設定を使いやすくしました。初めて接続する場合は[入門ガイド](/docs)をご覧ください。

## システム要件

| プラットフォーム | 要件 |
| --- | --- |
| iPhone と iPad | iOS 15 または iPadOS 15 以降 |
| Mac | macOS 14 以降 |
| Windows | Windows 10 バージョン 1809 以降、x64 |
| Linux | x64 または arm64、glibc 2.34 以降、GTK 3.24、libsecret |

macOS 用の直接配布版 DMG、Windows 用のインストーラーとポータブル版 ZIP、Linux 用の `.deb` と `.tar.gz` は [GitHub Releases](https://github.com/backrunner/Serlink/releases) で公開する予定です。公開まではソースからビルドできます。

## macOS 版の違い

**Mac App Store 版**は macOS のサンドボックスで動作し、リモート SSH、SFTP、[HTTP 経由の MCP アクセス](/docs/agents)に対応しています。

ローカルターミナルのタブ、システムの SSH エージェントによる認証、OpenSSH 設定の読み込み、MCP の stdio ヘルパーが必要な場合は、**直接配布版**を選んでください。

## ソースからビルドする

macOS では、Xcode と `.fvmrc` で指定された Flutter SDK をインストールします。

```sh
git clone https://github.com/backrunner/Serlink.git
cd Serlink
flutter pub get --enforce-lockfile
flutter run -d macos
```

パッケージの作成手順は [macOS](https://github.com/backrunner/Serlink/blob/main/docs/macos_release.md)、[Windows](https://github.com/backrunner/Serlink/blob/main/docs/windows_release.md)、[Linux](https://github.com/backrunner/Serlink/blob/main/docs/linux_release.md) のビルドガイドをご覧ください。再配布の前に[ライセンス](/licenses)をご確認ください。
