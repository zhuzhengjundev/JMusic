export default {
  htmlLang: 'zh-CN',
  title: 'JMusic 音乐播放器 — 开源的安卓（Android）音乐播放器，本地曲库 + 插件音源',
  description:
    'JMusic 是一款开源的安卓（Android）音乐播放器：本地曲库自动建索引，在线音源由插件沙箱接入；首页每日推荐、发现页歌单广场与排行榜、音乐库年份时间线，悬浮的玻璃底栏与迷你播放器，播放页左右滑动切换封面与歌词，支持后台播放、无缝衔接、ReplayGain、10 段均衡器与睡眠定时，亮色、暗色与跟随系统三种主题。',
  // Kept for Baidu, which still reads the keywords tag; the engines that matter rank on the copy itself
  keywords:
    'JMusic,安卓音乐播放器,Android 音乐播放器,开源音乐播放器,本地音乐播放器,本地曲库,在线音源,插件音源,APK 下载,YesPlayMusic',
  nav: { download: '下载 APK' },
  theme: { toDark: '切换到暗色主题', toLight: '切换到亮色主题' },
  hero: {
    tagline: '本地曲库开箱即用，在线音源交给插件：一个按手机重做的 Android 音乐播放器。',
    download: '下载 APK',
    github: 'GitHub',
    note: 'arm64 · 调试证书签名 · GPL-3.0 开源',
    chips: ['本地曲库', '发现与搜索', '播放页歌词', '后台播放', '插件音源'],
  },
  features: {
    label: 'FEATURES',
    title: '桌面级播放器，重做成手机该有的样子',
    items: [
      {
        title: '本地曲库',
        body: 'MediaStore 建索引、目录遍历兜底，标签、文件夹封面（cover / folder / front）和同名 .lrc、.trans.lrc 歌词都能读。歌曲、专辑、歌单、艺人四个分类，可按加入时间、标题、艺人、专辑排序；列表右侧常驻年份时间线，一拖就跳到想找的那一年。MP3、FLAC、M4A、AAC、OGG、OPUS、WAV、AIFF、APE 全都能放。',
      },
      {
        title: '发现与搜索',
        body: '发现页把歌单广场、听歌记录和排行榜收在一起，华语、欧美、日语、流行、摇滚、民谣、电子按风格筛。搜索页保留最近搜索、最近搜索结果与热门搜索，进入时不会自动弹键盘。',
      },
      {
        title: '手机形态的界面',
        body: '底部导航、迷你播放器和弹出菜单都是悬浮的玻璃胶囊，滚动时内容从下面透出来；歌单页的搜索框与排序标签固定在顶部，点歌即播，不用先瞄准再双击。亮色、暗色或跟随系统，三种主题随你选，系统栏图标同步翻转，还有 6 种强调色与 17 种界面语言。',
      },
      {
        title: '播放页与歌词',
        body: '播放页左右滑动切换封面与歌词；封面页常驻上一句、当前句、下一句三行歌词，配一条随节奏起伏的声波；歌词页的进度线在两行之间平滑滑过，拖动进度条先预览，松手才真正跳转。',
      },
      {
        title: '后台不断播',
        body: '前台服务加 MediaSession，通知栏、锁屏和蓝牙耳机都能控制；切后台、锁屏甚至划掉界面都会继续播放，回来时进度与队列原地恢复。libmpv 内核负责无缝衔接、ReplayGain 音量归一、10 段均衡器与睡眠定时。',
      },
      {
        title: '插件音源',
        body: '在线音源全部来自插件：跑在 QuickJS 沙箱里，manifest 声明能访问哪些网站、本地通道与外部程序。官方插件一键安装，第三方插件粘链接或装本地包；已安装与去安装分开管理，启用的音源标出「正在使用」，多个音源逐条校验直链并自动切换。',
      },
      {
        title: '导入外部歌单',
        body: '收藏在别处的歌单可以直接搬进来：粘贴每行一首的歌曲清单，或选择 txt、csv、json、m3u 文件；自动去掉行首序号和行尾时长，逐行在当前音源里搜索匹配，结果可逐条删除，确认后一键创建歌单，重名时可以选择合并。',
      },
    ],
  },
  shots: {
    label: 'SCREENSHOTS',
    title: '在手机上长这样',
    lead: '十二个界面：从首页、发现、音乐库一路到播放页、歌词、搜索、专辑、设置、插件、关于，以及导入歌单与匹配结果。',
    items: [
      '首页',
      '发现',
      '音乐库',
      '正在播放（封面）',
      '正在播放（歌词）',
      '搜索',
      '专辑',
      '设置',
      '插件',
      '关于',
      '导入歌单',
      '匹配歌单',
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
