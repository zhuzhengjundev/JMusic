export default {
  htmlLang: 'zh-CN',
  title: 'JMusic — Android 音乐播放器',
  description:
    'JMusic 是一款开源的 Android 音乐播放器。本地曲库扫描与播放开箱即用，在线音源通过插件接入；支持后台播放、ReplayGain、10 段均衡器与睡眠定时，界面跟随封面取色。',
  nav: { download: '下载 APK' },
  hero: {
    tagline: 'Android 音乐播放器：本地曲库 + 插件接入的在线音源',
    download: '下载 APK',
    github: 'GitHub',
    note: 'arm64 · 调试证书签名',
  },
  features: {
    label: 'FEATURES',
    title: '为手机重做的播放器',
    items: [
      { title: '本地音乐', body: '用 MediaStore 扫描手机里的音频，读取文件夹里的封面，自动匹配同名的 .lrc 歌词。' },
      { title: '后台播放', body: '前台服务加 MediaSession，通知栏和锁屏都能控制播放，切到后台也不会断开。' },
      { title: '手机交互', body: '底部导航、底部弹出菜单，沉浸式状态栏跟着页面走。' },
      { title: '播放能力', body: '无缝播放、ReplayGain 音量均衡、10 段均衡器、睡眠定时。' },
      { title: '多音源', body: '本地音乐和你安装的插件并列出现在音乐库与搜索里，在线音源由插件提供。' },
      { title: '外观', body: '界面跟随封面取色，内置 6 种强调色。' },
    ],
  },
  shots: {
    label: 'SCREENSHOTS',
    title: '在手机上长这样',
    lead: '从首页到正在播放，六个主要界面。',
    items: [
      '首页',
      '专辑',
      '正在播放（封面）',
      '正在播放（歌词）',
      '搜索',
      '设置（插件）',
    ],
  },
  install: {
    label: 'INSTALL',
    title: '安装前须知',
    rows: [
      { label: '系统版本', body: '需要 Android 8 及以上。' },
      {
        label: '权限',
        body: '首次使用本地音乐需授予音频读取权限；Android 11 及以上建议开启「所有文件访问」，以读取文件夹封面与同名歌词。',
      },
      { label: '架构', body: '安装包仅含 arm64。' },
    ],
    download: '下载 APK',
  },
  footer: {
    license: 'GPL-3.0',
    basedOn: '基于 YesPlayMusic（qier222）修改',
    github: 'GitHub',
    rights: '© 2026 JMusic',
  },
};
