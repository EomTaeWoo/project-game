"""그림 조각(part)을 한 장의 SVG 시트로 모으는 도우미. 조각 좌표의 원점(0, 0)이 관절(회전 중심)이다."""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "sprites"
LINE = "#14121c"      # 캐릭터 외곽선
RIM = "#a6f3ea"       # 달빛 림라이트
GAP = 12

_ids = [0]


def cel(d, base, shade="", dark="#000", light="", rim="", w=5.0, line=LINE, shade_a=0.28, light_a=0.22, rim_w=5.0):
    """셀 셰이딩 도형: 밑색 → 그늘(shade) → 밝은 면(light) → 림라이트(rim, 선) → 외곽선. 안쪽 칠은 d로 잘린다."""
    _ids[0] += 1
    n = f"clip{_ids[0]}"
    s = f'<path d="{d}" fill="{base}"/>'
    if shade or light or rim:
        s += f'<clipPath id="{n}"><path d="{d}"/></clipPath><g clip-path="url(#{n})">'
        if shade:
            s += f'<path d="{shade}" fill="{dark}" fill-opacity="{shade_a}"/>'
        if light:
            s += f'<path d="{light}" fill="#fff" fill-opacity="{light_a}"/>'
        if rim:
            s += f'<path d="{rim}" fill="none" stroke="{RIM}" stroke-width="{rim_w + w}" stroke-linecap="round" stroke-linejoin="round" stroke-opacity="0.85"/>'
        s += "</g>"
    if w > 0:
        s += f'<path d="{d}" fill="none" stroke="{line}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'
    return s


def fill(d, color, a=1.0):
    return f'<path d="{d}" fill="{color}" fill-opacity="{a}"/>'


def line(d, color, w, a=1.0):
    return (f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-opacity="{a}" '
            'stroke-linecap="round" stroke-linejoin="round"/>')


def ell(x, y, rx, ry=None, color="#fff", a=1.0, stroke="", w=0.0):
    s = f' stroke="{stroke}" stroke-width="{w}"' if w else ""
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry or rx}" fill="{color}" fill-opacity="{a}"{s}/>'


def poly(pts):
    return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"


class Sheet:
    """add(이름, (왼쪽, 위, 오른쪽, 아래), svg) 로 조각을 담고 save()로 시트와 조각 표를 만든다."""

    def __init__(self, name, width=560, scale=2.0, lossy=False):
        self.name, self.width, self.scale, self.lossy = name, width, scale, lossy
        self.parts, self.defs = [], ""

    def add(self, name, box, svg):
        self.parts.append((name, box, svg))

    def save(self):
        x = y = GAP
        row = 0
        body, table = [], {}
        for name, (l, t, r, b), svg in sorted(self.parts, key=lambda p: p[1][1] - p[1][3]):
            w, h = r - l, b - t
            if x + w + GAP > self.width and x > GAP:
                x, y, row = GAP, y + row + GAP, 0
            body.append(f'<g transform="translate({x - l} {y - t})">{svg}</g>')
            table[name] = (x, y, w, h, l, t)
            x, row = x + w + GAP, max(row, h)
        height = y + row + GAP
        write(self.name, self.width, height, self.defs, "\n".join(body))
        return table


def write(name, w, h, defs, body):
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n'
        f"<defs>{defs}</defs>\n{body}\n</svg>\n", encoding="utf-8")
