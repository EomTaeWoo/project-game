# project-game
토이 프로젝트 게임

## 실행

- PC: Godot 4.3 표준판으로 `project.godot`을 가져와 F5. 방향키/WASD 이동, Z/J 공격(누르고 있으면 3연타), 숫자 1~4 스킬, R 각성기(게이지가 차면), Esc/P 일시정지, M 소리 끄기/켜기, F3 디버그 표시.
- 폰(웹): 화면 왼쪽 절반을 눌러 끌면 가상 패드로 이동, 오른쪽 아래 공격 버튼으로 공격, 그 둘레의 1~4·R 버튼으로 스킬과 각성기, 오른쪽 위 II 버튼으로 일시정지, 스피커 버튼으로 소리 끄기, 디버그 버튼으로 디버그 표시. 가로 화면 권장.

## 웹 빌드

```sh
godot --headless --export-release "Web" build/web/index.html
python3 tools/web_postprocess.py build/web
```

후처리는 35MB짜리 wasm을 gzip(약 8MB)으로 줄이고, 브라우저에서 풀어 쓰도록 페이지를 고친다.

## 그림과 소리

원작 게임의 그림·음악을 쓰지 않는다. 아래에 적은 글꼴과 Kenney 효과음 말고는 모두 이 저장소에서 만든 오리지널이다.

- 그림: `tools/art/`의 파이썬 코드가 SVG(`assets/sprites/`)와 조각 표(`data/sprite_parts.gd`)를 만든다.
- 배경음악 2곡과 효과음 5개: `tools/audio/make_audio.py`가 합성한다.
- 나머지 효과음: Kenney의 CC0 효과음을 `tools/audio/build_kenney.py`로 겹치고 다듬었다. 파일별 출처는 [assets/audio/CREDITS.md](assets/audio/CREDITS.md).

```sh
python3 tools/art/build_sprites.py      # 그림 다시 만들기
python3 tools/audio/make_audio.py       # 배경음악과 합성 효과음 다시 만들기 (numpy, ffmpeg 필요)
godot --headless --path . --import
```

## 사용한 외부 에셋

- 한글 글꼴: Galmuri11 Bold — Copyright (c) 2019-2025 Lee Minseo, SIL Open Font License 1.1 (https://github.com/quiple/galmuri, 2.40.3). 라이선스: [assets/fonts/Galmuri-LICENSE.txt](assets/fonts/Galmuri-LICENSE.txt)
- 한글 글꼴: Pretendard SemiBold — Copyright (c) 2021 Kil Hyung-jin, SIL Open Font License 1.1 (https://github.com/orioncactus/pretendard, 1.3.9). 라이선스: [assets/fonts/Pretendard-LICENSE.txt](assets/fonts/Pretendard-LICENSE.txt)
- 효과음: Impact Sounds, Interface Sounds, RPG Audio, Sci-fi Sounds — Kenney (https://kenney.nl), CC0 1.0. 라이선스 전문: [assets/audio/CC0-1.0.txt](assets/audio/CC0-1.0.txt), 받은 경로와 파일별 출처: [assets/audio/CREDITS.md](assets/audio/CREDITS.md)

두 글꼴 모두 원본 파일을 고치지 않고 넣었다.
