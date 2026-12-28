#!/usr/bin/env python3
"""Kenney CC0 효과음을 골라 겹치고 다듬어 assets/audio/sfx/*.ogg로 만든다. 출처는 assets/audio/CREDITS.md.
필요: numpy, ffmpeg(libvorbis), npm 패키지 game-sound-effects 0.2.6(Kenney 팩의 mp3 사본).
사용법: npm pack game-sound-effects@0.2.6 && tar xzf game-sound-effects-0.2.6.tgz
        python3 tools/audio/build_kenney.py package/public/sounds"""
import pathlib
import subprocess
import sys

import numpy as np

SR = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"
IMPACT, SCIFI, RPG, UI = "impact-sounds/", "sci-fi-sounds/", "rpg-audio/", "interface-sounds/"

# 이름: (길이 초, 목표 크기, [(원본, 세기), ...]). 목표 크기는 가장 큰 50ms 구간의 RMS로,
# data/sound_data.gd의 dB 값이 이 크기를 기준으로 맞춰져 있다.
SOUNDS = {
    "swing_1": (.30, 0.22, [(RPG + "drawKnife1", 1)]),
    "swing_2": (.30, 0.22, [(RPG + "drawKnife2", 1)]),
    "swing_3": (.30, 0.22, [(RPG + "knifeSlice2", 1)]),
    "hit_1": (.25, .30, [(IMPACT + "impactPunch_medium_000", 1), (IMPACT + "impactMetal_light_001", .15)]),
    "hit_2": (.25, .30, [(IMPACT + "impactPunch_medium_001", 1), (IMPACT + "impactMetal_light_002", .15)]),
    "hit_3": (.25, .30, [(IMPACT + "impactPunch_medium_003", 1), (IMPACT + "impactMetal_light_004", .15)]),
    "hit_heavy": (.45, 0.42, [(IMPACT + "impactPunch_heavy_001", 1), (IMPACT + "impactPlate_heavy_000", .4)]),
    "flame": (1.35, .26, [(SCIFI + "thrusterFire_004", 1)]),
    "launch": (.6, 0.42, [(IMPACT + "impactPunch_heavy_002", 1), (SCIFI + "explosionCrunch_000", .6)]),
    "explosion_1": (1.3, 0.56, [(SCIFI + "explosionCrunch_001", 1)]),
    "explosion_2": (1.3, 0.56, [(SCIFI + "explosionCrunch_003", 1)]),
    "shock": (.7, 0.29, [(SCIFI + "laserLarge_004", 1), (SCIFI + "laserSmall_001", .7)]),
    "crescent": (.6, 0.28, [(RPG + "knifeSlice", 1), (SCIFI + "forceField_002", .7)]),
    "awaken": (2.0, 0.60, [(SCIFI + "explosionCrunch_003", 1), (SCIFI + "lowFrequency_explosion_000", 1)]),
    "hurt": (.4, 0.36, [(IMPACT + "impactPunch_medium_002", 1), (IMPACT + "impactSoft_heavy_000", .6)]),
    "orb": (.3, 0.32, [(SCIFI + "laserSmall_003", 1)]),
    "slam": (.9, 0.56, [(IMPACT + "impactPlate_heavy_004", 1), (IMPACT + "impactMining_000", .8), (SCIFI + "lowFrequency_explosion_001", 1)]),
    "dash": (.45, 0.30, [(RPG + "cloth3", 1), (RPG + "cloth4", .6)]),
    "portal": (.95, 0.40, [(SCIFI + "forceField_000", 1)]),
    "go": (.54, 0.28, [(UI + "confirmation_002", 1)]),
    "ui_move": (.05, .16, [(UI + "select_002", 1)]),
    "ui_select": (.29, 0.24, [(UI + "confirmation_001", 1)]),
}


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(float)
    start = int(np.argmax(np.abs(x) > .1 * np.abs(x).max()))   # 앞의 조용한 부분을 잘라 입력과 소리가 어긋나지 않게
    return x[max(0, start - 44):]


def loudest(x):
    w = min(len(x), int(.05 * SR))
    return np.sqrt(np.convolve(x ** 2, np.ones(w) / w, "valid").max())


def build(src, length, level, layers):
    out = np.zeros(int(length * SR))
    for name, gain in layers:
        x = load(src / f"{name}.mp3")[:len(out)]
        out[:len(x)] += gain * x
    fade = int(min(.25, length * .4) * SR)
    out[-fade:] *= np.linspace(1, 0, fade)
    for _ in range(4):   # 타격음은 순간 첨두가 높아 살짝 눌러야 목표 크기가 나온다
        out = np.tanh(out * level / loudest(out) / .89) * .89
    return out


def main(src):
    for name, (length, level, layers) in SOUNDS.items():
        x = build(src, length, level, layers)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(OUT / f"{name}.ogg")],
                       input=(x * 32767).astype("<i2").tobytes(), check=True)
        print(f"{name:12} {len(x) / SR:.2f}s 크기 {loudest(x):.2f} 최대 {np.abs(x).max():.2f}")


if __name__ == "__main__":
    main(pathlib.Path(sys.argv[1]))
