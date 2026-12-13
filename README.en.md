<div align="center">

# JMusic

**All your music, in one app.**

An Android music player: a local library plus plugin-powered online sources, forked from the Flutter rewrite of [YesPlayMusic](https://github.com/qier222/YesPlayMusic).

> **Is there an Android version of YesPlayMusic?** Yes — this project. JMusic is an unofficial Android port of YesPlayMusic: the UI is rebuilt for phones and plugin sources run in a sandboxed process.

[![License](https://img.shields.io/badge/license-GPL--3.0-8FE3C0?style=flat-square)](./LICENSE)

English | [简体中文](README.md)

</div>

## What is this

JMusic is a music player for Android phones. It ships with no online music service: it plays local music out of the box, and online catalogs, playlists, lyrics and comments come from plugins. Plugins run in a QuickJS sandbox built into the app; their manifests declare which websites, local channels and programs they may access.

This repository only supports Android.

## Features

- **Local music**: scanned through MediaStore, with a directory walk as fallback; reads tags, folder cover art (`cover.jpg` / `folder.jpg` / `front.jpg` and friends) and sidecar `.lrc` / `.trans.lrc` lyrics. Supports MP3, FLAC, M4A, AAC, OGG, OPUS, WAV, AIFF and APE.
- **A library you can scan**: songs, albums, playlists and artists in four tabs, sorted by date added, title, artist or album, with a year scrubber on the right edge that jumps straight to the year you want.
- **Discover and search**: a discover feed with playlist squares, listening history and charts, filterable by Chinese, Western, Japanese, pop, rock, folk and electronic styles; search keeps recent queries, recent results and hot searches, and leaves the keyboard down until you tap the field.
- **Playlist import**: bring a playlist saved elsewhere into JMusic by pasting a list with one song per line, or picking a `.txt`, `.csv`, `.json` or `.m3u` file; list numbers and trailing durations are stripped, every line is searched against the current source, entries can be dropped from the match sheet, and the playlist is created in one tap, merging into an existing one of the same name if you choose.
- **Background playback**: a foreground service and MediaSession keep the music going, with controls on the notification, the lock screen and Bluetooth headsets; the shade and lock screen also carry a heart that shows and toggles whether the current track is saved, so you never have to reopen the app. The queue resumes where you left it.
- **Phone-first UI**: bottom navigation, the mini player and buttons float as glass capsules with the content showing through, and sheets open as full-width forms under the dialog scrim, with the title pinned above the scrolling options and Cancel on its own row. Scrolling a playlist folds its cover, title, owner and track count into a pinned three-line bar, with the search box and sort strip staying at the top. Swipe the player between cover and lyrics, with the previous, current and next line plus a waveform that moves with the beat.
- **Playback**: libmpv under the hood, with gapless transitions, ReplayGain normalization, a 10-band equalizer and a sleep timer; dragging the progress bar previews the position and only seeks when you let go.
- **Multiple sources**: local music and plugin-provided sources are separate; Home, Search and playlists follow the current source, and installed plugins are managed apart from the ones you can still add, with the active source marked as in use.
- **Ready-made sources**: the repository also ships two community source plugins, both no-login: **All Music** uses the NetEase catalog and merges search across Migu, Qianqian, Kugou, QQ, Soda, Bilibili, StreetVoice, 5sing, Bodian and Kuwo, with each result playing from its own source; **MusicDock** keeps the NetEase catalog with automatic GD Music Station / Kuwo fallback, plus 5sing, Audius, ccMixter and Jamendo. Every stream is probed before playback, so expired links and error pages never reach the player.
- **In-app updates**: the app checks GitHub Releases shortly after launch and once a day; when a newer version is out it offers "Update" or "Don't remind me", the skipped version stays quiet while a later release prompts again. Settings → About also checks on demand, downloads the new APK with a progress ring and hands it to the system installer, so you never have to hunt for a package.
- **Looks**: three theme modes (follow the system, light, dark), album and Now Playing backgrounds taken from the cover's dominant color, 6 accent colors and 17 interface languages.

## Install

Download the latest APK from [Releases](https://github.com/zhuzhengjundev/JMusic/releases), or build it from source (below). The current package is arm64 only and signed with a debug certificate.

Once installed you never need to come back for a package: Settings → About checks for updates, downloads the new APK in the app and hands it to the system installer; a fresh release is also offered on launch, and you can skip that version and wait for the next one.

The local library asks for `READ_MEDIA_AUDIO`, and for notification permission to show the media controls. On Android 11 and later, also grant "All files access" so folder covers and sidecar lyrics next to the audio files can be read.

## Building from source

Requires Flutter 3.50.1 or later (Dart 3.14, with Build Hooks compiling the bundled QuickJS), JDK 17 and the Android SDK.

```sh
git clone https://github.com/zhuzhengjundev/JMusic.git
cd JMusic
flutter pub get
flutter build apk --release --target-platform android-arm64
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk`. Or drive Gradle directly:

```sh
cd android
./gradlew assembleRelease -Ptarget-platform=android-arm64
```

## Plugins

Plugins add online sources (Emby, Jellyfin, Plex, Subsonic and WebDAV servers, plus Last.fm / ListenBrainz scrobbling). Install them in Settings → Plugins: official ones are one click, third-party ones take a GitHub repository, Release or .zip link, or a local file.

Two ready-made source plugins install from their GitHub repository link (the source also lives in the [`plugins/`](plugins/) directory):

- **All Music** ([zhuzhengjundev/jm-plugin-all-music](https://github.com/zhuzhengjundev/jm-plugin-all-music)): the NetEase catalog, with search merged across Migu, Qianqian, Kugou, QQ, Soda, Bilibili, StreetVoice, 5sing, Bodian and Kuwo, each result playing from its own source.
- **MusicDock** ([zhuzhengjundev/ypm-plugin-musicdock](https://github.com/zhuzhengjundev/ypm-plugin-musicdock)): the NetEase catalog with GD Music Station / Kuwo audio and automatic fallback, plus 5sing, Audius, ccMixter and Jamendo in search.

Installing a plugin means running someone else's code on your device, so only install what you trust; see [SECURITY.md](SECURITY.md) for what plugins may reach. Installed plugins can check for updates on their own, and with auto update on a new version installs in the background, while versions that need new permissions still ask first. The plugin development API is documented in the [plugin guide](docs/plugins.md).

## Support 🍺

If JMusic is useful to you, you can buy the author a coffee.

| WeChat | Alipay |
| :---: | :---: |
| <img src="docs/donate/wechat.png" width="280" alt="WeChat tip QR code"> | <img src="docs/donate/alipay.png" width="280" alt="Alipay tip QR code"> |
| Keep the coffee flowing | Grab a bag of chips for me |

## Relationship to upstream

JMusic is a modified version of [qier222/YesPlayMusic](https://github.com/qier222/YesPlayMusic) (the Flutter rewrite). The main changes reshape the interface for phones (bottom navigation, bottom-sheet menus, immersive status bar, MediaStore scanning) and rename the app and its icon. The design and most of the code come from the upstream author and contributors.

## License

[GPL-3.0](LICENSE). Third-party components and their licenses are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Names of third-party music services mentioned in this repository or in plugins are trademarks of their respective owners, used only to describe compatibility.
