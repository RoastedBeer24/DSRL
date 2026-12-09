// 키 배치와 화면 버튼 (조작은 초안, 확정 전). 입력 장치를 게임 동작으로 바꾸는 곳은 여기 하나다.
export const BUTTONS = [
  { id: 'focus', x: 30, y: 446, r: 24, label: '저속' },
  { id: 'burst', x: 240, y: 446, r: 24, label: '버스트' },   // 누를 수도 있고, 충전 표시도 겸한다
  { id: 'pause', x: 256, y: 13, r: 10 },
];

export function readControls(input) {
  return {
    ax: (input.down('ArrowRight', 'KeyD') ? 1 : 0) - (input.down('ArrowLeft', 'KeyA') ? 1 : 0),
    ay: (input.down('ArrowDown', 'KeyS') ? 1 : 0) - (input.down('ArrowUp', 'KeyW') ? 1 : 0),
    focus: input.down('ShiftLeft', 'ShiftRight') || input.held('focus'),
    burst: input.hit('KeyX', 'Space') || input.btnHit('burst') || input.doubleTap,   // 더블탭은 터치에서만 생긴다
    confirm: input.hit('KeyZ', 'Enter', 'Space'),
    up: input.hit('ArrowUp', 'KeyW'),
    down: input.hit('ArrowDown', 'KeyS'),
    pause: input.hit('Escape', 'KeyP') || input.btnHit('pause'),
    mute: input.hit('KeyM'),
    tapped: input.taps.length > 0,
  };
}
