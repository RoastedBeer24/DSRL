#!/usr/bin/env python3
"""브금 반복 검사: assets/audio/music-*.ogg 가 모두 loops.json 에 있고, 가져오기 설정에서 반복이 켜져 있으며,
돌아갈 지점(loop_offset)과 곡 길이가 loops.json 의 [시작, 끝] 과 맞는지 본다. 하나라도 어긋나면 1 로 끝난다(배포 빌드가 멈춘다).
    python3 scripts/check-music-loop.py         검사
    python3 scripts/check-music-loop.py --fix   가져오기 설정을 loops.json 에 맞춰 고친다 (없으면 만든다)
bake-music-loop.py 도 굽고 나서 set_import 로 설정을 맞춘다. 표준 라이브러리만 쓴다.
"""
import glob, json, os, re, struct, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO = os.path.join(ROOT, "assets/audio")
TOL = 0.05   # 초


def set_import(name, start):
    """가져오기 설정에 반복과 시작 지점을 적는다. 새 곡이라 파일이 없으면 만든다(나머지 칸은 Godot 이 가져올 때 채운다)."""
    imp = os.path.join(AUDIO, "music-%s.ogg.import" % name)
    if os.path.exists(imp):
        txt = open(imp).read()
    else:
        txt = '[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[params]\n\nloop=false\nloop_offset=0\nbpm=0\nbeat_count=0\nbar_beats=4\n'
    txt, a = re.subn(r"^loop=.*$", "loop=true", txt, flags=re.M)
    txt, b = re.subn(r"^loop_offset=.*$", "loop_offset=%.4f" % start, txt, flags=re.M)
    if a != 1 or b != 1:
        sys.exit("%s: loop / loop_offset 칸을 찾지 못했다" % imp)
    open(imp, "w").write(txt)


def ogg_len(path):
    d = open(path, "rb").read()
    i = d.index(b"\x01vorbis")
    rate = struct.unpack_from("<I", d, i + 12)[0]
    return struct.unpack_from("<q", d, d.rindex(b"OggS") + 6)[0] / rate


def check():
    loops = json.load(open(os.path.join(AUDIO, "loops.json")))
    have = {os.path.basename(f)[6:-4]: f for f in glob.glob(os.path.join(AUDIO, "music-*.ogg"))}
    bad = ["%s: loops.json 에는 있는데 ogg 가 없다" % n for n in sorted(set(loops) - set(have))]
    for n, f in sorted(have.items()):
        if n not in loops:
            bad.append("%s: loops.json 에 반복 지점이 없다" % n); continue
        s, e = loops[n]
        if abs(ogg_len(f) - e) > TOL:
            bad.append("%s: 곡 길이 %.2f초, 끝 지점 %.2f초 (다시 구워야 한다)" % (n, ogg_len(f), e))
        if not os.path.exists(f + ".import"):
            bad.append("%s: 가져오기 설정(.import)이 없다" % n); continue
        txt = open(f + ".import").read()
        if not re.search(r"^loop=true$", txt, re.M):
            bad.append("%s: 반복이 꺼져 있다" % n)
        m = re.search(r"^loop_offset=([\d.]+)$", txt, re.M)
        if not m or abs(float(m[1]) - s) > TOL:
            bad.append("%s: 돌아갈 지점 %s, 기준 %.3f초" % (n, m[1] if m else "없음", s))
    return len(have), bad


if __name__ == "__main__":
    if "--fix" in sys.argv:
        for n, (s, _e) in json.load(open(os.path.join(AUDIO, "loops.json"))).items():
            if os.path.exists(os.path.join(AUDIO, "music-%s.ogg" % n)): set_import(n, s)
    n, bad = check()
    print("\n".join(bad + ["브금 %d곡, 문제 %d건" % (n, len(bad))]))
    sys.exit(1 if bad else 0)
