export default {
  htmlLang: 'zh-CN',
  title: 'JMusic 音乐播放器 — 开源的安卓（Android）音乐播放器，支持插件音源',
  description:
    'JMusic 是一款开源的安卓（Android）音乐播放器：MediaStore 扫描本地曲库、插件沙箱接入在线音源，支持后台播放、无缝播放、ReplayGain、10 段均衡器与睡眠定时；左右滑动切换封面与歌词，亮色与暗色主题一键切换，界面跟随封面取色。',
  // Kept for Baidu, which still reads the keywords tag; the engines that matter rank on the copy itself
  keywords:
    'JMusic,安卓音乐播放器,Android 音乐播放器,开源音乐播放器,本地音乐播放器,在线音源,插件音源,APK 下载,YesPlayMusic',
  nav: { download: '下载 APK' },
  theme: { toDark: '切换到暗色主题', toLight: '切换到亮色主题' },
  hero: {
    tagline: '为手机重写的 Android 音乐播放器：本地曲库即开即用，在线音源由插件接入。',
    download: '下载 APK',
    github: 'GitHub',
    note: 'arm64 · 调试证书签名 · GPL-3.0 开源',
  },
  features: {
    label: 'FEATURES',
    title: '把一个桌面级播放器塞进手机',
    items: [
      {
        title: '本地曲库',
        body: 'MediaStore 建索引、目录遍历兜底；读取标签、文件夹封面（cover / folder / front）与同名 .lrc、.trans.lrc 歌词。MP3、FLAC、M4A、AAC、OGG、OPUS、WAV、AIFF、APE 全都能播。',
      },
      {
        title: '后台不断播',
        body: '前台服务加 MediaSession，通知栏、锁屏、蓝牙耳机都能控制；切到后台、锁屏甚至划掉界面都会继续播放，回到 App 时进度和队列原地恢复。',
      },
      {
        title: '为拇指重做的交互',
        body: '底部导航、底部弹出菜单，播放队列点开就是整张列表，选歌即切。播放页左右滑动切换封面与歌词，封面页常驻上一句、当前句、下一句三行歌词，跟随节奏滚动。',
      },
      {
        title: '播放内核',
        body: 'mpv 后台渲染，无缝衔接、ReplayGain 音量归一、10 段均衡器、睡眠定时；拖动进度条即时预览，松手才真正跳转。',
      },
      {
        title: '插件沙箱音源',
        body: '在线音源全部来自插件：跑在 QuickJS 沙箱里，manifest 声明可见的网络、本地通道与外部程序。官方插件一键安装，第三方插件粘链接或装本地包；多音源逐条校验直链并自动切换。',
      },
      {
        title: '亮暗双主题',
        body: '亮色与暗色一键切换，系统栏图标随主题翻转；页面背景取自封面主色，6 种强调色、17 种界面语言，中英文一键换。',
      },
    ],
  },
  shots: {
    label: 'SCREENSHOTS',
    title: '在手机上长这样',
    lead: '八个界面：从每日推荐一路到播放页、插件与设置。',
    items: [
      '首页',
      '专辑',
      '正在播放（封面）',
      '正在播放（歌词）',
      '搜索',
      '设置',
      '插件',
      '关于',
    ],
    viewer: {
      close: '关闭',
      prev: '上一张',
      next: '下一张',
    },
  },
  install: {
    label: 'INSTALL',
    title: '装之前先看一眼',
    rows: [
      { label: '系统版本', body: 'Android 8.0 及以上，arm64 设备。' },
      {
        label: '权限',
        body: '本地音乐需要音频读取权限，通知权限用于媒体控制卡片；Android 11 及以上建议开启「所有文件访问」，才能读到音频旁边的文件夹封面和同名歌词。',
      },
      { label: '安装包', body: '仅含 arm64，调试证书签名；源码以 GPL-3.0 开源，可自行编译。' },
    ],
    download: '下载最新 APK',
  },
  footer: {
    license: 'GPL-3.0',
    basedOn: '基于 YesPlayMusic（qier222）修改',
    github: 'GitHub',
    rights: '© 2026 JMusic',
  },
};
