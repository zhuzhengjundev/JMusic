export default {
  htmlLang: 'en',
  title: 'JMusic — an open-source Android music player with plugin sources',
  description:
    'JMusic is an open-source Android music player: a MediaStore-built local library and plugin-powered online sources, with background playback, gapless playback, ReplayGain, a 10-band equalizer and a sleep timer. Swipe between cover and lyrics, switch light and dark themes, and let the interface take its colors from the album art.',
  keywords:
    'JMusic,Android music player,open-source music player,local music player,online music source,plugin source,APK download,YesPlayMusic',
  nav: { download: 'Download APK' },
  theme: { toDark: 'Switch to the dark theme', toLight: 'Switch to the light theme' },
  hero: {
    tagline: 'An Android music player rewritten for phones: a local library out of the box, online sources through plugins.',
    download: 'Download APK',
    github: 'GitHub',
    note: 'arm64 · debug-signed · GPL-3.0',
  },
  features: {
    label: 'FEATURES',
    title: 'A desktop-class player, fitted to a phone',
    items: [
      {
        title: 'Local library',
        body: 'MediaStore indexes your audio with a directory walk as a fallback, reading tags, folder artwork (cover / folder / front) and .lrc or .trans.lrc lyrics beside the track. MP3, FLAC, M4A, AAC, OGG, OPUS, WAV, AIFF and APE all play.',
      },
      {
        title: 'Playback that survives',
        body: 'A foreground service with MediaSession keeps controls in the notification shade, on the lock screen and on Bluetooth headsets; playback continues when the app is backgrounded, locked or swiped away, and the queue picks up where you left it.',
      },
      {
        title: 'Built for thumbs',
        body: 'Bottom navigation, bottom sheets, and a queue sheet you can open and pick from in one tap. Swipe the player between cover and lyrics, with the previous, current and next line kept on the cover page and scrolling in time with the track.',
      },
      {
        title: 'Playback engine',
        body: 'Rendered by mpv: gapless transitions, ReplayGain normalization, a 10-band equalizer and a sleep timer. Dragging the progress bar previews the position and only seeks when you let go.',
      },
      {
        title: 'Plugin sandbox',
        body: 'Online sources all come from plugins running in a QuickJS sandbox, with a manifest declaring the hosts, local channels and external programs each one may touch. Install official plugins in one tap, or paste a link / local package; multiple sources are verified link by link and swapped automatically.',
      },
      {
        title: 'Light and dark',
        body: 'One tap switches themes, and the system bars follow along. Backgrounds come from the current cover color, with six accent colors and seventeen interface languages.',
      },
    ],
  },
  shots: {
    label: 'SCREENSHOTS',
    title: 'What it looks like',
    lead: 'Eight screens, from the daily feed to the player, plugins and settings.',
    items: [
      'Home',
      'Album',
      'Now playing (cover)',
      'Now playing (lyrics)',
      'Search',
      'Settings',
      'Plugins',
      'About',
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
      { label: 'The APK', body: 'arm64 only and debug-signed; the source is GPL-3.0, so you can build it yourself.' },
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
