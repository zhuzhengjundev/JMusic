import zh from './zh';
import en from './en';

export const languages = {
  zh: '简体中文',
  en: 'English',
} as const;
export type Lang = keyof typeof languages;
export type Dict = typeof zh;

const dicts: Record<Lang, Dict> = { zh, en };
export const t = (lang: Lang) => dicts[lang];
// GitHub Pages serves the project under this base path. import.meta.env.BASE_URL comes through
// without a trailing slash, so normalize it once and build every internal path from it.
export const base = `${import.meta.env.BASE_URL.replace(/\/+$/, '')}/`;
export const pathOf = (lang: Lang) => `${base}${lang}/`;
export const hreflangOf = (lang: Lang) => dicts[lang].htmlLang;
