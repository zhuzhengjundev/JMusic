<div align="center">

# JMusic

**你的音乐，一个 App 装下。**

为手机重写的 Android 音乐播放器：本地曲库即开即用，在线音源通过插件接入。基于 [YesPlayMusic](https://github.com/qier222/YesPlayMusic) 的 Flutter 实现改造。

> **YesPlayMusic 有安卓版吗？** 有，就是这个项目。JMusic 是 YesPlayMusic 的 Android 移植版（非官方），界面与交互按手机重做，插件音源改为独立进程沙箱运行。搜"YesPlayMusic 安卓版 / 手机版 / APK"找到的就是这里。

[![License](https://img.shields.io/badge/license-GPL--3.0-8FE3C0?style=flat-square)](./LICENSE)
[![Platform](https://img.shields.io/badge/platform-Android%208%2B-3DDC84?style=flat-square)](https://github.com/zhuzhengjundev/JMusic/releases/latest)
[![Download](https://img.shields.io/badge/download-latest%20APK-F97E5D?style=flat-square)](https://github.com/zhuzhengjundev/JMusic/releases/latest/download/app-release.apk)

简体中文 | [English](README.en.md)

</div>

## 界面预览

| 首页 | 发现 | 音乐库 | 正在播放（封面） |
| :---: | :---: | :---: | :---: |
| <img src="landing/src/assets/shots/home.jpg" width="180" alt="首页"> | <img src="landing/src/assets/shots/discover.jpg" width="180" alt="发现"> | <img src="landing/src/assets/shots/library.jpg" width="180" alt="音乐库"> | <img src="landing/src/assets/shots/now-playing.jpg" width="180" alt="正在播放（封面）"> |
| 每日推荐、排行榜 | 歌单广场、排行榜 | 年份时间线、排序 | 大封面、三行歌词与声波 |

| 正在播放（歌词） | 搜索 | 专辑 | 设置 |
| :---: | :---: | :---: | :---: |
| <img src="landing/src/assets/shots/lyrics.jpg" width="180" alt="正在播放（歌词）"> | <img src="landing/src/assets/shots/search.jpg" width="180" alt="搜索"> | <img src="landing/src/assets/shots/album.jpg" width="180" alt="专辑"> | <img src="landing/src/assets/shots/settings.jpg" width="180" alt="设置"> |
| 逐行滚动、当前句高亮 | 最近搜索、热门搜索 | 曲目列表、播放全部 | 主题、语言、存储、均衡器 |

| 插件 | 关于 | 导入歌单 | 匹配歌单 |
| :---: | :---: | :---: | :---: |
| <img src="landing/src/assets/shots/plugins.jpg" width="180" alt="插件"> | <img src="landing/src/assets/shots/about.jpg" width="180" alt="关于"> | <img src="landing/src/assets/shots/import-playlist.jpg" width="180" alt="导入歌单"> | <img src="landing/src/assets/shots/import-match.jpg" width="180" alt="匹配歌单"> |
| 音源选择、已安装与去安装 | 版本、GitHub、官网 | 粘贴文本或选择文件 | 逐行搜索、创建歌单 |

## 这是什么

JMusic 是一个面向 Android 手机的音乐播放器。它不内置任何在线音乐服务：开箱就能播放本地音乐，而在线曲库、歌单、歌词、评论等能力全部来自插件。插件运行在 App 内置的 QuickJS 沙箱里，manifest 声明它可以访问哪些网站、本地通道和外部程序。

当前仓库只支持 Android。

## 为什么要用它

- **本地曲库，拿来就能播**：MediaStore 建索引、目录遍历兜底；读取标签、文件夹封面（`cover` / `folder` / `front`）与同名 `.lrc`、`.trans.lrc` 歌词；MP3、FLAC、M4A、AAC、OGG、OPUS、WAV、AIFF、APE 全都能放。
- **音乐库一眼到底**：歌曲、专辑、歌单、艺人四个分类，按加入时间、标题、艺人、专辑排序；歌曲列表右侧常驻年份时间线，一拖就跳到想找的那一年，不用一路往下翻。
- **能找到想听的**：发现页聚合歌单广场、听歌记录与排行榜，华语、欧美、日语、流行、摇滚、民谣、电子按风格筛；搜索保留最近搜索、最近结果与热门搜索，进页面不抢键盘。
- **导入外部歌单**：别处收藏的歌单可以直接搬进来——粘贴每行一首的歌曲清单，或选择 `.txt`、`.csv`、`.json`、`.m3u` 文件；自动去掉行首序号和行尾时长，逐行在当前音源里搜索匹配，结果可逐条删除，确认后一键创建歌单，同名歌单可选择合并。
- **后台不断播**：前台服务 + MediaSession，通知栏、锁屏、蓝牙耳机都能控制；通知栏和锁屏上还有一颗收藏爱心，不用回到 App 就能点赞。切后台、锁屏甚至划掉界面都会继续播放，回来时进度和队列原地恢复。
- **悬浮的玻璃底栏**：底部导航、迷你播放器和按钮都是玻璃胶囊，滚动时内容从下面透出来；弹出菜单改成带遮罩的全宽表单页，标题固定在选项上方，「取消」单独占一栏。歌单页往下滚时，封面、标题、作者与曲目数收进顶部三行栏，搜索框与排序标签也固定在顶部，点歌即播。播放页左右滑动切换封面与歌词，封面页常驻上一句 / 当前句 / 下一句和随节奏起伏的声波，歌词进度线在两行之间平滑滑过。
- **桌面级的播放内核**：libmpv 后台渲染，无缝衔接、ReplayGain 音量归一、10 段均衡器、睡眠定时；拖动进度条先预览，松手才真正跳转。
- **插件即音源**：在线音源全部来自插件，跑在 QuickJS 沙箱中，权限写在 manifest 里；官方插件一键安装，第三方插件粘链接或装本地包；已安装与去安装分开管理，启用的音源标出「正在使用」，多音源逐条校验直链并自动切换。
- **现成的中文音源**：仓库附带两个社区音源插件，免登录即可搜索与播放：**全音源**把搜索合并到咪咕、千千、酷狗、QQ、汽水、哔哩哔哩、街声、5sing、波点与酷我，**音乐坞 MusicDock** 用 GD 音乐台与酷我双线路自动兜底，并接上 Audius、ccMixter、Jamendo 等独立音乐；每条直链播放前先探测，过期签名和错误页不会交给播放器。
- **应用内更新**：启动后自动检查 GitHub Releases，一天一次；发现新版本时提示「去更新」或「不再提示」，跳过的版本不会被再次打扰，而更新的版本仍会提示。也可以随时在「设置 → 关于」里手动检查，新版 APK 直接在 App 内下载（关于页显示进度环）并交给系统安装器，不用自己找安装包。
- **三种主题模式**：跟随系统、亮色、暗色，系统栏图标同步翻转；页面背景取自封面主色，6 种强调色、17 种界面语言。

## 安装

直接下载最新安装包：[**app-release.apk**](https://github.com/zhuzhengjundev/JMusic/releases/latest/download/app-release.apk)，或到 [Releases](https://github.com/zhuzhengjundev/JMusic/releases) 页面查看历史版本。安装包只含 arm64，签名是调试证书。

装好之后不必再回来找安装包：「设置 → 关于」里可以检查更新，新版 APK 直接在 App 内下载并交给系统安装器；启动时发现新版本也会提示，可以跳过当前版本，等下一个版本再提醒。

首次使用本地音乐需要授权：`READ_MEDIA_AUDIO`（读取音频）、通知权限（媒体通知）；Android 11 以上建议额外开启「所有文件访问」，用于读取音频文件旁边的文件夹封面和同名歌词。

## 从源码构建

需要 Flutter 3.50.1 或更高版本（Dart 3.14，自带 QuickJS 的 Build Hooks）、JDK 17、Android SDK。

```sh
git clone https://github.com/zhuzhengjundev/JMusic.git
cd JMusic
flutter pub get
flutter build apk --release --target-platform android-arm64
```

产物在 `build/app/outputs/flutter-apk/app-release.apk`。在 Windows 上如果遇到符号链接报错，可以直接走 Gradle：

```sh
cd android
./gradlew assembleRelease -Ptarget-platform=android-arm64
```

## 插件

插件用来接入在线音源（Emby、Jellyfin、Plex、Subsonic、WebDAV 等服务器，以及 Last.fm / ListenBrainz 记录播放）。在「设置 → 插件」里安装：官方插件一键安装，第三方插件可以粘贴 GitHub 仓库、Release 或 .zip 链接，也可以从本地文件安装。

两个现成的音乐源插件，粘贴 GitHub 仓库地址即可安装（源码也在本仓库的 [`plugins/`](plugins/) 目录）：

- **全音源**：[zhuzhengjundev/jm-plugin-all-music](https://github.com/zhuzhengjundev/jm-plugin-all-music) —— 网易云做目录，搜索合并咪咕、千千、酷狗、QQ、汽水、哔哩哔哩、街声、5sing、波点与酷我，每个结果只从自己的音源播放。
- **音乐坞 MusicDock**：[zhuzhengjundev/ypm-plugin-musicdock](https://github.com/zhuzhengjundev/ypm-plugin-musicdock) —— 网易云目录，音频走 GD 音乐台与酷我双线路并自动兜底，搜索另接 5sing、Audius、ccMixter、Jamendo。

安装插件的本质是在设备上运行别人的代码，请只装你信任的来源；插件能访问什么，见 [SECURITY.md](SECURITY.md)。已安装的插件可以单独检查更新，打开「自动更新」后新版本会在后台装好，需要新权限的版本仍会先向你确认。插件开发接口见[插件开发指南](docs/plugins.zh-CN.md)。

## 官网

主题、截图和下载入口都在官网：<https://zhuzhengjundev.github.io/JMusic/>（支持亮色 / 暗色切换）。

## 赞赏 🍺

如果 JMusic 对你有帮助，欢迎请作者喝杯咖啡。

| 微信赞赏 | 支付宝赞赏 |
| :---: | :---: |
| <img src="docs/donate/wechat.png" width="280" alt="微信赞赏码"> | <img src="docs/donate/alipay.png" width="280" alt="支付宝赞赏码"> |
| 喝点咖啡继续干 | 来包辣条吧~ |

## 与上游的关系

JMusic 是 [qier222/YesPlayMusic](https://github.com/qier222/YesPlayMusic)（Flutter 版）的修改版本，主要改动是把界面和交互改成手机形态（底部导航、底部弹出菜单、队列弹窗、封面 / 歌词滑动切换、沉浸式状态栏、MediaStore 扫描等），补齐亮暗双主题与系统栏适配，并更换了名称与图标。上游的设计和绝大部分代码来自原作者及贡献者。

## 许可证

[GPL-3.0](LICENSE)。第三方组件及其许可证见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。本仓库或插件中提到的第三方音乐服务名称是其各自所有者的商标，仅用于说明兼容性。
