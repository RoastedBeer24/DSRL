// 게임 전체 수치. 확정 사양과 베타용 임시값을 구분해 둔다.

// ── 확정 (CLAUDE.md)
export const W = 270, H = 480;        // 내부 해상도
export const SPRITE_W = 32, SPRITE_H = 48; // 플레이어 스프라이트 틀
export const STEP = 1 / 60;           // 고정 갱신 간격

// ── 임시 (GDD 미정 항목. 정해지면 여기만 고친다)
export const ZONES = 3;               // 구역 수 (GDD 초안은 5~7)
export const WAVES_PER_ZONE = 7;
export const INTRO_TIME = 3;          // 구역 시작 연출 시간(초)
export const ZONE_HP_SCALE = 0.35;    // 구역마다 일반 적 체력 증가율
export const BOSS_HP_SCALE = 0.3;     // 구역마다 보스 체력 증가율
export const DIFF_SCALE = 0.3;        // 구역마다 난이도 계수(g.diff) 증가
export const MAX_BULLETS = 700;
export const INV_TIME = 2.6;          // 피격 후 무적 시간
export const HIT_CLEAR_RADIUS = 90;   // 피격 시 주변 탄이 지워지는 반지름
export const GRAZE_RADIUS = 14;       // 스침 판정 반지름
// 버스트 게이지 (0~100). 충전 방식은 미정이라 '피해·처치·스침으로 차는 게이지'를 임시로 쓴다.
export const GAUGE = { start: 100, perDamage: 0.022, perKill: 1.5, perGraze: 0.8, onHit: 12 };
export const SCORE = { graze: 20, clear: 10 };
// 차원석: 런이 끝나면 받는 재화. 캐릭터·스킨 해금에 쓴다 (확정). 획득량 공식은 임시.
export const STONES = { perZone: 10, perScore: 1 / 2000, clear: 30 };
// 소리 음량 (임시). sfx는 assets/audio/ 의 파일 이름별.
export const SOUND = {
  music: 0.4,
  sfx: { pop: 0.3, hurt: 0.7, burst: 0.7, boom: 0.7, select: 0.4, powerup: 0.5, warn: 0.6, clear: 0.6, ready: 0.45 },
};
export const DOUBLE_TAP = { time: 0.3, dist: 36 };   // 모바일 버스트: 이 시간·거리 안에 두 번 누르기
export const PORTRAIT = 128;          // 초상화 한 변 (확정)
export const BOSS_ATTACK_EVERY = 3.2; // 보스 공격 모션을 다시 트는 간격(초, 임시)
export const STORY_DELAY = { meet: 1.3, defeat: 1.3 };   // 보스 등장·격파 뒤 대화가 뜨기까지(초)
export const FONT = 'Galmuri11', FONT_SMALL = 'Galmuri9';
export const SAVE_PREFIX = 'dsrl.';
