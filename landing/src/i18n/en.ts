export default {
  htmlLang: 'en',
  title: 'JMusic — an Android music player',
  description:
    'JMusic is an open-source Android music player. Your local library scans and plays out of the box, and online sources come from plugins. Background playback, ReplayGain, a 10-band equalizer and a sleep timer, with colors taken from the album cover.',
  nav: { download: 'Download APK' },
  hero: {
    tagline: 'An Android music player: local library plus plugin-powered sources',
    download: 'Download APK',
    github: 'GitHub',
    note: 'arm64, debug-signed',
  },
  features: {
    label: 'FEATURES',
    title: 'A player built for phones',
    items: [
      { title: 'Local library', body: 'Scans your audio with MediaStore, picks up folder artwork, and matches .lrc lyrics that sit next to the track.' },
      { title: 'Background playback', body: 'A foreground service and MediaSession keep playback alive, with controls in the notification shade and on the lock screen.' },
      { title: 'Phone interactions', body: 'Bottom navigation, bottom sheets, and an immersive status bar that follows the current screen.' },
      { title: 'Playback toolkit', body: 'Gapless playback, ReplayGain, a 10-band equalizer and a sleep timer.' },
      { title: 'Multiple sources', body: 'Your local files and the plugins you install share the library and search; online sources come from plugins.' },
      { title: 'Looks', body: 'Colors are taken from the album cover, with six accent colors to choose from.' },
    ],
  },
  shots: {
    label: 'SCREENSHOTS',
    title: 'What it looks like',
    lead: 'Six screens, from the home feed to now playing.',
    items: [
      'Home',
      'Album',
      'Now playing (cover)',
      'Now playing (lyrics)',
      'Search',
      'Settings (plugins)',
    ],
  },
  install: {
    label: 'INSTALL',
    title: 'Before you install',
    rows: [
      { label: 'Platform', body: 'Android 8 or newer.' },
      {
        label: 'Permissions',
        body: 'Local music asks for audio read permission on first use; on Android 11 and newer, grant “All files access” so folder artwork and .lrc lyrics can be read.',
      },
      { label: 'Architecture', body: 'The APK is arm64 only.' },
    ],
    download: 'Download APK',
  },
  footer: {
    license: 'GPL-3.0',
    basedOn: 'Based on YesPlayMusic by qier222',
    github: 'GitHub',
    rights: '© 2026 JMusic',
  },
};
