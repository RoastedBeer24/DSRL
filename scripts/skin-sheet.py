#!/usr/bin/env python3
# 스킨 전용 이펙트(game/content/skinfx.gd) 확인 도구.
#   python3 scripts/skin-sheet.py <그림.png> <캐릭터,...>   원래 이펙트와 스킨 이펙트를 한 줄씩 나란히 그린다 (* 는 생김새까지 바뀐 것)
#   python3 scripts/skin-sheet.py check                     캐릭터 코드가 쓰는 이펙트가 USE 에 다 있는지, 표의 이름이 맞는지 본다
# 색 옮기기는 core/recolor.gd 와 같은 계산이다. 한쪽을 고치면 다른 쪽도 고친다.
import re,os,glob,json,sys,colorsys
import numpy as np
from PIL import Image,ImageDraw
C='kohaku kuroha nefer saha fa01 fa00 shiori lingling elise neji igna luka lyra marin noel celes hongran ara silva elly sigri tobi astrea page'.split()
fxn={os.path.basename(f)[:-4] for f in glob.glob('assets/fx/*.png')}
def used(c):
    p=f'game/content/{c}_p.gd'
    if not os.path.exists(p): p=f'game/content/{c}.gd'
    s=''.join(open(q).read() for q in [p]+glob.glob(f'game/content/{c}_b.gd'))
    return sorted(x for x in set(re.findall(r'fxs?\.([a-z_][\w]*)',s))|set(re.findall(r'"([a-z0-9]+(?:-[a-z0-9]+)*)"',s)) if x in fxn)
def frame(n):
    j=json.load(open(f'assets/fx/{n}.json')); im=Image.open(f'assets/fx/{n}.png').convert('RGBA')
    fr=j['frames']; fr=fr if isinstance(fr,list) else list(fr.values())
    k=len(fr)//3 if not j['meta']['pixelfx'].get('loop') else 0
    b=max(fr[:max(1,len(fr)*2//3)],key=lambda f:f['frame']['w']*f['frame']['h']) if not j['meta']['pixelfx'].get('loop') else fr[0]
    f=b['frame']; return im.crop((f['x'],f['y'],f['x']+f['w'],f['y']+f['h']))
def table():
    s=open('game/content/skinfx.gd').read(); s=s[s.index('const TABLE := ')+15:]; s=s[:s.index('\n}\n')+2]
    s=re.sub(r'#(?![0-9a-f]{6}).*','',s); s=re.sub(r',(\s*[}\]])',r'\1',s); return json.loads(s)
def hx(h): return np.array([int(h[i:i+2],16)/255 for i in (0,2,4)])
def recolor(im,maps):
    a=np.asarray(im).astype(float)/255; r=a[...,:3]; mx=r.max(-1); mn=r.min(-1); d=mx-mn; sat=np.where(mx>0,d/np.maximum(mx,1e-6),0)
    dd=np.maximum(d,1e-6); h=np.where(mx==r[...,0],((r[...,1]-r[...,2])/dd)%6,np.where(mx==r[...,1],(r[...,2]-r[...,0])/dd+2,(r[...,0]-r[...,1])/dd+4))*60
    t=mx*(1-sat*0.5); out=r.copy(); done=np.zeros(mx.shape,bool)
    for h0,h1,c0,c1,c2 in maps:
        m=((h>=h0)&(h<h1)) if h0<=h1 else ((h>=h0)|(h<h1))
        m&=~done; done|=m
        P=[np.zeros(3),hx(c0),hx(c1),hx(c2),np.ones(3)]; X=[0,.22,.5,.8,1.0]
        ramp=np.stack([np.interp(t,X,[p[i] for p in P]) for i in range(3)],-1)
        w=np.clip((sat-0.04)/0.12,0,1)[...,None]
        out=np.where(m[...,None],r*(1-w)+ramp*w,out)
    a[...,:3]=out; return Image.fromarray((a*255+.5).astype('uint8'),'RGBA')
SHARED = ('hit', 'burst', 'pop', 'boom', 'talisman-hit')

def check():
    t = table(); src = open('game/content/skinfx.gd').read(); bad = 0
    use = {m[0]: set(re.findall(r'"([^"]+)"', m[1])) for m in re.findall(r'^\t"(\w+)": \[(.*)\],$', src[src.index('const USE'):], re.M)}
    for c in C:
        miss = set(used(c)) - use.get(c, set()) - set(SHARED) - {'ouro-snap'}
        if miss: bad += 1; print(c, 'USE 에 없음:', ' '.join(sorted(miss)))
    for k, d in t.items():
        names = list(d['fx']) + list(d['fx'].values()) + d['show'] + [d['burst']] + list(d.get('only', {}))
        for n in names:
            if n not in fxn: bad += 1; print(k, '없는 이펙트:', n)
        if len(d['map']) > 6: bad += 1; print(k, '규칙이 여섯을 넘음')
    print('문제', bad); return bad

if __name__=='__main__':
    if sys.argv[1] == 'check': sys.exit(1 if check() else 0)
    T=table() if os.path.exists('game/content/skinfx.gd') else {}
    cs=sys.argv[2].split(','); rows=[]
    for c in cs:
        k=[x for x in T if x.split('-')[0]==c]; u=used(c)
        u=[x for x in u if x not in('burst','hit','boom')]; rows.append((c,u,None))
        if k: rows.append((k[0],u,T[k[0]]))
    CW=100; W=Image.new('RGB',(CW*17,112*len(rows)),(26,24,44)); d=ImageDraw.Draw(W)
    for i,(c,u,t) in enumerate(rows):
        for q,n in enumerate(u[:17]):
            m=n
            if t and n in t.get('fx',{}) and os.path.exists(f"assets/fx/{t['fx'][n]}.png"): m=t['fx'][n]
            f=frame(m)
            if t and m==n: f=recolor(f,t.get('only',{}).get(n, [[0,360]+t['main']] if n in ('hit','burst','pop','boom','talisman-hit') else t['map']))
            f.thumbnail((CW-6,96)); 
            if f.width<36 and f.height<36: f=f.resize((f.width*2,f.height*2),0)
            W.paste(f,(q*CW+3,i*112+13),f); d.text((q*CW+2,i*112),(n if not t else ('*' if m!=n else '')+n)[-16:],fill=(200,200,220))
        d.line((0,i*112+111,CW*17,i*112+111),fill=(70,70,90))
    W.save(sys.argv[1])
