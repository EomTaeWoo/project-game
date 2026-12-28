"""배경 그림(오리지널): 원경(하늘·달·산과 탑) / 중경 소품(아치·기둥·분수·고사목·덤불) / 근경(돌바닥·꽃밭) / 달빛 바다.
배경에는 외곽선을 쓰지 않는다. 팔레트는 이슈 #13 기준. 난수는 고정 시드라 다시 만들어도 같은 그림이 나온다."""
import math
import random

from sheet import Sheet, cel, ell, fill, line, poly, write

NIGHT, INDIGO, SKY, CREAM, VIOLET, JADE = "#0B1026", "#1E2A5A", "#7FB2E5", "#F2E9D8", "#9B7EDE", "#3FBF9B"
FAR_W, FAR_H = 2480, 640
FLOOR_W, FLOOR_H = 1200, 600


def grad(name, stops, x2=0, y2=1):
    return (f'<linearGradient id="{name}" x1="0" y1="0" x2="{x2}" y2="{y2}">'
            + "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops) + "</linearGradient>")


def radial(name, stops):
    return (f'<radialGradient id="{name}" cx="0.5" cy="0.5" r="0.5">'
            + "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops) + "</radialGradient>")


def stars(rng, w, h, n):
    s = ""
    for _ in range(n):
        x, y = rng.uniform(0, w), rng.uniform(0, h) ** 1.0
        r = rng.choice([1.1, 1.4, 1.8, 2.4])
        s += ell(round(x, 1), round(y, 1), r, r, rng.choice([CREAM, SKY, "#ffffff"]), round(rng.uniform(.35, .95) * (1 - .5 * y / h), 2))
    for _ in range(n // 16):   # 십자로 빛나는 별
        x, y, r = rng.uniform(40, w - 40), rng.uniform(20, h * .6), rng.uniform(7, 13)
        s += fill(f"M{x:.0f} {y-r:.0f} Q{x:.0f} {y:.0f} {x+r:.0f} {y:.0f} Q{x:.0f} {y:.0f} {x:.0f} {y+r:.0f} Q{x:.0f} {y:.0f} {x-r:.0f} {y:.0f} Q{x:.0f} {y:.0f} {x:.0f} {y-r:.0f} Z", "#fff", .85)
    return s


def moon(x, y, r, craters):
    s = f'<circle cx="{x}" cy="{y}" r="{r*2.6}" fill="url(#halo)"/><circle cx="{x}" cy="{y}" r="{r}" fill="url(#moon)"/>'
    for cx, cy, cr in craters:
        s += ell(x + cx * r, y + cy * r, cr * r, cr * r * .92, "#cfc9c4", .55) + ell(x + cx * r + cr * r * .12, y + cy * r + cr * r * .14, cr * r * .8, cr * r * .72, "#e2dccf", .6)
    return s


CRATERS = [(-.35, -.28, .2), (.3, .12, .27), (-.18, .45, .14), (.42, -.42, .11), (-.58, .16, .1), (.08, -.58, .08)]
MOON_DEFS = (radial("halo", [(0, SKY, .55), (.4, SKY, .32), (.7, VIOLET, .1), (1, VIOLET, 0)])
             + radial("moon", [(0, "#fffaf0", 1), (.75, CREAM, 1), (1, "#d5dbe6", 1)]))


def ridge(rng, w, base, amp, step, h):
    pts, y = [(0, h), (0, base)], base
    x = 0
    while x < w:
        x += rng.uniform(step * .6, step * 1.4)
        y = base - rng.uniform(0, amp)
        pts.append((min(x, w), y))
    return poly(pts + [(w, h)])


def spire(x, y, w, h):
    """먼 성의 탑"""
    d = poly([(x - w / 2, y), (x - w / 2, y - h * .62), (x - w * .68, y - h * .62), (x, y - h), (x + w * .68, y - h * .62), (x + w / 2, y - h * .62), (x + w / 2, y)])
    return d


def cloud(x, y, w, color, a):
    s = ""
    for k, (dx, dy, r) in enumerate([(-.38, .1, .13), (-.18, -.02, .19), (.06, -.05, .22), (.28, .04, .16), (.44, .12, .09)]):
        s += ell(round(x + dx * w), round(y + dy * w * .4), round(r * w * 1.5), round(r * w * .34), color, a)
    return s


def far():
    rng = random.Random(6)
    w, h = FAR_W, FAR_H
    defs = grad("sky", [(0, NIGHT, 1), (.45, "#152050", 1), (.8, "#2f4384", 1), (1, "#5673b4", 1)]) + MOON_DEFS \
        + grad("mist", [(0, SKY, 0), (1, SKY, .5)])
    b = f'<rect width="{w}" height="{h}" fill="url(#sky)"/>' + stars(rng, w, 430, 230)
    b += moon(1430, 205, 128, CRATERS)
    for x, y, cw, a in [(300, 210, 520, .10), (980, 300, 640, .10), (1660, 270, 560, .13), (2180, 170, 480, .09), (1250, 145, 360, .07)]:
        b += cloud(x, y, cw, SKY, a)
    b += fill(ridge(rng, w, 455, 100, 170, h), "#334a8c")
    castle = "#263872"
    b += fill(ridge(rng, w, 500, 60, 120, h), "#2b3f7c")
    for cx in (620, 1980):
        for dx, tw, th in [(-150, 34, 190), (-95, 46, 260), (-30, 60, 350), (45, 40, 285), (100, 52, 215), (160, 30, 160)]:
            b += fill(spire(cx + dx, 540, tw, th), castle)
            for k in range(3):
                b += fill(f"M{cx+dx-3} {520-k*38} v-12 a3 3 0 0 1 6 0 v12 Z", "#ffdf9a", .75 if (dx + k * 31) % 3 else .2)
        b += fill(poly([(cx - 180, 560), (cx - 180, 470), (cx + 185, 470), (cx + 185, 560)]), castle)
    # 침엽수 숲 윤곽
    x = -20
    pts = [(-20, h)]
    while x < w + 20:
        tw, th = rng.uniform(26, 48), rng.uniform(40, 105)
        pts += [(x, 560), (x + tw / 2, 560 - th), (x + tw, 560)]
        x += tw * .8
    b += fill(poly(pts + [(w + 20, h)]), "#1c2b60")
    b += f'<rect y="400" width="{w}" height="{h-400}" fill="url(#mist)"/>'
    write("bg_far", w, h, defs, b)


def sea():
    rng = random.Random(9)
    w, h = FAR_W, FAR_H
    defs = grad("sky", [(0, "#050b22", 1), (.5, "#0d2a56", 1), (1, "#2c7f97", 1)]) + MOON_DEFS + grad("mist", [(0, "#a6fff2", 0), (1, "#a6fff2", .45)])
    b = f'<rect width="{w}" height="{h}" fill="url(#sky)"/>' + stars(rng, w, 460, 260)
    b += moon(1130, 300, 232, CRATERS)
    for x, y, cw, a in [(420, 330, 620, .12), (1700, 380, 700, .13), (1150, 470, 760, .16), (2200, 250, 480, .08)]:
        b += cloud(x, y, cw, "#9fe8f0", a)
    for cx, k in ((250, 1), (1960, -1)):   # 물에 잠긴 정원의 탑
        for dx, tw, th in [(-90, 30, 150), (-40, 44, 240), (20, 34, 190), (80, 50, 110)]:
            b += fill(spire(cx + dx * k, 600, tw, th), "#12486a")
        b += fill(f"M{cx-190} 600 Q{cx} 520 {cx+190} 600 Z", "#12486a")
    b += f'<rect y="440" width="{w}" height="{h-440}" fill="url(#mist)"/>'
    write("bg_sea", w, h, defs, b)


# --- 중경 소품 ---

ST, ST_L, ST_D = "#3d4f8c", "#6f8fce", "#26336a"


def block(d, clip_shade="", hi=""):
    return cel(d, ST, clip_shade, ST_D, w=0, shade_a=.75) + (line(hi, "#9cc4ee", 4, .7) if hi else "")


def bush(rng, w, h, base, light, flower):
    s = ""
    for k in range(46):
        t = k / 45
        x = (rng.random() - .5) * w * .86
        top = h * (1 - (2 * abs(x) / w) ** 2 * .7)
        y = -rng.uniform(.1, .92) * top
        r = rng.uniform(.10, .17) * w * .8
        s += ell(round(x), round(min(y, -r * .3)), round(r), round(r * .82), base if t < .55 else light, 1 if t < .55 else .55)
    for _ in range(20):
        x = (rng.random() - .5) * w * .8
        y = -rng.uniform(.15, .75) * h * (1 - (2 * abs(x) / w) ** 2 * .7)
        s += ell(round(x), round(y), 5, 5, flower, .9) + ell(round(x) - 1, round(y) - 2, 2, 2, "#fff", .8)
    return s


def tree(rng, x, y, a, length, width, depth):
    if depth == 0 or length < 9:
        return ""
    x2, y2 = x + math.cos(a) * length, y + math.sin(a) * length
    mx, my = (x + x2) / 2 + rng.uniform(-8, 8), (y + y2) / 2
    s = line(f"M{x:.0f} {y:.0f} Q{mx:.0f} {my:.0f} {x2:.0f} {y2:.0f}", "#2b2a5c", round(width, 1))
    s += line(f"M{x-width*.3:.0f} {y:.0f} Q{mx-width*.3:.0f} {my:.0f} {x2-width*.2:.0f} {y2:.0f}", "#6f8fce", round(max(1.2, width * .16), 1), .6)
    for _ in range(2 if depth > 1 else 3):
        s += tree(rng, x2, y2, a + rng.uniform(-.75, .75), length * rng.uniform(.62, .82), width * .64, depth - 1)
    return s


def mid():
    rng = random.Random(13)
    s = Sheet("bg_mid", 1500, 1.0)
    # 아치: 달빛이 드는 무너진 회랑. 원점 = 바닥 가운데
    a = ""
    arch = "M-190 0 L-190 -300 Q-186 -440 0 -478 Q186 -440 190 -300 L190 0 L122 0 L122 -286 Q116 -376 0 -396 Q-116 -376 -122 -286 L-122 0 Z"
    a += block(arch, "M122 0 L122 -286 Q116 -376 0 -396 L0 -430 Q170 -400 170 -280 L170 0 Z M-140 0 L-140 -290 Q-130 -390 0 -412 L0 -396 Q-116 -376 -122 -286 L-122 0 Z",
               "M-188 0 L-188 -300 Q-184 -436 0 -475 Q100 -458 150 -400")
    for y in range(-270, 0, 54):
        a += line(f"M-188 {y} H-124 M124 {y} H188", ST_D, 4, .9)
    for k in range(9):
        t = math.pi * (k + 1) / 10
        a += line(f"M{-math.cos(t)*122:.0f} {-290-math.sin(t)*106:.0f} L{-math.cos(t)*190:.0f} {-300-math.sin(t)*176:.0f}", ST_D, 4, .9)
    a += block("M-214 0 L-214 -30 L-104 -30 L-104 0 Z M104 0 L104 -30 L214 -30 L214 0 Z M-206 -290 L-206 -318 L-108 -318 L-108 -290 Z M108 -290 L108 -318 L206 -318 L206 -290 Z", hi="M-206 -317 H-110 M110 -317 H200 M-214 -29 H-106 M106 -29 H210")
    a += cel("M-26 -492 L26 -492 L18 -390 L-18 -390 Z", "#5570b6", w=0) + ell(0, -444, 13, 13, CREAM, .9)
    for x0, sg in ((-150, 1), (160, -1)):   # 덩굴
        a += line(f"M{x0} -400 Q{x0-30*sg} -300 {x0+6*sg} -220 T{x0-10*sg} -70", "#2f7f78", 7)
        for k in range(15):
            yy = -390 + k * 22
            a += ell(round(x0 + math.sin(k * .8) * 16 * sg - 6 * sg), yy, 13, 8, JADE if k % 3 else VIOLET, .85)
    s.add("arch", (-224, -500, 224, 8), a)
    # 기둥(온전 / 부러짐)
    for name, h in (("pillar", 400), ("pillar_broken", 230)):
        top = f"M-34 0 L-34 {-h} L34 {-h} L34 0 Z" if name == "pillar" else f"M-34 0 L-34 {-h} L-16 {-h+26} L2 {-h-22} L16 {-h+18} L34 {-h+4} L34 0 Z"
        p = block(top, f"M8 0 L8 {-h-30} L40 {-h-30} L40 0 Z", f"M-32 0 L-32 {-h+4}")
        for x in (-18, 0, 18):
            p += line(f"M{x} -30 V{-h+44}", ST_D, 4, .7)
        p += block("M-52 0 L-52 -22 L-42 -40 L42 -40 L52 -22 L52 0 Z", "M10 0 L10 -40 L60 -40 L60 0 Z", "M-50 -22 L-42 -38 H36")
        if name == "pillar":
            p += block(f"M-42 {-h+16} L-58 {-h-16} L-58 {-h-34} L58 {-h-34} L58 {-h-16} L42 {-h+16} Z", f"M10 {-h+20} L10 {-h-36} L60 {-h-36} L60 {-h+20} Z", f"M-56 {-h-32} H52")
        for k in range(8):
            p += ell(-30 + (k * 23) % 56, -46 - k * 17, 12, 8, JADE if k % 3 else VIOLET, .8)
        s.add(name, (-66, -h - 44, 66, 8), p)
    # 분수
    f = block("M-190 0 L-206 -58 L-190 -74 L190 -74 L206 -58 L190 0 Z", "M20 0 L20 -80 L210 -80 L210 0 Z", "M-204 -58 L-190 -72 H180")
    f += ell(0, -72, 184, 17, "#7fd8e8", .85) + ell(-30, -74, 110, 8, "#eafcff", .5)
    f += block("M-26 -70 L-16 -170 L16 -170 L26 -70 Z", "M4 -70 L4 -170 L30 -170 L30 -70 Z")
    f += block("M-104 -186 Q-60 -150 0 -150 Q60 -150 104 -186 Z", "M10 -140 L10 -190 L110 -190 Z", "M-102 -185 Q-60 -152 -8 -150")
    f += ell(0, -186, 104, 11, "#7fd8e8", .9)
    f += block("M-12 -186 L-8 -236 L8 -236 L12 -186 Z") + fill("M-24 -292 Q-34 -244 4 -236 Q36 -234 42 -262 Q14 -244 -4 -262 Q-20 -276 -24 -292 Z", CREAM, .95)
    for x in (-96, -60, 60, 96):   # 물줄기
        f += line(f"M{x*.96:.0f} -184 Q{x*1.18:.0f} -150 {x*1.22:.0f} -78", "#c9f6ff", 6, .75)
    f += line("M-6 -240 Q-46 -262 -58 -192 M8 -240 Q48 -262 60 -192", "#c9f6ff", 5, .7)
    s.add("fountain", (-214, -300, 214, 8), f)
    # 고사목
    rng2 = random.Random(27)
    t = fill("M-34 4 Q-16 -40 -20 -120 L16 -120 Q12 -40 40 4 Z", "#2b2a5c") + tree(rng2, -2, -110, -math.pi / 2 - .1, 105, 30, 6)
    s.add("tree", (-270, -470, 270, 8), t)
    # 덤불, 울타리, 석상, 등불
    s.add("bush", (-150, -150, 150, 8), bush(rng, 270, 118, "#33307a", "#6a55b8", "#d5c2ff"))
    s.add("bush_jade", (-130, -130, 130, 8), bush(rng, 230, 100, "#1d5668", "#2f9488", CREAM))
    fe = line("M-150 -96 H150 M-150 -30 H150", "#4c62a6", 7)
    for x in range(-140, 141, 35):
        fe += line(f"M{x} 0 V-118", "#4c62a6", 7) + fill(f"M{x-9} -116 L{x} -142 L{x+9} -116 Z", "#86a7e0")
    s.add("fence", (-154, -146, 154, 8), fe)
    st = block("M-56 0 L-50 -80 L50 -80 L56 0 Z", "M6 0 L6 -84 L60 -84 L60 0 Z", "M-49 -78 H46")
    st += block("M-36 -80 Q-44 -190 -18 -230 Q-24 -286 8 -290 Q40 -284 32 -230 Q56 -180 40 -80 Z", "M8 -80 Q14 -190 10 -292 L60 -290 L60 -80 Z", "M-34 -84 Q-42 -190 -16 -230 Q-22 -284 6 -288")
    st += block("M-14 -190 Q-70 -180 -66 -250 Q-120 -230 -104 -320 Q-50 -290 -14 -214 Z", hi="M-66 -250 Q-118 -232 -103 -316") + ell(8, -170, 16, 16, "#a6fff2", .85)
    s.add("statue", (-126, -330, 70, 8), st)
    la = line("M0 0 V-190", "#4c62a6", 11) + fill("M-26 0 L-14 -22 L14 -22 L26 0 Z", "#4c62a6") + ell(0, -222, 58, 58, "#ffdf9a", .10) + ell(0, -222, 36, 36, "#ffdf9a", .16)
    la += fill("M-20 -196 L20 -196 L26 -244 L-26 -244 Z", "#ffe7ae") + fill("M-34 -244 L0 -276 L34 -244 Z", "#4c62a6") + line("M0 -196 V-244 M-22 -196 H22", "#4c62a6", 5)
    s.add("lamp", (-60, -284, 60, 8), la)
    # 방 양 끝 문기둥(근경, 원점 = 바닥 안쪽 모서리에서 가운데)
    g = block("M-60 40 L-60 -430 L60 -430 L60 40 Z", "M20 40 L20 -440 L70 -440 L70 40 Z", "M-57 40 V-428")
    for k in range(8):
        g += line(f"M-60 {-380+k*56} H60 M{-10 if k%2 else 24} {-380+k*56} v56", ST_D, 5, .9)
    g += block("M-80 -430 L-80 -462 L80 -462 L80 -430 Z", hi="M-78 -460 H74") + fill("M-40 -462 L0 -530 L40 -462 Z", "#4d63a8") + ell(0, -484, 11, 11, CREAM)
    for k in range(16):
        g += ell(-52 + (k * 37) % 100, 20 - k * 26, 17, 11, JADE if k % 3 else VIOLET, .85)
    s.add("gate_post", (-84, -536, 84, 46), g)
    # 보스방 입구
    d = fill("M-150 0 L-150 -270 Q-140 -380 0 -410 Q140 -380 150 -270 L150 0 Z", "#0a0e24")
    d += block("M-196 0 L-196 -290 Q-190 -430 0 -466 Q190 -430 196 -290 L196 0 L140 0 L140 -270 Q130 -366 0 -390 Q-130 -366 -140 -270 L-140 0 Z",
               "M140 0 L140 -270 Q130 -366 0 -390 L0 -424 Q176 -390 176 -280 L176 0 Z", "M-194 0 L-194 -290 Q-188 -428 0 -463")
    for y in range(-260, 0, 52):
        d += line(f"M-194 {y} H-142 M142 {y} H194", ST_D, 4, .9)
    d += line("M-104 0 V-350 M-52 0 V-378 M0 0 V-388 M52 0 V-378 M104 0 V-350 M-138 -90 H138 M-138 -220 H138", "#53609c", 7)
    d += fill("M-46 -520 Q-52 -456 0 -448 Q54 -456 48 -520 Q34 -484 2 -482 Q-32 -484 -46 -520 Z", "#FFC53D")
    s.add("boss_gate", (-200, -526, 200, 8), d)
    return s


def floor():
    """돌바닥(좌우로 이어지는 무늬). 위 40px는 꽃밭 경계석, 그 아래가 벨트"""
    rng = random.Random(4)
    w, h = FLOOR_W, FLOOR_H
    defs = grad("fl", [(0, "#55669e", 1), (.35, "#414f82", 1), (1, "#262f58", 1)]) + grad("low", [(0, NIGHT, 0), (1, NIGHT, .75)]) \
        + radial("pool", [(0, "#cfeaff", .75), (.6, SKY, .4), (1, SKY, .12)])
    b = f'<rect width="{w}" height="{h}" fill="url(#fl)"/>'
    y, row, th = 40, 0, 21
    while y < h:
        n = [12, 10, 10, 8, 8, 6, 6, 5][min(row, 7)]
        tw = w / n
        off = tw / 2 if row % 2 else 0
        for k in range(-1, n + 1):
            r2 = random.Random(row * 100 + k % n)
            x = k * tw + off
            tone = r2.choice([("#fff", .05), ("#fff", .0), ("#000", .07), ("#8fb0ff", .07), ("#000", .13)])
            j = [r2.uniform(-4, 4) for _ in range(4)]
            d = poly([(x + 3, y + 3 + j[0]), (x + tw - 3, y + 3 + j[1]), (x + tw - 3 + j[2], y + th - 3), (x + 3 + j[3], y + th - 3)])
            b += fill(d, *tone)
            b += line(f"M{x+6:.0f} {y+5+j[0]:.0f} L{x+tw-6:.0f} {y+5+j[1]:.0f}", "#a9c6f5", 2, .30)
            b += line(f"M{x:.0f} {y+2:.0f} V{y+th:.0f}", "#1b2448", 5, .85)
            if r2.random() < .4:   # 금
                cx, cy = x + tw * r2.uniform(.25, .7), y + 4
                b += line(f"M{cx:.0f} {cy:.0f} l{r2.uniform(-14,14):.0f} {th*.35:.0f} l{r2.uniform(8,24):.0f} {th*.2:.0f} l{r2.uniform(-18,6):.0f} {th*.3:.0f}", "#1b2448", 3, .8)
        b += line(f"M0 {y:.0f} H{w}", "#1b2448", 5, .85)
        y += th
        th *= 1.3
        row += 1
    for x, y, rx in [(330, 210, 120), (900, 340, 165), (560, 470, 130)]:   # 달빛이 고인 물웅덩이
        b += ell(x, y, rx, rx * .2, "#1b2448", .7) + f'<ellipse cx="{x}" cy="{y}" rx="{rx-7}" ry="{rx*.2-4}" fill="url(#pool)"/>'
        b += line(f"M{x-rx*.5:.0f} {y-3} h{rx*.6:.0f} M{x-rx*.1:.0f} {y+7} h{rx*.45:.0f}", "#fff", 2.5, .55)
    for _ in range(46):   # 틈새의 풀과 이끼
        x, y = rng.uniform(30, w - 30), rng.uniform(70, h - 90)
        for k in range(4):
            b += line(f"M{x+k*5:.0f} {y:.0f} q{(k-1.5)*3:.0f} -10 {(k-1.5)*6:.0f} {-rng.uniform(12,20):.0f}", JADE, 3, .55)
    # 위쪽 경계석(벨트 시작)과 아래쪽 경계석(벨트 끝)
    b += f'<rect y="24" width="{w}" height="16" fill="#7f97d2"/><rect y="38" width="{w}" height="6" fill="#1b2448"/>'
    b += f'<rect y="{418+8}" width="{w}" height="14" fill="#6b82be"/><rect y="{418+22}" width="{w}" height="26" fill="#2a3566"/>'
    for x in range(0, w, 100):
        b += line(f"M{x+50} 24 V40 M{x} {426} V{466}", "#1b2448", 4)
    b += f'<rect y="466" width="{w}" height="{h-466}" fill="#141c40"/>'
    b += f'<rect y="300" width="{w}" height="{h-300}" fill="url(#low)"/>'
    write("bg_floor", w, h, defs, b)


def garden():
    """근경 꽃밭(좌우로 이어짐): flowers = 바닥 위쪽 경계, front = 화면 맨 아래"""
    rng = random.Random(21)
    s = Sheet("bg_garden", 1240, 1.0)

    def strip(n, hmin, hmax, dark):
        w, out = 1200, ""
        for k in range(n):
            x = k * w / n + rng.uniform(-8, 8)
            hh = rng.uniform(hmin, hmax)
            for ox in (0, -w, w):   # 이음매를 넘는 잎은 반대쪽에도 그린다
                if -60 < x + ox < w + 60:
                    out += line(f"M{x+ox:.0f} 6 Q{x+ox+rng.uniform(-3,3):.0f} {-hh*.6:.0f} {x+ox+((k*37)%26-13):.0f} {-hh:.0f}", ["#1f6f72", "#2b4a86", "#2c8f80", "#33307a"][k % 4] if not dark else ["#0e2a44", "#141d48", "#123a4a"][k % 3], 7 if not dark else 10)
        for k in range(n // 3):
            x, y = (k + .5) * w / (n // 3), -rng.uniform(hmin * .8, hmax)
            c = [VIOLET, "#cbb6ff", CREAM, VIOLET, "#7FB2E5"][k % 5]
            r = rng.uniform(6, 9)
            if 20 < x < w - 20:
                out += "".join(ell(round(x + math.cos(t * 1.257) * r), round(y + math.sin(t * 1.257) * r * .8), r * .8, r * .65, c, 1 if not dark else .5) for t in range(5)) + ell(round(x), round(y), r * .5, r * .45, "#FFE7AE", 1 if not dark else .5)
        return out
    s.add("flowers", (0, -64, 1200, 6), strip(150, 18, 46, False))
    s.add("front", (0, -96, 1200, 6), strip(110, 30, 74, True))
    return s


def build():
    far()
    sea()
    floor()
    return [mid(), garden()]
