import { defineConfig } from 'astro/config';
import react from '@astrojs/react';

// GitHub Pages project site: https://zhuzhengjundev.github.io/JMusic/
export default defineConfig({
  site: 'https://zhuzhengjundev.github.io',
  base: '/JMusic',
  integrations: [react()],
  i18n: {
    defaultLocale: 'zh',
    locales: ['zh', 'en'],
    // Both locales live under a prefix; src/pages/index.astro picks one in the browser, because
    // GitHub Pages has no server-side redirects
    routing: { prefixDefaultLocale: true, redirectToDefaultLocale: false },
  },
});
