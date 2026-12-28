#!/usr/bin/env python3
"""효과음과 배경음악을 합성한다(외부 샘플 없음, 오리지널). 결과: assets/audio/{sfx,bgm}/*.ogg
필요: numpy, ffmpeg(libvorbis). 사용법: python3 tools/audio/make_audio.py [sfx|bgm]"""
import pathlib
import subprocess
import sys

import numpy as np

SR = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "audio"
rng = np.random.default_rng(13)


def t(d):
    return np.arange(int(SR * d)) / SR


def noise(d, lo=20.0, hi=20000.0):
    n = int(SR * d)
    f = np.fft.rfft(rng.standard_normal(n))
    hz = np.fft.rfftfreq(n, 1 / SR)
    shape = 1 / (1 + (lo / np.maximum(hz, 1)) ** 4) / (1 + (hz / hi) ** 4)
    x = np.fft.irfft(f * shape, n)
    return x / (np.abs(x).max() + 1e-9)


def sweep(d, f0, f1, curve=6.0):
    """f0에서 f1로 빠르게 떨어지는(또는 오르는) 사인"""
    x = t(d)
    f = f1 + (f0 - f1) * np.exp(-curve * x / d)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def env(d, attack, decay):
    x = t(d)
    return np.minimum(1, x / max(attack, 1e-4)) * np.exp(-np.maximum(0, x - attack) / decay)


def mix(*parts):
    n = max(len(p) + int(at * SR) for at, p in parts)
    out = np.zeros(n)
    for at, p in parts:
        i = int(at * SR)
        out[i:i + len(p)] += p
    return out


def tone(d, f, decay, partials=((1, 1.0),)):
    x = t(d)
    return sum(a * np.sin(2 * np.pi * f * k * x) * np.exp(-x * (1 + .5 * (k - 1)) / decay) for k, a in partials)


BELL = ((1, 1), (2.0, .5), (3.01, .3), (4.2, .2), (5.4, .12))
METAL = ((1, 1), (1.51, .7), (2.33, .6), (3.17, .4), (4.72, .3))


def save(name, x, peak=0.89, quality=4):
    x = np.asarray(x, dtype=float)
    x = x * peak / np.abs(x).max()
    if name.startswith("sfx/"):   # 끝에서 딸깍거리지 않게
        k = min(len(x), int(.01 * SR))
        x[-k:] *= np.linspace(1, 0, k)
    ch = 1 if x.ndim == 1 else 2
    path = OUT / f"{name}.ogg"
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(ch), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)],
                   input=(x * 32767).astype("<i2").tobytes(), check=True)


