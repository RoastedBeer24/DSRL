#!/usr/bin/env python3
"""브금 반복 굽기: assets/audio/src/music-*.mp3(원본)과 assets/audio/loops.json({이름: [시작, 끝]} 초)으로
assets/audio/music-<이름>.ogg 를 만든다. 파일은 끝 지점에서 자르고, 마지막 XF 초에는 시작 지점 바로 앞 소리를
겹쳐 둔다(같은 세기 교차). 그래서 Godot 이 끝에서 시작 지점(loop_offset)으로 돌아갈 때 끊김 없이 이어진다.
반복 지점은 소리 분석으로 고른 값이다 (마디 단위, 앞뒤 소리가 가장 닮은 쌍). 필요: librosa, soundfile, ffmpeg.
    python3 scripts/bake-music-loop.py [이름...]
"""
import sys, json, os, subprocess, tempfile, numpy as np, librosa, soundfile as sf
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
XF = 0.08
loops = json.load(open(os.path.join(ROOT, "assets/audio/loops.json")))
names = sys.argv[1:] or list(loops)
for name in names:
    S, E = loops[name]
    src = os.path.join(ROOT, "assets/audio/src/music-%s.mp3" % name)
    y, sr = librosa.load(src, sr=44100, mono=False)
    if y.ndim == 1: y = np.stack([y, y])
    s, e, n = int(S * sr), int(E * sr), int(XF * sr)
    out = y[:, :e].copy()
    k = np.linspace(0.0, 1.0, n)
    out[:, e - n:e] = y[:, e - n:e] * np.cos(k * np.pi / 2) + y[:, s - n:s] * np.sin(k * np.pi / 2)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as t:
        sf.write(t.name, out.T, sr)
    dst = os.path.join(ROOT, "assets/audio/music-%s.ogg" % name)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", t.name, "-c:a", "libvorbis", "-q:a", "5", dst], check=True)
    os.unlink(t.name)
    # 가져오기 설정: 반복 켜고 시작 지점을 loop_offset 으로
    imp = dst + ".import"
    if os.path.exists(imp):
        txt = open(imp).read()
        import re
        txt = re.sub(r"^loop=.*$", "loop=true", txt, flags=re.M)
        txt = re.sub(r"^loop_offset=.*$", "loop_offset=%.4f" % (s / sr), txt, flags=re.M)
        open(imp, "w").write(txt)
    print(name, "반복 %.2f ~ %.2f 초 (%.1f 초)" % (S, E, E - S))
