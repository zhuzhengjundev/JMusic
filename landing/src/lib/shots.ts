// Screenshot slots, in the order the page renders them.
// To update the screenshots, overwrite these five files with the real phone captures,
// keeping the file names — no markup or copy changes are needed.
import library from '../assets/shots/library.webp';
import album from '../assets/shots/album.webp';
import nowPlaying from '../assets/shots/now-playing.webp';
import search from '../assets/shots/search.webp';
import settings from '../assets/shots/settings.webp';

export const shots = [library, album, nowPlaying, search, settings].map(({ src, width, height }) => ({
  src,
  width,
  height,
}));
