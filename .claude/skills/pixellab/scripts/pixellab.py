#!/usr/bin/env python3
"""PixelLab API 보조 도구 (DSRL).

  balance                              남은 생성 횟수 확인 (무료)
  image    DESC OUT.png [옵션]         pixflux로 도트 1장 생성 (1회 차감)
  refimage DESC REF.png OUTPREFIX      참조 그림을 넣어 후보 여러 장 생성 (Pro, 10회 차감)
  animate  FIRST.png ACTION OUTPREFIX  v3 텍스트 애니메이션 (1회 차감, 프레임 N+1장 저장)
                                       --loop 를 붙이면 마지막 프레임도 첫 프레임으로 맞춰 반복 재생용이 된다
  topixel  IN.png OUT.png --size WxH   일반 그림을 도트로 변환 (1회 차감)
  snap     REF.png IN.png... --out DIR 프레임 색을 기준 이미지 팔레트에 맞춤 (무료, 로컬)
  lean     AMOUNT OUTDIR FRAME.png...  행 밀기로 기울임 프레임 생성 (무료, 로컬. 음수는 왼쪽)
  sheet    OUT.png FRAME.png...        프레임을 가로 한 줄 시트로 묶음 (무료, 로컬)
  preview  IN.png OUT.png [--scale N]  어두운 배경에 정수 배율로 확대 (무료, 로컬)

생성 명령에 --dry-run 을 붙이면 요청 내용만 출력하고 보내지 않는다.
토큰은 환경(dsrl)의 네트워크 시크릿으로 프록시가 넣어 준다. 코드에 토큰을 적지 않는다.
"""
import argparse, base64, io, json, subprocess, sys, time
from PIL import Image

API = "https://api.pixellab.ai/v2"


