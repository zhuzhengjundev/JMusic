// Static checks on the sources and config; no build required.
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { test } from 'node:test';
import { links, repo, upstream } from '../src/lib/site.ts';
import zh from '../src/i18n/zh.ts';
import en from '../src/i18n/en.ts';

const root = new URL('..', import.meta.url);
const read = (path) => readFileSync(new URL(path, root), 'utf8');

function keyPaths(value, prefix = '') {
  if (typeof value === 'string') return [prefix];
  if (Array.isArray(value)) return value.flatMap((v, i) => keyPaths(v, `${prefix}[${i}]`));
  if (value && typeof value === 'object') {
    return Object.entries(value).flatMap(([k, v]) => keyPaths(v, prefix ? `${prefix}.${k}` : k));
  }
  return [];
}

function strings(value) {
  if (typeof value === 'string') return [value];
  if (Array.isArray(value)) return value.flatMap(strings);
  if (value && typeof value === 'object') return Object.values(value).flatMap(strings);
  return [];
}

const dicts = { zh, en };

test('download and license links point at the JMusic repository', () => {
  assert.equal(repo, 'https://github.com/zhuzhengjundev/JMusic');
  assert.equal(links.latestRelease, 'https://github.com/zhuzhengjundev/JMusic/releases/latest/download/app-release.apk');
  assert.equal(links.license, 'https://github.com/zhuzhengjundev/JMusic/blob/main/LICENSE');
  assert.equal(upstream.url, 'https://github.com/qier222/YesPlayMusic');
});

test('the site ships exactly two dictionaries with identical keys', () => {
  const files = readdirSync(new URL('../src/i18n/', import.meta.url)).sort();
  assert.deepEqual(files, ['en.ts', 'index.ts', 'zh.ts']);
  const zhKeys = keyPaths(zh);
  assert.deepEqual(keyPaths(en), zhKeys, 'en must have the same keys as zh');
  for (const [lang, dict] of Object.entries(dicts)) {
    for (const value of strings(dict)) {
      assert.ok(value.trim().length > 0, `${lang} copy must not be empty`);
    }
  }
  // English copy must not contain CJK characters or full-width punctuation
  for (const value of strings(en)) {
    assert.equal(/[\u3000-\u303f\u4e00-\u9fff\uff00-\uffef]/.test(value), false, `en copy contains CJK text: ${value}`);
  }
});

test('required product copy is present in both languages', () => {
  assert.match(zh.hero.download, /下载 APK/);
  assert.match(en.hero.download, /Download APK/i);
  for (const dict of [zh, en]) {
    assert.match(dict.hero.note, /arm64/);
    assert.match(dict.footer.rights, /2026/);
    assert.match(dict.footer.license, /GPL-3\.0/);
    assert.equal(dict.features.items.length, 6);
    assert.equal(dict.shots.items.length, 10);
    assert.equal(dict.install.rows.length, 3);
  }
  assert.match(zh.description, /Android/);
  assert.match(en.description, /Android/);
});

test('the footer credits the upstream project and the 2026 copyright', () => {
  for (const dict of [zh, en]) {
    assert.match(dict.footer.basedOn, /YesPlayMusic/);
    assert.match(dict.footer.basedOn, /qier222/);
  }
});

test('astro config targets the GitHub Pages project URL with zh as the default locale', () => {
  const config = read('astro.config.mjs');
  assert.match(config, /site:\s*'https:\/\/zhuzhengjundev\.github\.io'/);
  assert.match(config, /base:\s*'\/JMusic'/);
  assert.match(config, /defaultLocale:\s*'zh'/);
  const m = config.match(/locales:\s*\[([^\]]+)\]/);
  assert.ok(m, 'astro.config.mjs must define i18n locales');
  assert.deepEqual(m[1].split(',').map((s) => s.trim().replace(/^'|'$/g, '')), ['zh', 'en']);
  assert.match(config, /prefixDefaultLocale:\s*true/);
});

test('the root page picks a locale in the browser and falls back to /JMusic/zh/', () => {
  const html = read('src/pages/index.astro');
  assert.ok(html.includes('localStorage.getItem(\'lang\')'), 'root page must reuse the saved language');
  assert.ok(html.includes('navigator.languages'), 'root page must read the browser language');
  assert.ok(html.includes('/^en/i.test'), 'root page must send English browsers to /en/');
  assert.ok(html.includes('base + lang'), 'root page must build the target from BASE_URL');
  assert.ok(html.includes('http-equiv="refresh"'), 'root page needs a meta refresh fallback');
  assert.match(html, /content=\{`0; url=\$\{fallback\}`\}/);
  assert.match(html, /const fallback = `\$\{base\}zh\/`;/);
});

test('every page lives under the /JMusic base and only zh/en are built', () => {
  const pages = readdirSync(new URL('../src/pages/', import.meta.url)).sort();
  assert.deepEqual(pages, ['en', 'index.astro', 'robots.txt.ts', 'sitemap.xml.ts', 'zh']);
  const i18n = read('src/i18n/index.ts');
  assert.ok(i18n.includes('import.meta.env.BASE_URL'), 'internal paths must go through BASE_URL');
});

test('the Cloudflare deployment is gone', () => {
  const pkg = JSON.parse(read('package.json'));
  assert.equal(pkg.scripts.deploy, undefined);
  assert.deepEqual(Object.keys(pkg.scripts).sort(), ['build', 'dev', 'preview', 'test']);
  assert.equal(pkg.devDependencies.wrangler, undefined);
});

test('the GitHub Pages workflow builds landing/ and deploys dist', () => {
  const workflow = readFileSync(new URL('../../.github/workflows/landing.yml', import.meta.url), 'utf8');
  assert.match(workflow, /^name: Deploy Landing$/m);
  assert.match(workflow, /- "landing\/\*\*"/);
  assert.match(workflow, /- "\.github\/workflows\/landing\.yml"/);
  assert.match(workflow, /workflow_dispatch:/);
  assert.match(workflow, /pages: write/);
  assert.match(workflow, /id-token: write/);
  assert.match(workflow, /group: pages/);
  assert.match(workflow, /actions\/configure-pages@/);
  assert.match(workflow, /actions\/upload-pages-artifact@/);
  assert.match(workflow, /actions\/deploy-pages@/);
  assert.match(workflow, /path: landing\/dist/);
});
