<p align="center">
  <img src="docs/assets/serlink-readme-icon.png" width="96" height="96" alt="Serlink app icon">
</p>

<h1 align="center">Serlink</h1>

<p align="center">
  <strong>A private SSH terminal and SFTP workspace for remote machines.</strong>
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: AGPL-3.0-or-later" src="https://img.shields.io/badge/license-AGPL--3.0--or--later-111827"></a>
  <img alt="Status: active development" src="https://img.shields.io/badge/status-active%20development-0f766e">
  <img alt="Platforms: macOS, Windows, Linux, iOS" src="https://img.shields.io/badge/platforms-macOS%20%7C%20Windows%20%7C%20Linux%20%7C%20iOS-2563eb">
</p>

<p align="center">
  <a href="https://serlink.alkinum.com"><strong>Website</strong></a> |
  <a href="https://serlink.alkinum.com/docs/">Documentation</a> |
  <a href="https://apps.apple.com/us/app/serlink-ssh-sftp-terminal/id6780579821">App Store (iOS/iPadOS)</a> |
  <a href="https://serlink.alkinum.com/support/">Support</a>
</p>

<table>
  <tr>
    <td><img src="website/static/screenshots/en/02-terminal.jpg" alt="Serlink SSH terminal session on macOS" /></td>
    <td><img src="website/static/screenshots/en/03-sftp.jpg" alt="Serlink SFTP remote file browser on macOS" /></td>
  </tr>
</table>

Serlink brings SSH sessions, SFTP transfers, host profiles, command snippets,
and encrypted sync into one focused Flutter app. It is built for people who
move between servers often and want their connection data to stay private.

> iPhone and iPad builds are available on the [US App Store](https://apps.apple.com/us/app/serlink-ssh-sftp-terminal/id6780579821).
> Desktop builds for macOS, Windows, and Linux are in active development and can
> be built from source below while public GitHub Release packages are prepared.

## Highlights

| Area | What Serlink already does |
| --- | --- |
| Terminal workspace | SSH tabs, local terminal tabs, split panes, reconnect-in-place, buffer search, paste guard, startup commands, ZMODEM, and local/remote/SOCKS port forwarding. |
| SFTP and transfers | Remote directory browsing, file actions, bounded text preview/edit, upload/download queues, progress details, pause/resume/retry, and conflict handling. |
| Hosts and credentials | Host profiles, password identities, private keys, OpenSSH certificates, known-host verification, jump hosts, tags, and OpenSSH config import/export. |
| Private vault | Encrypted Drift/SQLite storage, recovery keys, encrypted backups, secure-storage secrets, biometric unlock where available, and background privacy controls. |
| Encrypted sync | WebDAV sync, private CloudKit sync on Apple platforms, device records, conflict review, tombstones, remote repair, TLS diagnostics, and certificate pinning. |
| AI Watch | Use a paired iPhone to send a task, authorize a command or take control of a time-limited watch on a direct-distribution Mac. Pair with the built-in [Serlink relay](docs/watch.md#serlink-relay), private iCloud or a [self-hosted relay](workers/watch-relay/README.md). |
| MCP server | Authorized agents can manage SSH jobs, snippets, SFTP transfers and saved results through the local desktop app. See the [MCP guide](docs/mcp_agent.md). |
| Daily workflow | Command snippets, transfer history, redacted diagnostics, and app localization for English, Simplified Chinese, and Japanese. |

## Platform Snapshot

| Platform | Status |
| --- | --- |
| macOS | Primary desktop target. Notarized direct DMG builds with local terminal tabs are packaged for tagged [GitHub Releases](https://github.com/backrunner/Serlink/releases) (build from source below until the first public desktop release is published); App Store and TestFlight tooling is in progress. |
| iOS | Available for iPhone and iPad on the [US App Store](https://apps.apple.com/us/app/serlink-ssh-sftp-terminal/id6780579821), with CloudKit sync, touch workspace, and document gateway. |
| Windows | Installer and portable builds (Windows 10 1809+, x64) are packaged for tagged [GitHub Releases](https://github.com/backrunner/Serlink/releases). See [docs/windows_release.md](docs/windows_release.md). |
| Linux | `.deb` and portable `.tar.gz` builds for x64 and arm64 are built by CI for tagged [GitHub Releases](https://github.com/backrunner/Serlink/releases) (glibc 2.34+: Ubuntu 22.04, Debian 12, Fedora 35 and newer). Wayland and distro QA beyond Ubuntu are pending. See [docs/linux_release.md](docs/linux_release.md). |
| Android | Not an active release target right now. |

## Website and support

The official site targets `serlink.alkinum.com`; its custom svedocs source,
usage documentation and deployment instructions are in [website/](website/README.md).
Support uses the [OnFire form](https://serlink.alkinum.com/support/).
Website availability, ticket creation and reply delivery are verified separately.

## Development

Requirements:

- Flutter SDK compatible with Dart `^3.14.0` (Flutter 3.50.3 or later)
- Desktop Flutter toolchain for the target OS
- Xcode command line tools for Apple platforms
- Visual Studio C++ desktop workload for Windows
- GTK/clang tooling normally required by Flutter desktop on Linux, plus
  `libsecret-1-dev` (see [docs/linux_release.md](docs/linux_release.md))

Install dependencies:

```sh
flutter pub get
```

Run the app:

```sh
flutter run -d macos
flutter run -d windows
flutter run -d linux
```

Check the project:

```sh
flutter analyze
flutter test -r expanded
```

Release helpers and platform runbooks live in `docs/`:

- [Development release commands](docs/development_release_commands.md)
- [iOS release](docs/ios_release.md)
- [macOS release](docs/macos_release.md)
- [macOS submission materials](docs/release/macos/README.md)
- [Dependency and application review](docs/release/review-2026-09-30.md)
- [CloudKit production release](docs/cloudkit_production_release.md)
- [macOS distribution](docs/macos_distribution.md)

## Repository Map

```text
lib/
  app/          app shell, dependency wiring, router, and theme
  core/         shared ids, failures, runtime, security, and logging
  database/     Drift database and recovery helpers
  design_system/Serlink UI primitives and tokens
  features/     vault, hosts, identities, ssh, terminal, sftp, sync, transfers
  platform/     OS integrations such as secure storage and document gateways

test/           unit, widget, smoke, platform, sync, and release-gate tests
docs/           release, signing, CloudKit, distribution, and schema notes
third_party/    vendored dependencies with local patches
website/        custom svedocs product site and multilingual usage guides
```

## Security Notes

- Host data, identities, snippets, sync settings, and recovery data are designed
  to live in encrypted vault records.
- Transfer history is encrypted in local storage and never synced between devices.
- WebDAV and CloudKit sync store encrypted manifests and encrypted objects, not
  plaintext host data.
- Diagnostic exports are redacted and exclude terminal output, commands, hosts,
  usernames, paths, credentials, and private keys.
- Vault lock prevents new profile resolution. Established SSH and SFTP sessions
  can continue. End AI Watch separately to close its connection and discard a
  separate reconnection key, if enabled.

## License and Brand

Serlink source code is licensed under the GNU Affero General Public License
version 3 or any later version. See [LICENSE](LICENSE).

The Serlink name, logos, icons, app store assets, screenshots, and related
branding materials are not licensed under the AGPL. See
[TRADEMARKS.md](TRADEMARKS.md) for the brand and trademark policy.

This repository vendors a patched copy of `xterm.dart` 4.0.0 under
`third_party/xterm`, which remains under the MIT License. See [NOTICE](NOTICE)
and [third_party/xterm/LICENSE](third_party/xterm/LICENSE).
