const repository = 'zhuzhengjundev/JMusic';
export const repo = `https://github.com/${repository}`;

export const links = {
  repo,
  // Direct download of the newest APK: GitHub redirects /releases/latest/download/<asset>
  // to the asset of the latest release, so the button never pins a version.
  latestRelease: `${repo}/releases/latest/download/app-release.apk`,
  releases: `${repo}/releases`,
  license: `${repo}/blob/main/LICENSE`,
};

// Attribution required by the GPL: JMusic is derived from YesPlayMusic
export const upstream = { name: 'YesPlayMusic', author: 'qier222', url: 'https://github.com/qier222/YesPlayMusic' };
