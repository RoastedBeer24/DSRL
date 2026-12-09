// 게임이 쓰는 에셋을 모아 불러온다. 콘텐츠 파일(캐릭터·세계)이 가리키는 그림도 여기서 읽는다.
import { loadImage, loadImages, loadFonts, fxSheet } from '../engine/assets.js';
import * as px from '../engine/pixel.js';
import { CHARACTERS, ALL_WORLDS } from '../content/index.js';
import { buildCommonSprites } from './sprites.js';
import { FONT, FONT_SMALL } from './config.js';

// assets/fx/ 의 시트는 전부 자동으로 읽는다 (scripts/bake-fx.sh가 만든다). 이름이 곧 이펙트 이름이다.
const fxPng = import.meta.glob('../../assets/fx/*.png', { eager: true, import: 'default' });
const fxJson = import.meta.glob('../../assets/fx/*.json', { eager: true, import: 'default' });

export async function loadGame() {
  const A = { fx: {}, chars: {}, bosses: {} }, S = buildCommonSprites();
  S.enemies = {}; S.white = {}; S.chars = {};
  await Promise.all(Object.entries(fxPng).map(async ([path, url]) => {
    A.fx[path.split('/').pop().replace('.png', '')] = fxSheet(await loadImage(url), fxJson[path.replace('.png', '.json')]);
  }));
  for (const ch of CHARACTERS) {
    A.chars[ch.id] = { sheet: { img: await loadImage(ch.sheet.url), meta: ch.sheet.meta }, portraits: await loadImages(ch.portraits) };
    S.chars[ch.id] = ch.sprites ? ch.sprites(px) : {};
  }
  // 보스: 스프라이트 시트(대기·공격)와 초상화. 세계 파일의 boss가 가리킨다
  for (const w of ALL_WORLDS) {
    const b = w.boss;
    if (!b?.sheet) continue;
    const img = await loadImage(b.sheet.url);
    A.bosses[b.id] = { sheet: { img, white: px.whiten(img), meta: b.sheet.meta }, portraits: await loadImages(b.portraits || {}) };
  }
  // 적 그림: 코드 그림(paint)이면 그리고, 이미지(url)면 불러온다
  for (const w of ALL_WORLDS)
    for (const [id, s] of Object.entries(w.sprites || {})) {
      S.enemies[id] = s.url ? await loadImage(s.url) : px.make(s.w, s.h, s.paint);
      S.white[id] = px.whiten(S.enemies[id]);
    }
  await loadFonts([`12px ${FONT}`, `10px ${FONT_SMALL}`]);
  return { A, S };
}
