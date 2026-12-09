import { defineConfig } from 'vite';

// 상대 경로로 빌드해 어느 주소 아래에 올려도 동작하게 한다.
export default defineConfig({
  base: './',
  build: { assetsInlineLimit: 0, target: 'es2020' },
});
