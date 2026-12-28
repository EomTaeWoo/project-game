#!/usr/bin/env python3
"""단계 7 밸런스 측정: tests/stage7_balance.tscn을 여러 개 나란히 돌리고 합쳐서 표와 판정을 낸다.

사용법: python3 tools/balance.py <godot 실행 파일> [실력별 판 수=24] [normal|easy|both]
기준(이슈 #15): 보통 난이도·보통 실력으로 깬 판의 중앙값이 한 판 3~5분, 보스전 1~2분. 어긋나면 종료 코드 1.
"""
import json
import os
import pathlib
import statistics as st
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parents[1]
SKILLS = ["화염", "폭발탄", "충격파", "초승달", "각성"]


def job(godot, profile, first, count, difficulty):
    out = subprocess.run([godot, "--headless", "--fixed-fps", "60", "--path", str(ROOT), "res://tests/stage7_balance.tscn",
                          "--", profile, str(first), str(count), difficulty], capture_output=True, text=True, timeout=1200)
    runs = [json.loads(l[4:]) for l in out.stdout.splitlines() if l.startswith("RUN ")]
    if len(runs) != count or "SCRIPT ERROR" in out.stderr:
        raise RuntimeError(out.stdout + out.stderr)
    return difficulty, profile, runs


def main():
    godot = sys.argv[1] if len(sys.argv) > 1 else "godot"
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 24
    which = sys.argv[3] if len(sys.argv) > 3 else "both"
    chunk = max(1, min(6, n // 2))
    jobs = [(d, p, s, min(chunk, n + 1 - s)) for d in (["normal", "easy"] if which == "both" else [which])
            for p in ["초보", "보통", "능숙"] for s in range(1, n + 1, chunk)]
    runs = {}
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        for d, p, r in pool.map(lambda j: job(godot, j[1], j[2], j[3], j[0]), jobs):
            runs.setdefault((d, p), []).extend(r)
    ok = True
    mean = lambda rows: "/".join("%.1f" % st.mean(c) for c in zip(*rows))
    for (d, p), rs in runs.items():
        won = [r for r in rs if r["clear"]]
        print(f"[{d}] {p}: 클리어 {len(won)}/{len(rs)}, 쓰러진 방 {sorted(r['died_in'] for r in rs if not r['clear'])}")
        if not won:
            ok = ok and (d, p) != ("normal", "보통")
            continue
        times = sorted(r["time"] for r in won)
        boss = sorted(r["room"][3] for r in won)
        print(f"   깬 판 시간 중앙값 {st.median(times):.0f}초 ({times[0]:.0f}~{times[-1]:.0f}), 방별 평균 {mean([r['room'] for r in won])}초, "
              f"보스전 중앙값 {st.median(boss):.0f}초 ({boss[0]:.0f}~{boss[-1]:.0f})")
        print(f"   방별 맞은 횟수 {mean([r['hits'] for r in won])}, 방별 받은 피해 {mean([r['hurt'] for r in won])}, 남은 체력 평균 {st.mean(r['hp'] for r in won):.0f}")
        print("   분당 스킬", ", ".join("%s %.1f" % (SKILLS[i], st.mean(r["skills"][i] * 60 / r["time"] for r in won)) for i in range(5)))
        if (d, p) == ("normal", "보통"):
            good = 180 <= st.median(times) <= 300 and 60 <= st.median(boss) <= 120
            ok = ok and good
            print("PASS" if good else "FAIL", "보통 난이도 한 판 3~5분, 보스전 1~2분 (중앙값)")
    print("RESULT", "ALL PASS" if ok else "FAILED")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