def curl(method, path, body=None, timeout=200):
    cmd = ["curl", "-sS", "-m", str(timeout), "-X", method, API + path]
    if body is not None:
        cmd += ["-H", "Content-Type: application/json", "--data-binary", "@-"]
    r = subprocess.run(cmd, input=json.dumps(body) if body is not None else None,
                       capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit("curl 실패: " + r.stderr.strip())
    try:
        return json.loads(r.stdout)
    except ValueError:
        sys.exit("응답을 해석할 수 없음: " + r.stdout[:300])


def b64(path):
    return {"type": "base64", "base64": base64.b64encode(open(path, "rb").read()).decode()}


def save_b64(data, out):
    if isinstance(data, dict):
        data = data["base64"]
    open(out, "wb").write(base64.b64decode(data.split(",")[-1]))


def size(s):
    w, h = s.lower().split("x")
    return {"width": int(w), "height": int(h)}


def send(args, path, body):
    if args.dry_run:
        shown = json.loads(json.dumps(body))
        for k, v in shown.items():
            if isinstance(v, dict) and "base64" in v:
                v["base64"] = "<%d자>" % len(v["base64"])
        print("POST", path, json.dumps(shown, ensure_ascii=False, indent=1))
        sys.exit(0)
    return curl("POST", path, body)


def wait_job(jid):
    s = {}
    for _ in range(120):
        time.sleep(5)
        s = curl("GET", "/background-jobs/" + jid, timeout=60)
        if s.get("status") in ("completed", "failed"):
            break
    return s


def cmd_refimage(args):
    ref = Image.open(args.ref).convert("RGB")
    if max(ref.size) > 1024:
        k = 1024 / max(ref.size)
        ref = ref.resize((round(ref.width * k), round(ref.height * k)), Image.LANCZOS)
    buf = io.BytesIO(); ref.save(buf, "PNG")
    body = {"description": args.desc, "image_size": size(args.size), "no_background": True, "seed": args.seed,
            "reference_images": [{"image": {"type": "base64", "base64": base64.b64encode(buf.getvalue()).decode()},
                                  "size": {"width": ref.width, "height": ref.height},
                                  "usage_description": args.usage}]}
    d = send(args, "/generate-image-v2", body)
    jid = d.get("background_job_id")
    if not jid:
        sys.exit("요청 실패: " + json.dumps(d, ensure_ascii=False)[:400])
    s = wait_job(jid)
    imgs = (s.get("last_response") or {}).get("images") or []
    if s.get("status") != "completed" or not imgs:
        sys.exit("생성 실패: " + json.dumps(s, ensure_ascii=False)[:400])
    for i, im in enumerate(imgs):
        save_b64(im, "%s-%02d.png" % (args.prefix, i))
    print("저장: %s-00..%02d.png (%d장) 차감: %s" % (
        args.prefix, len(imgs) - 1, len(imgs), (s.get("last_response") or {}).get("billing_usage")))


def cmd_lean(args):
    import os
    os.makedirs(args.out, exist_ok=True)
    ims = [Image.open(f).convert("RGBA") for f in args.frames]
    top = min(i.getbbox()[1] for i in ims); bot = max(i.getbbox()[3] for i in ims)
    for f, im in zip(args.frames, ims):
        out = Image.new("RGBA", im.size, (0, 0, 0, 0))
        for y in range(im.height):
            t = min(1, max(0, (bot - 1 - y) / max(1, bot - 1 - top)))
            out.paste(im.crop((0, y, im.width, y + 1)), (int(round(t * args.amount)), y))
        a = sum(1 for p in out.getchannel("A").tobytes() if p); b = sum(1 for p in im.getchannel("A").tobytes() if p)
        if a != b:
            sys.exit("%s: 기울이면 %d픽셀이 화면 밖으로 잘린다. 양을 줄이거나 그림을 가운데로 옮긴다." % (f, b - a))
        out.save(os.path.join(args.out, os.path.basename(f)))
    print("기울임 %+d픽셀로 %d장 저장: %s" % (args.amount, len(ims), args.out))


def cmd_balance(args):
    d = curl("GET", "/balance")
    sub = d.get("subscription") or {}
    print("남은 생성: %s / %s (%s), 크레딧 $%s" % (
        sub.get("generations"), sub.get("total"), sub.get("status"),
        (d.get("credits") or {}).get("usd")))


def cmd_image(args):
    body = {"description": args.desc, "image_size": size(args.size), "no_background": True,
            "view": args.view, "direction": args.direction, "outline": args.outline,
            "shading": args.shading, "detail": args.detail, "seed": args.seed}
    d = send(args, "/create-image-pixflux", body)
    if "image" not in d:
        sys.exit("생성 실패: " + json.dumps(d, ensure_ascii=False)[:400])
    save_b64(d["image"], args.out)
    print("저장:", args.out, "차감:", d.get("usage"))


def cmd_animate(args):
    body = {"first_frame": b64(args.first), "action": args.action,
            "frame_count": args.frames, "no_background": True, "seed": args.seed}
    if args.loop:
        body["last_frame"] = b64(args.first)
    d = send(args, "/animate-with-text-v3", body)
    jid = d.get("background_job_id")
    if not jid:
        sys.exit("요청 실패: " + json.dumps(d, ensure_ascii=False)[:400])
    s = {}
    for _ in range(90):
        time.sleep(5)
        s = curl("GET", "/background-jobs/" + jid, timeout=60)
        if s.get("status") in ("completed", "failed"):
            break
    lr = s.get("last_response") or {}
    imgs = lr.get("images") or []
    if s.get("status") != "completed" or not imgs:
        sys.exit("애니메이션 실패: " + json.dumps(s, ensure_ascii=False)[:400])
    for i, im in enumerate(imgs):
        save_b64(im, "%s-%d.png" % (args.prefix, i))
    print("저장: %s-0..%d.png (0번은 입력 프레임) 차감: %s" % (
        args.prefix, len(imgs) - 1, lr.get("billing_usage")))


def cmd_topixel(args):
    im = Image.open(args.src).convert("RGB")
    buf = io.BytesIO(); im.save(buf, "PNG")
    body = {"image": {"type": "base64", "base64": base64.b64encode(buf.getvalue()).decode()},
            "image_size": {"width": im.width, "height": im.height},
            "output_size": size(args.size), "seed": args.seed}
    d = send(args, "/image-to-pixelart", body)
    if "image" not in d:
        sys.exit("변환 실패: " + json.dumps(d, ensure_ascii=False)[:400])
    save_b64(d["image"], args.out)
    print("저장:", args.out, "차감:", d.get("usage"))


def cmd_snap(args):
    import os
    ref = Image.open(args.ref).convert("RGBA")
    pal = sorted(set(p[:3] for p in ref.get_flattened_data() if p[3] > 0)) \
        if hasattr(ref, "get_flattened_data") else sorted(set(p[:3] for p in ref.getdata() if p[3] > 0))
    os.makedirs(args.out, exist_ok=True)
    for f in args.frames:
        im = Image.open(f).convert("RGBA"); px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                if a < 128:
                    px[x, y] = (0, 0, 0, 0)
                else:
                    c = min(pal, key=lambda c: (c[0]-r)**2 + (c[1]-g)**2 + (c[2]-b)**2)
                    px[x, y] = (*c, 255)
        o = os.path.join(args.out, os.path.basename(f)); im.save(o)
    print("팔레트 %d색에 맞춰 %d장 저장: %s" % (len(pal), len(args.frames), args.out))


def cmd_sheet(args):
    ims = [Image.open(f).convert("RGBA") for f in args.frames]
    w, h = ims[0].size
    if any(i.size != (w, h) for i in ims):
        sys.exit("프레임 크기가 서로 다름")
    sheet = Image.new("RGBA", (w * len(ims), h), (0, 0, 0, 0))
    for i, im in enumerate(ims):
        sheet.paste(im, (i * w, 0))
    sheet.save(args.out)
    print("시트 저장: %s (%d프레임, 프레임 %dx%d)" % (args.out, len(ims), w, h))


def cmd_preview(args):
    im = Image.open(args.src).convert("RGBA")
    big = im.resize((im.width * args.scale, im.height * args.scale), Image.NEAREST)
    bg = Image.new("RGBA", big.size, (40, 44, 60, 255)); bg.alpha_composite(big); bg.save(args.out)
    print("미리보기 저장:", args.out)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    sp.add_parser("balance").set_defaults(fn=cmd_balance)
    p = sp.add_parser("image"); p.set_defaults(fn=cmd_image)
    p.add_argument("desc"); p.add_argument("out"); p.add_argument("--size", default="32x48")
    p.add_argument("--view", default="low top-down", choices=["side", "low top-down", "high top-down"])
    p.add_argument("--direction", default="north")
    p.add_argument("--outline", default="single color black outline")
    p.add_argument("--shading", default="basic shading"); p.add_argument("--detail", default="medium detail")
    p.add_argument("--seed", type=int, default=1); p.add_argument("--dry-run", action="store_true")
    p = sp.add_parser("animate"); p.set_defaults(fn=cmd_animate)
    p.add_argument("first"); p.add_argument("action"); p.add_argument("prefix")
    p.add_argument("--frames", type=int, default=4); p.add_argument("--seed", type=int, default=3)
    p.add_argument("--loop", action="store_true")
    p.add_argument("--dry-run", action="store_true")
    p = sp.add_parser("refimage"); p.set_defaults(fn=cmd_refimage)
    p.add_argument("desc"); p.add_argument("ref"); p.add_argument("prefix"); p.add_argument("--size", default="32x48")
    p.add_argument("--usage", default="character design reference. Keep the same character, outfit and colors.")
    p.add_argument("--seed", type=int, default=7); p.add_argument("--dry-run", action="store_true")
    p = sp.add_parser("lean"); p.set_defaults(fn=cmd_lean)
    p.add_argument("amount", type=int); p.add_argument("out"); p.add_argument("frames", nargs="+")
    p = sp.add_parser("topixel"); p.set_defaults(fn=cmd_topixel)
    p.add_argument("src"); p.add_argument("out"); p.add_argument("--size", default="96x96")
    p.add_argument("--seed", type=int, default=1); p.add_argument("--dry-run", action="store_true")
    p = sp.add_parser("snap"); p.set_defaults(fn=cmd_snap)
    p.add_argument("ref"); p.add_argument("frames", nargs="+"); p.add_argument("--out", required=True)
    p = sp.add_parser("sheet"); p.set_defaults(fn=cmd_sheet)
    p.add_argument("out"); p.add_argument("frames", nargs="+")
    p = sp.add_parser("preview"); p.set_defaults(fn=cmd_preview)
    p.add_argument("src"); p.add_argument("out"); p.add_argument("--scale", type=int, default=6)
    args = ap.parse_args(); args.fn(args)


if __name__ == "__main__":
    main()
