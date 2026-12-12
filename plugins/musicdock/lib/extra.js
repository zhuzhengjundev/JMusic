// Extra sources: 5sing, Audius, ccMixter and Jamendo. They only provide search
// (and, where available, lyrics); their results are appended to NetEase's track
// search and each one resolves its own stream.

import { getJSON, qs, clean, extOf, unavailable } from './http.js';
import { sha1Hex } from './sha1.js';

// ───────────── 5sing ─────────────

const FIVESING_SEARCH = 'http://search.5sing.kugou.com/home/json';
const FIVESING_URL = 'http://mobileapi.5sing.kugou.com/song/getSongUrl';
const FIVESING_INFO = 'http://mobileapi.5sing.kugou.com/song/newget';

export async function search5sing(query, limit) {
  const payload = await getJSON(
    `${FIVESING_SEARCH}?${qs({ keyword: query, sort: 1, page: 1, filter: 0, type: 0 })}`,
    { headers: { Referer: 'http://5sing.kugou.com/' }, timeout: 12000 },
  );
  return (payload?.list || [])
    .slice(0, limit)
    .filter((item) => item?.songId)
    .map((item) => {
      const type = String(item.typeEname || 'yc');
      return {
        id: `5s:${item.songId}:${type}`,
        name: clean(item.songName) || '未知曲目',
        artists: [{ id: `5s-artist:${clean(item.singer)}`, name: clean(item.singer) || '未知歌手' }],
        album: { id: '', name: clean(item.typeName) || '5sing' },
        duration: undefined,
      };
    });
}

export async function stream5sing(id) {
  const [, songId, type] = id.split(':');
  const payload = await getJSON(
    `${FIVESING_URL}?${qs({ songid: songId, songtype: type || 'yc' })}`,
    { timeout: 12000 },
  );
  const data = payload?.data;
  if (!data || typeof data !== 'object') throw unavailable('5sing 这首没有公开地址');
  for (const [key, fallback] of [
    ['squrl', '320k'],
    ['hqurl', '320k'],
    ['lqurl', '128k'],
  ]) {
    const url = data[key] || data[`${key}_backup`];
    if (!/^https?:/.test(url || '')) continue;
    return {
      url,
      type: extOf(url),
      bitRate: fallback === '320k' ? 320 : 128,
    };
  }
  throw unavailable('5sing 这首没有公开地址');
}

export async function lyrics5sing(id) {
  const [, songId, type] = id.split(':');
  const payload = await getJSON(
    `${FIVESING_INFO}?${qs({ songid: songId, songtype: type || 'yc', songfields: '', userfields: '' })}`,
    { timeout: 12000 },
  );
  const lrc = String(payload?.data?.dynamicWords || '').replace(/\r/g, '');
  return lrc.trim() ? { lrc } : {};
}

// ───────────── Audius ─────────────

const AUDIUS = 'https://api.audius.co/v1';
const AUDIUS_APP = 'MusicDock';

export async function searchAudius(query, limit) {
  const payload = await getJSON(
    `${AUDIUS}/tracks/search?${qs({ query, limit, app_name: AUDIUS_APP })}`,
    { timeout: 15000 },
  );
  return (payload?.data || [])
    .filter((item) => item?.id && item.is_streamable !== false)
    .map((item) => {
      const art = item.artwork || {};
      return {
        id: `au:${item.id}`,
        name: clean(item.title) || '未知曲目',
        artists: [{ id: '', name: clean(item.user?.name) || 'Audius' }],
        album: {
          id: '',
          name: clean(item.genre) || 'Audius',
          imageUrl: art['480x480'] || art['1000x1000'] || art['150x150'] || '',
        },
        duration: Math.round(Number(item.duration || 0) * 1000) || undefined,
      };
    });
}

export function streamAudius(id) {
  const trackId = id.slice(3);
  return {
    url: `${AUDIUS}/tracks/${trackId}/stream?app_name=${AUDIUS_APP}`,
    type: 'mp3',
    bitRate: 320,
  };
}

// ───────────── ccMixter ─────────────

const CCMIXTER = 'https://ccmixter.org/api/query';

function ccDuration(ps) {
  const parts = String(ps || '').split(':').map(Number);
  if (parts.some(Number.isNaN)) return undefined;
  const seconds = parts.reduce((acc, v) => acc * 60 + v, 0);
  return seconds > 0 ? seconds * 1000 : undefined;
}

function ccFiles(upload) {
  const files = [];
  for (const item of upload?.files || []) {
    const url = String(item?.download_url || '');
    const info = item?.file_format_info || {};
    const ext = String(info['default-ext'] || item.file_name?.split('.').pop() || '').toLowerCase();
    if (!/^https?:/.test(url) || !['mp3', 'flac', 'ogg', 'wav', 'm4a'].includes(ext)) continue;
    files.push({ url, ext, size: Number(item.file_rawsize || 0), duration: ccDuration(info.ps) });
  }
  // Lossless first: the next stage only asks for `preferLossless` once.
  files.sort((a, b) => (a.ext === 'flac' ? 0 : 1) - (b.ext === 'flac' ? 0 : 1));
  return files;
}

