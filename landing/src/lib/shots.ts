// Screenshot slots, in the order the page renders them.
// To update the screenshots, overwrite these six files with the real phone captures,
// keeping the file names — no markup or copy changes are needed.
import home from '../assets/shots/home.jpg';
import album from '../assets/shots/album.jpg';
import nowPlaying from '../assets/shots/now-playing.jpg';
import lyrics from '../assets/shots/lyrics.jpg';
import search from '../assets/shots/search.jpg';
import settings from '../assets/shots/settings.jpg';

export const shots = [home, album, nowPlaying, lyrics, search, settings].map(({ src, width, height }) => ({
  src,
  width,
  height,
}));
