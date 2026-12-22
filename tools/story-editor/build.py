# 이야기 편집실 아티팩트(대사·설정 검토판)의 데이터를 굽는다. python3 tools/story-editor/build.py [출력 폴더]
# 출력 폴더에 meta.json·lore.json·<캐릭터>.json 이 생긴다. index.html 과 함께 data/ 로 올린다
import json,re,os,sys
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'); O=sys.argv[1] if len(sys.argv)>1 else os.path.join(os.path.dirname(os.path.abspath(__file__)),'out','data')
os.makedirs(O,exist_ok=True)
ids=json.load(open(f'{R}/scripts/story-ids.json',encoding='utf-8'))
names={}; zname={}; order=[]
for zid,z in ids['zones'].items():
    zname[zid]=z['name']
    for b in z['bosses']: names[b[0]]=(b[1],b[2],zid,'boss'); order.append(b[0])
    for m in z['mids']: names[m[0]]=(m[1],m[2],zid,'mid'); order.append(m[0])
for cid,(n,t,own) in ids['chars'].items(): names.setdefault(cid,(n,t,'','char'))
chars=[]
for cid,(n,t,own) in ids['chars'].items():
    p=f'{R}/game/content/story/{cid}.json'
    if not os.path.exists(p): continue
    d=json.load(open(p,encoding='utf-8'))
    rows=[]
    def add(sec,kind,key,l,boss):
        who=l['who']
        sp=n if who=='me' else (names.get(boss,(boss,))[0] if who=='boss' else names.get(who,(who,))[0])
        rows.append({"k":key,"s":sec,"t":kind,"w":who,"sp":sp,"f":l['face'],"x":l['text']})
    for z,ls in d.get('_zones',{}).items():
        for i,l in enumerate(ls): add('z:'+z,'구역 입장',f'_zones/{z}/{i}',l,'')
    keys=[k for k in d if not k.startswith('_')]
    keys.sort(key=lambda k:(order.index(k) if k in order else 999))
    for b in keys:
        sc=d[b]
        for i,l in enumerate(sc.get('meet',[])): add('b:'+b,'만남',f'{b}/meet/{i}',l,b)
        for j,g in enumerate(sc.get('shift',[])):
            for i,l in enumerate(g if isinstance(g,list) else [g]): add('b:'+b,f'페이즈 {j+1}',f'{b}/shift/{j}/{i}',l,b)
        for i,l in enumerate(sc.get('defeat',[])): add('b:'+b,'격파',f'{b}/defeat/{i}',l,b)
    for i,l in enumerate(d.get('_ending',[])): add('e','후일담',f'_ending/{i}',l,'')
    json.dump(rows,open(f'{O}/{cid}.json','w',encoding='utf-8'),ensure_ascii=False,separators=(',',':'))
    chars.append({"id":cid,"n":n,"t":t,"own":own,"c":len(rows)})
secs={}
for k,(n,t,z,kind) in names.items():
    if kind!='char': secs['b:'+k]={"n":n,"t":t,"z":zname.get(z,''),"m":kind=='mid'}
for z,n in zname.items():
    if not ids['zones'][z].get('rush'): secs['z:'+z]={"n":n,"t":"구역 입장","z":n}  # 러시 전용 구역은 입장 대화가 없다
secs['e']={"n":"후일담","t":"니힐을 쓰러뜨린 뒤","z":""}
# 설정 문서: ## / ### 단위로 나눈다
md=open(f'{R}/docs/STORY.md',encoding='utf-8').read()
parts=re.split(r'(?m)^(?=#{2,3} )',md)
lore=[]
for i,p in enumerate(parts):
    m=re.match(r'(#{2,3}) (.*)\n',p)
    title=m.group(2).strip() if m else '머리말'
    lv=len(m.group(1)) if m else 1
    body=p[m.end():] if m else p
    lore.append({"id":f"s{i:03d}","h":title,"l":lv,"b":body.strip('\n')})
json.dump({"chars":chars,"secs":secs},open(f'{O}/meta.json','w',encoding='utf-8'),ensure_ascii=False,separators=(',',':'))
json.dump(lore,open(f'{O}/lore.json','w',encoding='utf-8'),ensure_ascii=False,separators=(',',':'))
print(len(chars),'chars',len(lore),'lore sections')
