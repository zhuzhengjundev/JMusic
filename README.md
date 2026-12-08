<div align="center">

# JMusic

**你的音乐，一个 App 装下。**

Android 音乐播放器：本地曲库 + 插件接入的在线音源，基于 [YesPlayMusic](https://github.com/qier222/YesPlayMusic) 的 Flutter 实现改造。

[![License](https://img.shields.io/badge/license-GPL--3.0-8FE3C0?style=flat-square)](./LICENSE)

简体中文 | [English](README.en.md)

</div>

## 这是什么

JMusic 是一个面向 Android 手机的音乐播放器。它不内置任何在线音乐服务：开箱就能播放本地音乐，而在线曲库、歌单、歌词、评论等能力全部来自插件。插件运行在 App 内置的 QuickJS 沙箱里，manifest 声明它可以访问哪些网站、本地通道和外部程序。

当前仓库只支持 Android。

## 功能

- **本地音乐**：通过 MediaStore 扫描（目录遍历兜底），读取标签、文件夹封面（`cover.jpg` / `folder.jpg` / `front.jpg` 等）和同名 `.lrc` / `.trans.lrc` 歌词；支持 MP3、FLAC、M4A、AAC、OGG、OPUS、WAV、AIFF、APE。
- **后台播放**：前台服务 + MediaSession，通知栏和锁屏都能控制，切到后台继续播。
- **手机交互**：底部导航、底部弹出的操作菜单、沉浸式状态栏、单击即播放。
- **播放能力**：无缝播放、ReplayGain 音量归一、10 段均衡器、睡眠定时。
- **多个音源**：本地音乐和插件提供的音源各自独立，首页 / 搜索 / 歌单都跟随当前音源。
- **外观**：专辑和正在播放页的背景取自封面主色，另有 6 种强调色可选。

## 安装

从 [Releases](https://github.com/zhuzhengjundev/JMusic/releases) 下载最新 APK，或从源码构建（见下一节）。安装包只含 arm64，签名是调试证书。

首次使用本地音乐需要授权：`READ_MEDIA_AUDIO`（读取音频）；通知权限（媒体通知）；Android 11 以上建议额外开启「所有文件访问」，用于读取音频文件旁边的文件夹封面和同名歌词。

## 从源码构建

需要 Flutter 3.50.1 或更高版本（Dart 3.14，自带 QuickJS 的 Build Hooks）、JDK 17、Android SDK。

```sh
git clone https://github.com/zhuzhengjundev/JMusic.git
cd JMusic
flutter pub get
flutter build apk --release --target-platform android-arm64
```

产物在 `build/app/outputs/flutter-apk/app-release.apk`。也可以直接走 Gradle：

```sh
cd android
./gradlew assembleRelease -Ptarget-platform=android-arm64
```

## 插件

插件用来接入在线音源（Emby、Jellyfin、Plex、Subsonic、WebDAV 等服务器，以及 Last.fm / ListenBrainz 记录播放）。在「设置 → 插件」里安装：官方插件一键安装，第三方插件可以粘贴 GitHub 仓库、Release 或 .zip 链接，也可以从本地文件安装。

安装插件的本质是在设备上运行别人的代码，请只装你信任的来源；插件能访问什么，见 [SECURITY.md](SECURITY.md)。插件开发接口见[插件开发指南](docs/plugins.md)。

## 赞赏 🍺

如果 JMusic 对你有帮助，欢迎请作者喝杯咖啡。

| 微信赞赏 | 支付宝赞赏 |
| :---: | :---: |
| <img src="docs/donate/wechat.png" width="280" alt="微信赞赏码"> | <img src="docs/donate/alipay.png" width="280" alt="支付宝赞赏码"> |
| 喝点咖啡继续干 | 来包辣条吧~ |

## 与上游的关系

JMusic 是 [qier222/YesPlayMusic](https://github.com/qier222/YesPlayMusic)（Flutter 版）的修改版本，主要改动是把界面和交互改成手机形态（底部导航、底部弹出菜单、沉浸式状态栏、MediaStore 扫描等），并更换了名称与图标。上游的设计和绝大部分代码来自原作者及贡献者。

## 许可证

[GPL-3.0](LICENSE)。第三方组件及其许可证见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。本仓库或插件中提到的第三方音乐服务名称是其各自所有者的商标，仅用于说明兼容性。
