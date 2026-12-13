export default {
  htmlLang: 'en',
  title: 'JMusic — an open-source Android music player with a local library and plugin sources',
  description:
    'JMusic is an open-source Android music player: a local library indexed automatically, online sources through a plugin sandbox, a discover feed with playlists and charts, a library with a year scrubber, floating glass chrome and a mini player, and a player you swipe between cover and lyrics. Background playback with like controls in the notification and on the lock screen, gapless transitions, ReplayGain, a 10-band equalizer, a sleep timer, in-app update checks that download and hand the new APK to the system installer, and light / dark / system themes.',
  keywords:
    'JMusic,Android music player,open-source music player,local music player,local library,online music source,plugin source,APK download,YesPlayMusic',
  nav: { download: 'Download APK' },
  theme: { toDark: 'Switch to the dark theme', toLight: 'Switch to the light theme' },
  hero: {
    tagline: 'A local library out of the box, online sources through plugins: an Android player rebuilt for phones.',
    download: 'Download APK',
    github: 'GitHub',
    note: 'arm64 · debug-signed · GPL-3.0',
    chips: ['Local library', 'Discover and search', 'Lyrics', 'Background play', 'Plugin sources'],
  },
  features: {
    label: 'FEATURES',
    title: 'A desktop-class player, rebuilt for phones',
    items: [
      {
        title: 'Local library',
        body: 'MediaStore indexes your audio with a directory walk as a fallback, reading tags, folder artwork (cover / folder / front) and .lrc or .trans.lrc lyrics beside the track. Songs, albums, playlists and artists are split into four tabs and sorted by date added, title, artist or album, with a year scrubber on the right edge that jumps straight to a year. MP3, FLAC, M4A, AAC, OGG, OPUS, WAV, AIFF and APE all play.',
      },
      {
        title: 'Discover and search',
        body: 'Discover gathers playlist squares, listening history and charts into one feed, filtered by Chinese, Western, Japanese, pop, rock, folk and electronic styles. Search keeps recent queries, recent results and hot searches, and leaves the keyboard down until you tap the field.',
      },
      {
        title: 'A phone-shaped interface',
        body: 'Bottom navigation, the mini player and buttons float as glass capsules, with the content showing through underneath; sheets open as full-width forms under the dialog scrim, with the title pinned above the scrolling options and Cancel on its own row. Scrolling a playlist folds its cover, title, owner and track count into a pinned three-line bar, while the search box and sort strip stay at the top and a tap plays a track. Pick light, dark or follow-the-system, with system bar icons flipping along, six accent colors and seventeen interface languages.',
      },
      {
        title: 'Player and lyrics',
        body: 'Swipe the player between cover and lyrics. The cover page keeps the previous, current and next line plus a waveform that moves with the beat, and on the lyrics page the progress line glides between rows. Dragging the progress bar previews the position and only seeks when you let go.',
      },
      {
        title: 'Playback that survives',
        body: 'A foreground service with MediaSession keeps controls in the notification shade, on the lock screen and on Bluetooth headsets, and the shade and lock screen carry a heart that shows and toggles whether the track is saved; playback continues when the app is backgrounded, locked or swiped away, and the queue picks up where you left it. The libmpv engine handles gapless transitions, ReplayGain normalization, a 10-band equalizer and a sleep timer.',
      },
      {
        title: 'Plugin sources',
        body: 'Online sources all come from plugins running in a QuickJS sandbox, with a manifest declaring the hosts, local channels and external programs each one may touch. Install official plugins in one tap, or paste a link / local package; installed and available plugins are managed separately, the active source is marked as in use, and multiple sources are verified link by link and swapped automatically. Installed plugins can check for updates, and with auto update on a new version installs in the background, while versions that need new permissions still ask first. The repository also ships two ready-made plugins: All Music and MusicDock search and play from NetEase, Migu, QQ, Kugou, Kuwo, Qianqian, Soda, Bilibili, StreetVoice, 5sing and Bodian with no login, plus indie sources such as Audius, ccMixter and Jamendo.',
      },
      {
        title: 'Playlist import',
        body: 'Bring a playlist saved elsewhere into JMusic: paste a list with one song per line, or pick a txt, csv, json or m3u file. List numbers and trailing durations are stripped, every line is searched against the current source, entries can be dropped from the match sheet, and the playlist is created in one tap, merging into an existing one of the same name if you choose.',
      },
    ],
  },
  shots: {
    label: 'SCREENSHOTS',
    title: 'What it looks like',
    lead: 'Twelve screens: home, discover, library, player and lyrics, search, album, settings, plugins, about, plus importing and matching a playlist.',
    items: [
      'Home',
      'Discover',
      'Library',
      'Now playing (cover)',
      'Now playing (lyrics)',
      'Search',
      'Album',
      'Settings',
      'Plugins',
      'About',
      'Import playlist',
      'Match tracks',
    ],
    viewer: {
      close: 'Close',
      prev: 'Previous screenshot',
      next: 'Next screenshot',
    },
  },
  install: {
    label: 'INSTALL',
    title: 'Before you install',
    rows: [
      { label: 'Platform', body: 'Android 8.0 or newer, on arm64 devices.' },
      {
        label: 'Permissions',
        body: 'Local music asks for audio read permission, and notification permission drives the media controls. On Android 11 and newer, grant All files access so folder artwork and .lrc lyrics next to the audio can be read.',
      },
      { label: 'The APK', body: 'arm64 only and debug-signed; the source is GPL-3.0, so you can build it yourself. Once installed, Settings → About checks for updates and downloads the new APK straight into the system installer; a fresh release is also offered on launch, and you can skip that version.' },
    ],
    download: 'Download the latest APK',
  },
  footer: {
    license: 'GPL-3.0',
    basedOn: 'Based on YesPlayMusic by qier222',
    github: 'GitHub',
    rights: '© 2026 JMusic',
  },
};
