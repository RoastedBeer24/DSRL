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
    if char == 'voices': continue
    doc = json.load(open(path, encoding='utf-8'))
    extra = [(f'zone-{w}', ls) for w, ls in doc.get('_zones', {}).items() if isinstance(ls, list)]
    if isinstance(doc.get('_ending'), list): extra.append(('ending', doc['_ending']))
    for scene, lines in extra:
        for i, l in enumerate(lines):
            lid = f'{char}-{scene}-{i + 1:02d}'
            who = char if l['who'] == 'me' else l['who']
            v = voices.get(who, {})
            rows.append([lid, v.get('name', who), v.get('voice_id', ''), l['face'], l['text'],
                         'O' if os.path.exists(os.path.join(ROOT, 'assets/voice', lid + '.mp3')) else ''])
    for boss, scenes in doc.items():
        if boss.startswith('_'): continue
        sets = [(k, scenes[k]) for k in ('meet', 'defeat') if k in scenes]
        sets += [(f'shift{i + 1}', ls) for i, ls in enumerate(scenes.get('shift', []))]
        for scene, lines in sets:
            for i, l in enumerate(lines):
                lid = f'{char}-{boss}-{scene}-{i + 1:02d}'
                who = char if l['who'] == 'me' else boss
                v = voices.get(who, {})
                rows.append([lid, v.get('name', who), v.get('voice_id', ''), l['face'], l['text'],
                             'O' if os.path.exists(os.path.join(ROOT, 'assets/voice', lid + '.mp3')) else ''])
out = os.path.join(ROOT, 'docs/voice-lines.csv')
with open(out, 'w', newline='', encoding='utf-8-sig') as f:
    w = csv.writer(f)
    w.writerow(['id', '화자', 'voice_id', '표정', '대사', '녹음됨'])
    w.writerows(rows)
print(f'{len(rows)}줄 → {out}')
