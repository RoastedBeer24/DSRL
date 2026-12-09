// 콘텐츠 등록. worlds/ 와 characters/ 에 파일을 추가하면 자동으로 게임에 들어간다.
import commonUpgrades from './upgrades.js';

const worldMods = import.meta.glob('./worlds/*.js', { eager: true, import: 'default' });
const charMods = import.meta.glob('./characters/*.js', { eager: true, import: 'default' });

const all = Object.values(worldMods);
/** 구역에 무작위로 뽑히는 세계들. */
export const WORLDS = all.filter((w) => !w.final);
/** 마지막 구역 전용 세계 (최종 보스). */
export const FINAL = all.find((w) => w.final);
export const ALL_WORLDS = all;
export const CHARACTERS = Object.values(charMods);
export const COMMON_UPGRADES = commonUpgrades;
