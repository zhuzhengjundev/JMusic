// Screenshot slots, in the order the page renders them.
// To update the screenshots, overwrite these twelve files with the real phone captures,
// keeping the file names — no markup or copy changes are needed.
import home from '../assets/shots/home.jpg';
import discover from '../assets/shots/discover.jpg';
import library from '../assets/shots/library.jpg';
import nowPlaying from '../assets/shots/now-playing.jpg';
import lyrics from '../assets/shots/lyrics.jpg';
import search from '../assets/shots/search.jpg';
import album from '../assets/shots/album.jpg';
import settings from '../assets/shots/settings.jpg';
import plugins from '../assets/shots/plugins.jpg';
import about from '../assets/shots/about.jpg';
import importPlaylist from '../assets/shots/import-playlist.jpg';
import importMatch from '../assets/shots/import-match.jpg';

export const shots = [home, discover, library, nowPlaying, lyrics, search, album, settings, plugins, about, importPlaylist, importMatch].map(({ src, width, height }) => ({
  src,
  width,
  height,
}));
