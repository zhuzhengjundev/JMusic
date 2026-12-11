// Verifies the built output (dist/) — run after `npm run build`.
import assert from 'node:assert/strict';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { test } from 'node:test';
import zh from '../src/i18n/zh.ts';
import en from '../src/i18n/en.ts';
import { links } from '../src/lib/site.ts';

const dist = new URL('../dist/', import.meta.url);
const distExists = existsSync(dist);
const skip = !distExists;
const read = (path) => readFileSync(new URL(path, dist), 'utf8');
const pages = { zh, en };

test('GitHub Pages entry points are built', { skip }, () => {
  for (const path of ['index.html', 'zh/index.html', 'en/index.html', 'sitemap.xml', 'robots.txt', 'favicon.png']) {
    assert.ok(existsSync(new URL(path, dist)), `dist/${path} is missing`);
  }
  // Only the two locales are published
  const dirs = readdirSync(dist, { withFileTypes: true }).filter((e) => e.isDirectory()).map((e) => e.name).sort();
  assert.deepEqual(dirs, ['_astro', 'en', 'fonts', 'zh']);
});

for (const [lang, d] of Object.entries(pages)) {
  const html = read(`${lang}/index.html`);

  test(`${lang}: page metadata and canonical URL use the /JMusic base`, { skip }, () => {
    assert.ok(html.includes(`<html lang="${d.htmlLang}">`), `expected <html lang="${d.htmlLang}">`);
    assert.ok(html.includes(`<title>${d.title}</title>`));
    assert.ok(html.includes(`<link rel="canonical" href="https://zhuzhengjundev.github.io/JMusic/${lang}/">`));
    assert.ok(html.includes('hreflang="zh-CN"'));
    assert.ok(html.includes('hreflang="en"'));
    assert.ok(html.includes('hreflang="x-default"'));
    const [ld] = [...html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)].map((m) => JSON.parse(m[1]));
    assert.equal(ld.name, 'JMusic');
    assert.equal(ld.operatingSystem, 'Android');
    assert.equal(ld.downloadUrl, links.latestRelease);
    assert.equal(ld.license, links.license);
  });

  test(`${lang}: every root-relative URL points inside /JMusic/`, { skip }, () => {
    const urls = [...html.matchAll(/(?:href|src)="(\/[^"]*)"/g)].map((m) => m[1]);
    assert.ok(urls.length > 0, 'the page should reference built assets');
    for (const url of urls) {
      assert.ok(url.startsWith('/JMusic/'), `root-relative URL escapes the base path: ${url}`);
    }
    assert.equal(/href="\/(?!JMusic\/)/.test(html), false, 'no link may start at the domain root');
    assert.equal(html.includes('/JMusic/JMusic/'), false, 'the base must not be applied twice');
  });

  test(`${lang}: the download buttons use the stable releases/latest link`, { skip }, () => {
    const downloads = [...html.matchAll(/<a[^>]*class="[^"]*btn[^"]*"[^>]*href="([^"]+)"/g)].map((m) => m[1]);
    assert.ok(downloads.includes(links.latestRelease), 'a primary button must link to releases/latest');
    assert.equal(html.includes('releases/download/'), false, 'no direct asset URL may be hardcoded');
    assert.equal(html.includes('/download/'), false, 'the old /download/ redirect endpoint is gone');
    assert.ok(html.includes(d.hero.note), 'the arm64 note must be rendered');
  });

  test(`${lang}: features, screenshots and install notes render statically`, { skip }, () => {
    for (const item of d.features.items) {
      assert.ok(html.includes(item.title), `feature card missing: ${item.title}`);
      assert.ok(html.includes(item.body), `feature copy missing: ${item.body}`);
    }
    const shots = html.slice(html.indexOf('id="screenshots"'), html.indexOf('id="install"'));
    assert.equal((shots.match(/class="shot"/g) ?? []).length, 12, 'the screenshots section shows twelve phone frames');
    assert.equal((shots.match(/class="frame-shot"/g) ?? []).length, 12, 'each frame holds one screenshot');
    for (const caption of d.shots.items) assert.ok(shots.includes(caption), `screenshot caption missing: ${caption}`);
    for (const row of d.install.rows) assert.ok(html.includes(row.body), `install note missing: ${row.body}`);
  });

  test(`${lang}: the footer links the license and credits the upstream project`, { skip }, () => {
    const footer = html.slice(html.indexOf('class="footer"'));
    assert.ok(footer.includes(`href="${links.license}"`), 'GPL-3.0 must link to LICENSE');
    assert.ok(footer.includes(d.footer.basedOn), 'the upstream attribution line must be present');
    assert.ok(footer.includes(d.footer.rights), 'the 2026 copyright must be present');
    assert.ok(footer.includes(links.repo), 'the footer must link to GitHub');
  });
}

test('sitemap and robots.txt are scoped to the project URL', { skip }, () => {
  const sitemap = read('sitemap.xml');
  for (const lang of ['zh', 'en']) {
    assert.ok(sitemap.includes(`<loc>https://zhuzhengjundev.github.io/JMusic/${lang}/</loc>`), `sitemap must list /${lang}/`);
  }
  assert.ok(sitemap.includes('hreflang="x-default"'));
  assert.match(read('robots.txt'), /Sitemap: https:\/\/zhuzhengjundev\.github\.io\/JMusic\/sitemap\.xml/);
});

test('fonts and images are emitted as hashed assets under the base path', { skip }, () => {
  const css = readdirSync(new URL('_astro/', dist)).filter((f) => f.endsWith('.css'));
  const text = css.map((f) => read(`_astro/${f}`)).join('\n');
  assert.match(text, /Archivo Expanded/, 'the heading font must be bundled');
  assert.match(text, /url\([^)]*archivo-expanded-900\.[\w-]+\.woff2\)/, 'the font file must be emitted as a hashed asset');
});
