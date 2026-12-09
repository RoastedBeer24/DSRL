// 보스 그림 찾기: assets/bosses/ 에 '<id>-sheet.png'·'.json' 과 '<id>-portrait-<표정>.png' 를 넣으면 자동으로 묶인다.
const png = import.meta.glob('../../assets/bosses/*.png', { eager: true, import: 'default' });
const json = import.meta.glob('../../assets/bosses/*.json', { eager: true, import: 'default' });

/** 세계 파일의 boss에 펼쳐 넣는다: { sheet: { url, meta }, portraits: { 표정: url } } */
export function bossAssets(id) {
  const dir = '../../assets/bosses/', portraits = {};
  for (const [path, url] of Object.entries(png)) {
    const m = path.match(new RegExp(`/${id}-portrait-([a-z]+)\\.png$`));
    if (m) portraits[m[1]] = url;
  }
  return { sheet: { url: png[`${dir}${id}-sheet.png`], meta: json[`${dir}${id}-sheet.json`] }, portraits };
}
