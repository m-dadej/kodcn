// @ts-check
import { defineConfig } from 'astro/config';

export default defineConfig({
  site: 'https://kodcn.pl',
  trailingSlash: 'always',
  build: { format: 'directory', inlineStylesheets: 'never', concurrency: 4 },
  compressHTML: true,
  devToolbar: { enabled: false },
});
