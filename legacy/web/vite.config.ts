import { defineConfig } from 'vitest/config';

export default defineConfig({
  base: './',
  server: { fs: { allow: ['../..'] } },
  test: { include: ['tests/**/*.test.ts'] },
});