export async function searchCCMixter(query, limit) {
  // ccMixter's response headers grow with the result count and blow past the
  // host's header budget above two items; two is still enough for a CC-only
  // source that only ever supplements the main results.
  const payload = await getJSON(
    `${CCMIXTER}?${qs({ f: 'json', search: query, limit: Math.min(limit, 2) })}`,
    { timeout: 15000 },
  );
  if (!Array.isArray(payload)) return [];
  return payload
    .filter((item) => item?.upload_id && ccFiles(item).length > 0)
    .map((item) => ({
      id: `cc:${item.upload_id}`,
      name: clean(item.upload_name) || '未知曲目',
      artists: [{ id: '', name: clean(item.user_name) || 'ccMixter' }],
      album: { id: '', name: 'ccMixter' },
      duration: ccFiles(item)[0]?.duration,
    }));
}

export async function streamCCMixter(id, quality) {
  const uploadId = id.slice(3);
  const payload = await getJSON(
    `${CCMIXTER}?${qs({ f: 'json', ids: uploadId })}`,
    { timeout: 15000 },
  );
  const upload = Array.isArray(payload) ? payload[0] : payload;
  const files = ccFiles(upload);
  if (!files.length) throw unavailable('ccMixter 这首没有可播放文件');
  const chosen =
    (quality === 'lossless' ? files.find((f) => f.ext === 'flac') : null) ||
    files.find((f) => f.ext === 'mp3') ||
    files[0];
  return {
    url: chosen.url,
    type: chosen.ext,
    size: chosen.size || undefined,
    headers: { Referer: 'https://ccmixter.org/' },
  };
}

// ───────────── Jamendo ─────────────

const JAMENDO = 'https://www.jamendo.com/api';

// Jamendo wants sha1(path + nonce) in x-jam-call; the version string is fixed.
function jamHeaders(path) {
  const nonce = String(Math.random());
  const digest = sha1Hex(path + nonce);
  return {
    Referer: 'https://www.jamendo.com/search',
    'x-jam-version': '4rkl5f',
    'x-requested-with': 'XMLHttpRequest',
    'x-jam-call': `$${digest}*${nonce}~`,
    Accept: 'application/json, text/plain, */*',
  };
}

function jamCover(item) {
  const cover = item?.cover || {};
  for (const group of ['big', 'small']) {
    const sizes = cover[group];
    if (!sizes || typeof sizes !== 'object') continue;
    for (const size of ['size600', 'size400', 'size300', 'size200', 'size175', 'size150']) {
      if (sizes[size]) return String(sizes[size]);
    }
  }
  return '';
}

export async function searchJamendo(query, limit) {
  const payload = await getJSON(
    `${JAMENDO}/search?${qs({ query, type: 'track', limit, identities: 'www', offset: 0 })}`,
    { headers: jamHeaders('/api/search'), timeout: 15000 },
  );
  if (!Array.isArray(payload)) return [];
  return payload
    .filter((item) => item?.id)
    .map((item) => ({
      id: `jm:${item.id}`,
      name: clean(item.name) || '未知曲目',
      artists: [{ id: '', name: clean(item.artist?.name) || 'Jamendo' }],
      album: { id: '', name: clean(item.album?.name) || '', imageUrl: jamCover(item) },
      duration: Number(item.duration || 0) > 0 ? Number(item.duration) * 1000 : undefined,
    }));
}

export async function streamJamendo(id) {
  const trackId = id.slice(3);
  const path = '/api/tracks';
  // The site rate-limits a burst of requests; one short retry covers that.
  let payload;
  for (let attempt = 0; attempt < 2 && !payload; attempt++) {
    try {
      payload = await getJSON(`${JAMENDO}/tracks?${qs({ 'id[]': trackId })}`, {
        headers: jamHeaders(path),
        timeout: 15000,
      });
    } catch (e) {
      if (attempt === 1) throw e;
      await new Promise((resolve) => setTimeout(resolve, 1200));
    }
  }
  const item = Array.isArray(payload) ? payload[0] : payload;
  const order = [
    ['download', 'mp3'],
    ['stream', 'mp32'],
    ['stream', 'mp3'],
    ['download', 'ogg'],
    ['stream', 'ogg'],
  ];
  for (const [kind, key] of order) {
    const url = item?.[kind]?.[key];
    if (/^https?:/.test(url || '')) {
      return {
        url,
        type: key === 'ogg' ? 'ogg' : 'mp3',
        bitRate: key === 'ogg' ? 96 : 160,
        headers: { Referer: 'https://www.jamendo.com/' },
      };
    }
  }
  throw unavailable('Jamendo 这首没有公开音流');
}

