/** 내부 해상도를 기기 픽셀 기준 정수 배율로 확대해 화면 가운데에 맞춘다. */
export function fitCanvas(canvas, w, h) {
  const fit = () => {
    const dpr = window.devicePixelRatio || 1;
    const scale = Math.max(1, Math.floor(Math.min((innerWidth * dpr) / w, (innerHeight * dpr) / h)));
    canvas.style.width = (w * scale) / dpr + 'px';
    canvas.style.height = (h * scale) / dpr + 'px';
  };
  addEventListener('resize', fit);
  fit();
}
