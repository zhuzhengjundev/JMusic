const repository = 'zhuzhengjundev/JMusic';
export const repo = `https://github.com/${repository}`;

export const links = {
  repo,
  // Always resolves to the newest published APK, so the page never pins a version
  latestRelease: `${repo}/releases/latest`,
  license: `${repo}/blob/main/LICENSE`,
};

// Attribution required by the GPL: JMusic is derived from YesPlayMusic
export const upstream = { name: 'YesPlayMusic', author: 'qier222', url: 'https://github.com/qier222/YesPlayMusic' };
