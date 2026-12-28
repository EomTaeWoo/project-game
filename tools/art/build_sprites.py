#!/usr/bin/env python3
"""그림을 다시 만든다: assets/sprites/*.svg 와 조각 표 data/sprite_parts.gd.
사용법: python3 tools/art/build_sprites.py  (그다음 godot --headless --path . --import)"""
import background
import characters
from sheet import ROOT

HEAD = '''extends RefCounted
## 그림 조각 표. tools/art/build_sprites.py가 만든다. 직접 고치지 않는다.
## 시트 → 조각 → [시트 안의 칸, 관절(원점)에서 칸 왼쪽 위까지]. 단위는 SVG 픽셀.

const SHEETS := {
'''


def main():
    out = HEAD
    for sheet in [make() for make in characters.ALL] + background.build():
        out += f'\t"{sheet.name}": {{\n'
        for name, (x, y, w, h, l, t) in sheet.save().items():
            out += f'\t\t"{name}": [Rect2({x}, {y}, {w}, {h}), Vector2({l}, {t})],\n'
        out += "\t},\n"
    (ROOT / "data" / "sprite_parts.gd").write_text(out + "}\n", encoding="utf-8")


if __name__ == "__main__":
    main()
