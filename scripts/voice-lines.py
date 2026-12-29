#!/usr/bin/env python3
"""대본에서 더빙 녹음 목록을 뽑는다.
    python3 scripts/voice-lines.py            → docs/voice-lines.csv
줄 id 규칙은 game/core/story.gd 와 같다: <캐릭터>-<보스>-<장면>-<번호>. 음성 파일은 assets/voice/<id>.mp3."""
import csv, glob, json, os

ROOT = os.path.join(os.path.dirname(__file__), '..')
voices = json.load(open(os.path.join(ROOT, 'game/content/story/voices.json'), encoding='utf-8'))
rows = []
for path in sorted(glob.glob(os.path.join(ROOT, 'game/content/story/*.json'))):
    char = os.path.basename(path)[:-5]
    if char in ('voices', 'reacts'): continue
    doc = json.load(open(path, encoding='utf-8'))
    def add(prefix, lines, boss=None):
        for i, l in enumerate(lines):
            who = char if l['who'] == 'me' else (boss or l['who'])
            v = voices.get(who, {})
            lid = f'{char}-{prefix}-{i + 1:02d}'
            for k, x in [(lid, l)] + [(f'{lid}-met-{b}', m) for b, m in l.get('met', {}).items()]:   # met: 어떤 보스를 먼저 쓰러뜨린 판의 대사
                rows.append([k, v.get('name', who), v.get('voice_id', ''), x['face'], x['text'],
                             'O' if os.path.exists(os.path.join(ROOT, 'assets/voice', k + '.mp3')) else ''])
    def add_boss(boss, scenes, tail=''):
        for k in ('meet', 'defeat'):
            if k in scenes: add(f'{boss}-{k}{tail}', scenes[k], boss)
        for i, ls in enumerate(scenes.get('shift', [])): add(f'{boss}-shift{i + 1}{tail}', ls, boss)
    for w, ls in doc.get('_zones', {}).items():
        if isinstance(ls, list): add(f'zone-{w}', ls)
    for last, scenes in doc.get('_endings', {}).items():
        for s in scenes: add('ending-' + ('' if last == 'nihil' else last + '-') + s['id'], s['lines'])
    for boss, scenes in doc.items():
        if not boss.startswith('_'): add_boss(boss, scenes)
    for first, bosses in doc.get('_met', {}).items():
        for boss, scenes in bosses.items(): add_boss(boss, scenes, '-met-' + first)
for boss, whos in json.load(open(os.path.join(ROOT, 'game/content/story/reacts.json'), encoding='utf-8')).items():   # 싸움 중 보스의 반응
    v = voices.get(boss, {})
    for who, ls in whos.items():
        for kind, l in ls.items():
            lid = f"{'any' if who == '_' else who}-{boss}-react-{kind}"
            rows.append([lid, v.get('name', boss), v.get('voice_id', ''), l['face'], l['text'],
                         'O' if os.path.exists(os.path.join(ROOT, 'assets/voice', lid + '.mp3')) else ''])
out = os.path.join(ROOT, 'docs/voice-lines.csv')
with open(out, 'w', newline='', encoding='utf-8-sig') as f:
    w = csv.writer(f)
    w.writerow(['id', '화자', 'voice_id', '표정', '대사', '녹음됨'])
    w.writerows(rows)
print(f'{len(rows)}줄 → {out}')