def sfx():
    thud = lambda d, f0, f1, dec: sweep(d, f0, f1, 9) * env(d, .001, dec)
    save("sfx/swing", noise(.2, 500, 3500) * env(.2, .06, .045) + .4 * noise(.2, 200, 900) * env(.2, .07, .05))
    for i, f in enumerate((190, 170, 210)):   # 타격: 묵직한 저음 + 짧은 금속성
        save(f"sfx/hit_{i+1}", mix((0, 1.1 * thud(.16, f * 1.5, 65, .05)), (0, .8 * noise(.05, 700, 6000) * env(.05, .001, .012)),
                                   (0, .25 * tone(.14, f * 6.1, .03, METAL))))
    save("sfx/hit_heavy", mix((0, 1.5 * thud(.42, 210, 42, .13)), (0, .9 * noise(.2, 200, 4200) * env(.2, .001, .04)),
                              (.004, .3 * tone(.35, 620, .08, METAL))))
    d = 1.35
    x = t(d)
    roar = noise(d, 90, 900) * (.75 + .25 * noise(d, 1, 14)) + .5 * noise(d, 900, 5200) * (.6 + .4 * noise(d, 2, 22))
    save("sfx/flame", roar * np.minimum(1, x / .08) * np.minimum(1, (d - x) / .3))
    save("sfx/launch", mix((0, 1.3 * thud(.5, 260, 48, .12)), (0, .8 * noise(.3, 150, 2400) * env(.3, .002, .07)), (.03, .3 * noise(.45, 1500, 6000) * env(.45, .05, .12))))
    d = 1.3
    save("sfx/explosion", np.tanh(1.8 * mix((0, 1.3 * thud(d, 120, 30, .34)), (0, noise(d, 40, 1100) * env(d, .003, .28)),
                                            (0, .6 * noise(.4, 900, 7000) * env(.4, .001, .06)), (.12, .35 * noise(1.0, 200, 2500) * env(1.0, .05, .22)))))
    d = .75
    x = t(d)
    buzz = np.sign(np.sin(2 * np.pi * 58 * x + 5 * noise(d, 1, 60))) * noise(d, 1200, 9000)
    gate = (rng.random(int(d * 90) + 1) > .35).astype(float).repeat(SR // 90 + 1)[:len(x)]
    save("sfx/shock", mix((0, buzz * gate * env(d, .004, .2)), (0, .7 * thud(.4, 900, 70, .09)), (0, .5 * noise(.08, 2500, 14000) * env(.08, .001, .02))))
    save("sfx/crescent", mix((0, .8 * noise(.5, 900, 6500) * env(.5, .07, .11)), (0, .35 * sweep(.5, 1900, 700, 4) * env(.5, .03, .12)),
                             (.03, .3 * tone(.6, 1318, .16, BELL)), (.07, .22 * tone(.6, 1976, .16, BELL))))
    d = 1.0   # 각성기 기 모으기: 점점 차오르다 뚝 끊겨 폭발과 대비된다
    x = t(d)
    rise = np.sin(2 * np.pi * np.cumsum(110 * 2 ** (x * 2.4)) / SR) + .6 * np.sin(2 * np.pi * np.cumsum(165 * 2 ** (x * 2.4)) / SR)
    save("sfx/charge", (rise * .5 + .5 * noise(d, 600, 5000) * x) * (x / d) ** 1.6 * np.minimum(1, (d - x) / .05))
    d = 2.2
    save("sfx/awaken", np.tanh(2.2 * mix((0, 1.4 * thud(d, 150, 26, .6)), (0, noise(d, 30, 1500) * env(d, .002, .5)), (0, .7 * noise(.6, 1200, 9000) * env(.6, .001, .1)),
                                        (.18, .5 * noise(1.6, 80, 900) * env(1.6, .05, .4)), (.05, .16 * tone(1.8, 523, .6, BELL)))))
    save("sfx/hurt", mix((0, thud(.25, 320, 90, .07)), (0, .6 * noise(.1, 400, 3000) * env(.1, .001, .025)), (.01, .3 * sweep(.22, 700, 300, 3) * env(.22, .005, .06))))
    save("sfx/orb", mix((0, .7 * sweep(.35, 380, 1150, 4) * env(.35, .01, .1)), (.02, .35 * tone(.35, 1568, .09, BELL))))
    save("sfx/slam", np.tanh(1.6 * mix((0, 1.4 * thud(.7, 130, 34, .2)), (0, .9 * noise(.5, 80, 1700) * env(.5, .002, .11)), (.05, .3 * noise(.5, 700, 3500) * env(.5, .02, .12)))))
    d = .9
    save("sfx/tide", mix((0, noise(d, 250, 3200) * env(d, .05, .2)), (0, .7 * thud(.5, 170, 50, .12)), (.05, .4 * noise(.8, 2500, 9000) * env(.8, .1, .2))))
    save("sfx/dash", mix((0, noise(.55, 200, 2600) * env(.55, .1, .13)), (0, .5 * sweep(.5, 90, 260, 3) * env(.5, .08, .14))))
    d = .9
    x = t(d)
    save("sfx/portal", np.sin(2 * np.pi * np.cumsum(140 + 260 * x + 22 * np.sin(2 * np.pi * 9 * x)) / SR) * env(d, .25, .2) + .35 * noise(d, 400, 2200) * env(d, .3, .18))
    d = 1.7   # 보스: 낮은 뿔나팔 같은 울림
    x = t(d)
    horn = sum(np.sin(2 * np.pi * f * k * x * (1 + .004 * np.sin(2 * np.pi * 5 * x))) / k ** 1.1 for f in (55, 82.4, 110.4) for k in range(1, 9))
    save("sfx/roar", np.tanh(.5 * horn) * np.minimum(1, x / .12) * np.minimum(1, (d - x) / .7) + .12 * noise(d, 100, 900) * env(d, .1, .5))
    save("sfx/go", mix((0, tone(.5, 784, .14, BELL)), (.11, tone(.6, 1175, .2, BELL))))
    save("sfx/ui_move", tone(.09, 880, .025, ((1, 1), (2, .3))), .5)
    save("sfx/ui_select", mix((0, tone(.2, 659, .05, BELL)), (.06, tone(.3, 988, .09, BELL))), .7)
    notes = [(0, 523), (.14, 659), (.28, 784), (.42, 1047), (.42, 784), (.42, 659), (.80, 1175), (1.0, 1319), (1.0, 1047), (1.0, 784)]
    save("sfx/clear", mix(*[(a, tone(1.9, f, .55, BELL)) for a, f in notes], *[(a, .5 * tone(1.6, f / 2, .5, ((1, 1), (2, .4)))) for a, f in notes]))
    notes = [(0, 440), (.3, 392), (.6, 349), (.95, 294), (.95, 220), (.95, 147)]
    save("sfx/gameover", mix(*[(a, tone(2.2, f, .6, ((1, 1), (2, .45), (3, .2)))) for a, f in notes]))


# --- 배경음악: 끝과 처음이 이어지게 원형 버퍼에 쓴다 ---

class Loop:
    def __init__(self, bpm, bars):
        self.beat = 60 / bpm
        self.n = int(round(bars * 4 * self.beat * SR))
        self.dry, self.wet = np.zeros((self.n, 2)), np.zeros((self.n, 2))

    def put(self, beat, x, gain=1.0, pan=0.0, wet=.3):
        i = (int(beat * self.beat * SR) + np.arange(len(x))) % self.n
        s = np.stack([x * np.sqrt((1 - pan) / 2), x * np.sqrt((1 + pan) / 2)], 1) * gain
        np.add.at(self.dry, i, s)
        np.add.at(self.wet, i, s * wet)

    def render(self, room=2.6):
        d = min(self.n, int(SR * room * 1.6))
        ir = np.zeros((self.n, 2))
        for c in range(2):
            ir[:d, c] = noise(d / SR + .001, 150, 4500)[:d] * np.exp(-np.arange(d) / SR / (room / 4))
        ir /= np.sqrt((ir ** 2).sum(0))
        out = self.dry + np.stack([np.fft.irfft(np.fft.rfft(self.wet[:, c]) * np.fft.rfft(ir[:, c]), self.n) for c in range(2)], 1)
        return np.tanh(out / np.abs(out).max() * 1.15)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def piano(m, d, v=1.0):
    x, f = t(min(5, d + 2.2)), hz(m)
    s = sum(np.sin(2 * np.pi * f * k * np.sqrt(1 + .0004 * k * k) * x) * np.exp(-x * (.7 + .35 * k) * (f / 330) ** .4) / k ** (1.7 - .4 * v) for k in range(1, 9) if f * k < 9000)
    s *= np.minimum(1, x / .004) * np.where(x < d, 1, np.exp(-(x - d) / .35))
    return s * v


def strings(m, d, bright=1.6, attack=.7):
    x, f = t(d + 1.0), hz(m)
    s = np.zeros(len(x))
    for det in (-.06, .0, .07):
        ph = rng.random() * 6
        for k in range(1, 11):
            if f * k < 7000:
                s += np.sin(2 * np.pi * f * 2 ** (det / 12) * k * x + ph * k) / k ** bright
    return s / 3 * np.minimum(1, x / attack) * np.minimum(1, np.maximum(0, d + 1.0 - x) / 1.0)


def chime(m, v=1.0):
    return tone(2.6, hz(m), .7, BELL) * v


def garden():
    """일반 구간: 잔잔한 피아노와 현, 84 BPM 16마디, A 도리안"""
    L = Loop(84, 16)
    chords = [(45, [57, 60, 64, 71]), (50, [57, 62, 66, 69]), (41, [57, 60, 64, 69]), (43, [59, 62, 67, 69]),
              (45, [57, 60, 64, 71]), (48, [55, 60, 64, 71]), (50, [57, 62, 66, 72]), (40, [56, 59, 64, 71])] * 2
    for bar, (root, notes) in enumerate(chords):
        b = bar * 4
        L.put(b, piano(root - 12 if root > 43 else root, 3.2, .8), .34, -.15)
        for k, n in enumerate([0, 2, 1, 3, 2, 1, 3, 2]):
            L.put(b + k * .5, piano(notes[n] + (12 if k in (3, 6) and bar >= 8 else 0), .5, .5), .19, .25 * (-1) ** k)
        for n in [root] + notes[:3]:
            L.put(b, strings(n, 4 * L.beat), .055, .3 if n % 2 else -.3, .6)
    melody = [(0, 76, 1.5), (1.5, 74, .5), (2, 72, 1), (3, 71, 1), (4, 69, 3), (8, 72, 1), (9, 74, .5), (9.5, 76, 1.5), (11, 79, 1), (12, 74, 3),
              (16, 76, 1.5), (17.5, 79, .5), (18, 81, 1.5), (20, 79, 1), (21, 76, 2), (24, 78, 1.5), (25.5, 76, .5), (26, 74, 2), (28, 71, 3.5)]
    second = [(32, 81, 1.5), (33.5, 79, .5), (34, 76, 2), (36, 78, 1), (37, 74, 2), (40, 76, 1), (41, 72, 1), (42, 69, 1), (43, 72, 1), (44, 71, 3),
              (48, 72, 1), (49, 76, 1), (50, 83, 1.5), (52, 79, 2.5), (56, 81, 1), (57, 78, 1), (58, 74, 1.5), (60, 76, 2), (62, 71, 1.5)]
    for b, m, d in melody + second:
        L.put(b, piano(m, d * L.beat, .9), .42, .08, .5)
        if b >= 32:
            L.put(b, strings(m - 12, d * L.beat, 1.9, .2), .05, -.2, .7)
    for b, m in [(7, 88), (15, 86), (23, 91), (31, 83), (39, 90), (47, 86), (55, 88), (63, 92)]:
        L.put(b, chime(m), .06, .5, 1)
    save("bgm/garden", L.render(), .7, 3)


def boss():
    """보스 구간: 타악기와 현의 반복 음형, 138 BPM 24마디, D 단조"""
    L = Loop(138, 24)
    taiko = lambda v=1.0: (sweep(.5, 170, 48, 10) * env(.5, .001, .16) + .35 * noise(.5, 100, 1200) * env(.5, .001, .03)) * v
    snare = noise(.2, 700, 6500) * env(.2, .001, .05) + .5 * sweep(.2, 260, 160) * env(.2, .001, .04)
    tick = noise(.06, 6000, 15000) * env(.06, .001, .014)
    roots = [38, 38, 34, 36, 38, 38, 41, 33] * 3
    for bar, root in enumerate(roots):
        b, part = bar * 4, bar // 8
        for at, v in [(0, 1), (1.5, .6), (2, .8), (3.25, .5), (3.5, .75)]:
            L.put(b + at, taiko(v), .62, 0, .25)
        for at in (1, 3):
            L.put(b + at, snare, .26, .1, .3)
        for k in range(8 if part == 0 else 16):
            L.put(b + k * (.5 if part == 0 else .25), tick, .10 if k % 2 else .06, .35, .1)
        minor = 4 if root in (34, 41, 36) else 3
        if root == 33:
            minor = 4
        for k, n in enumerate([0, 7, 12, 7, 12 + minor, 12, 7, 12] * 1):   # 현의 짧은 음형
            L.put(b + k * .5, strings(root + 12 + n, .13, 1.15, .012)[:int(.32 * SR)] * np.linspace(1, 0, int(.32 * SR)), .20, -.25 if k % 2 else .25, .25)
        L.put(b, strings(root, 3.8 * L.beat, 1.2, .05), .20, 0, .2)
        for n in (12, 12 + minor, 19):
            L.put(b, strings(root + n + 12, 3.6 * L.beat, 1.35, .12 if part else .5), .045 + .02 * part, .4 if n % 2 else -.4, .5)
    lead = [(0, 74, 1.5), (1.5, 77, .5), (2, 76, 1), (3, 74, 1), (4, 69, 3), (8, 70, 1), (9, 74, 1), (10, 77, 2), (12, 76, 1.5), (13.5, 72, .5), (14, 67, 2),
            (16, 74, 1), (17, 77, 1), (18, 81, 2), (20, 79, 1), (21, 77, 1), (22, 76, 2), (24, 77, 1.5), (25.5, 81, .5), (26, 84, 2), (28, 81, 1), (29, 79, 1), (30, 73, 2)]
    for start, lift, g in ((32, 0, .13), (64, 12, .10)):
        for b, m, d in lead:
            L.put(start + b, strings(m + lift - 12, d * L.beat * .9, 1.05, .04), g, .1, .5)
            if start == 64:
                L.put(start + b, strings(m - 12, d * L.beat * .9, 1.05, .04), .11, -.15, .5)
    for b in (0, 32, 64):
        L.put(b, noise(2.5, 2500, 12000) * env(2.5, .002, .6), .16, .2, .5)
        L.put(b, chime(62), .10, 0, 1)
    save("bgm/boss", L.render(1.8), .7, 3)


if __name__ == "__main__":
    which = sys.argv[1:] or ["sfx", "bgm"]
    if "sfx" in which:
        sfx()
    if "bgm" in which:
        garden()
        boss()
