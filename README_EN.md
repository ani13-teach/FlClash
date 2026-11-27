# FlClash · Sticky fork

A Flutter proxy client for Android, Windows, macOS and Linux, based on [chen08209/FlClash](https://github.com/chen08209/FlClash). This fork adds Sticky failover and remains under [GPL-3.0](LICENSE). See [UPSTREAM.md](UPSTREAM.md) for provenance and changes.

[简体中文](README.md) · **English**

## Download and use

Get platform-specific packages from [this fork's Releases](https://github.com/ani13-teach/FlClash/releases). [Upstream releases](https://github.com/chen08209/FlClash/releases) are maintained separately and do not include all fork changes.

1. Import your own compatible subscription or configuration. The app does not supply proxy nodes.
2. Select a profile and proxy group, then enable system proxy or VPN/TUN as needed.
3. For Sticky, apply [tool/sticky_override.js](tool/sticky_override.js) as a subscription override script.

Sticky requires this fork's modified Core. It keeps a healthy current node, switches to an available candidate after failure, and does not switch back when the old node recovers. See [Sticky settings and usage (Chinese)](tool/sticky-failover.md) for probe addresses, intervals and failure confirmation.

![Upstream client UI reference](snapshots/preview.png)

## Features

- Subscriptions, profile import, proxy groups and rules.
- Sticky failover, probe controls and saved selections.
- Connection history, logs, latency tests and rule transfer.
- Script overrides and export, WebDAV backup and sync.
- Light/dark themes and multi-platform layouts.

Android VPN and desktop TUN require platform permissions. Back up before upgrading and redact subscription tokens, node passwords and WebDAV credentials from reports.

## Development

Toolchain baseline: Flutter 3.47.1, Go 1.26.4 and Rust 1.95.0. Android additionally needs JDK 17, SDK 36 and NDK 28.2.13676358; desktop builds need the host's Flutter native development tools.

~~~sh
git clone https://github.com/ani13-teach/FlClash.git
cd FlClash
git -c url.https://github.com/.insteadOf=git@github.com: submodule update --init --recursive
flutter pub get
flutter devices
flutter run -d <device-id> --dart-define=APP_ENV=dev
~~~

The submodule command rewrites GitHub SSH URLs to HTTPS for that invocation only; it does not alter global Git configuration.

~~~sh
flutter analyze --no-fatal-infos
flutter test --reporter expanded
node --test tool/sticky_override_test.cjs
~~~

Builds, signing and packaging are documented in [PROJECT.md](PROJECT.md) and [development commands](.agents/commands.md). Android release signing requires your own configuration; missing configuration falls back to a development ID and key. Check before distributing.

## Attribution and license

Thanks to FlClash, mihomo and their contributors. This fork modifies the Go Core wrapper and client behavior. The Core source is pinned by [.gitmodules](.gitmodules); packages and local plugins retain their own licenses.

Licensed under [GNU GPL v3](LICENSE). Distribute corresponding source and required notices with modified builds. Report fork-specific problems in this repository; upstream channels support upstream releases.
