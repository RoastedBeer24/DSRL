#!/usr/bin/env python3
"""앱 아이콘을 만든다. 원본: assets/ui/src/icon-fg.png (캐릭터, 투명 배경), icon-bg.png (배경). 둘 다 256×256.
만드는 것 (assets/ui/): icon.png 256 (창·기본), icon.ico (Windows exe), icon-android.png 192,
icon-android-fg.png / icon-android-bg.png 432 (적응형. 가운데 원만 보이므로 캐릭터를 1.25배로 키워 가운데에 놓는다)."""
from pathlib import Path
from PIL import Image
ui = Path(__file__).resolve().parent.parent / "assets/ui"
fg = Image.open(ui / "src/icon-fg.png").convert("RGBA")
bg = Image.open(ui / "src/icon-bg.png").convert("RGBA")
full = Image.alpha_composite(bg, fg)
full.save(ui / "icon.png")
full.save(ui / "icon.ico", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
full.resize((768, 768), Image.NEAREST).resize((192, 192), Image.LANCZOS).save(ui / "icon-android.png")
big = fg.resize((768, 768), Image.NEAREST).resize((320, 320), Image.LANCZOS)
afg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
afg.alpha_composite(big, (56, 62))
afg.save(ui / "icon-android-fg.png")
bg.resize((432, 432), Image.BILINEAR).convert("RGB").save(ui / "icon-android-bg.png")
