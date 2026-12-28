# 달빛 정원 (Moontide Garden)

**▶ 바로 플레이: https://eomtaewoo.github.io/project-game/** (폰·PC 브라우저, 설치 없음)

달빛 아래 물에 잠긴 정원을 지나 보스를 쓰러뜨리는 벨트스크롤 액션 게임이다. 방 3개에서 몬스터를 몰아 잡고,
붉은 장판을 피하며 네임드와 2단계 보스를 상대한다. 한 판은 약 3~5분. Godot 4.3으로 만든 토이 프로젝트다.

| | |
|---|---|
| ![타이틀 화면](docs/images/title.jpg) | ![화염 방사로 몬스터를 공격하는 장면](docs/images/skill.jpg) |
| ![안전지대만 남는 보스의 광역 장판](docs/images/boss.jpg) | ![터치 버튼이 보이는 폰 화면](docs/images/touch.jpg) |

## 조작법

| 동작 | 키보드 | 터치 |
|---|---|---|
| 이동 | 방향키 / WASD | 화면 왼쪽 절반을 누른 채 끌기 |
| 기본 공격(3연타) | Z / J (누르고 있으면 연타) | 공격 버튼 |
| 스킬: 화염, 폭발탄, 충격파, 초승달 | 숫자 1 ~ 4 | 공격 버튼 둘레의 1 ~ 4 |
| 각성기(게이지가 가득 차면) | R | R 버튼 |
| 일시정지 | Esc / P | 오른쪽 위 II 버튼 |
| 소리 끄기 / 켜기 | M | 오른쪽 위 스피커 버튼 |
| 메뉴 | 방향키로 고르고 Enter / Space, 마우스 클릭 | 버튼 터치 |
| 디버그 표시(FPS) | F3 | 오른쪽 위 디버그 버튼 |

- 폰은 가로 화면으로 돌려야 크게 보인다. iOS는 16.4 이상이 필요하다.
- 바닥의 **붉은 장판**은 곧 공격이 떨어진다는 예고다. 다 차오르기 전에 벗어난다. 보스의 광역 장판은 "안전" 원 안으로 들어간다.
- 적의 등 뒤에서 때리거나(백어택) 공격하려는 순간에 때리면(카운터) 더 아프다.
- 난이도는 타이틀에서 고른다. **쉬움**은 적 체력이 85%, 받는 피해가 60%다.

## 실행

Godot **4.3** 표준판으로 `project.godot`을 가져와 F5를 누른다. 명령줄에서는(`godot`은 Godot 4.3 실행 파일):

```sh
godot --headless --path . --import    # 처음 한 번
godot --path .
```

## 웹 빌드와 배포

Godot의 Export Templates 4.3이 설치되어 있어야 한다(편집기의 Editor → Manage Export Templates).

```sh
mkdir -p build/web
godot --headless --path . --export-release "Web" build/web/index.html
python3 tools/web_postprocess.py build/web
python3 -m http.server -d build/web 8000    # http://localhost:8000 에서 확인
```

후처리는 35MB짜리 wasm을 gzip(약 8MB)으로 줄여 브라우저에서 풀어 쓰게 하고, 로딩 화면과 가로 화면 안내를 넣는다.
결과물은 정적 파일이라 어느 호스팅에나 올릴 수 있다.

`main`에 머지하면 [.github/workflows/pages.yml](.github/workflows/pages.yml)이 같은 순서로 빌드해 GitHub Pages에 올린다.
저장소를 새로 만들었다면 Settings → Pages → Source를 **GitHub Actions**로 한 번 바꿔 두어야 한다.

## 테스트와 밸런스 측정

확인 스크립트는 `tests/`에 있고 명령 목록은 [CLAUDE.md](CLAUDE.md)에 있다. 플레이 시간은 사람처럼 늦게 반응하고 실수하는 봇으로 잰다.

```sh
godot --headless --fixed-fps 60 --path . res://tests/stage5_run.tscn    # 터치만으로 한 판
python3 tools/balance.py godot 12                                      # 실력·난이도별 플레이 시간, 피격, 스킬 사용
```

## 그림과 소리 다시 만들기

결과물이 저장소에 들어 있어 플레이하거나 빌드할 때는 필요 없다.

```sh
python3 tools/art/build_sprites.py      # 그림: SVG(assets/sprites/)와 조각 표(data/sprite_parts.gd)
python3 tools/audio/make_audio.py       # 배경음악과 합성 효과음 (numpy, ffmpeg 필요)
godot --headless --path . --import
```

## 크레딧과 라이선스

원작 게임의 그림·음악·명칭을 쓰지 않는다. 아래 외부 에셋 말고는 모두 이 저장소에서 만든 오리지널이다.

| 에셋 | 만든 이 | 라이선스 |
|---|---|---|
| [Galmuri11 Bold](https://github.com/quiple/galmuri) 2.40.3 (제목·HUD) | Copyright (c) 2019-2025 Lee Minseo | [SIL OFL 1.1](assets/fonts/Galmuri-LICENSE.txt) |
| [Pretendard SemiBold](https://github.com/orioncactus/pretendard) 1.3.9 (안내문) | Copyright (c) 2021 Kil Hyung-jin | [SIL OFL 1.1](assets/fonts/Pretendard-LICENSE.txt) |
| 효과음 17종: [Impact](https://kenney.nl/assets/impact-sounds)·[Interface](https://kenney.nl/assets/interface-sounds)·[Sci-fi](https://kenney.nl/assets/sci-fi-sounds) Sounds, [RPG Audio](https://kenney.nl/assets/rpg-audio) | [Kenney](https://kenney.nl) | [CC0 1.0](assets/audio/CC0-1.0.txt) |
| 배경음악 2곡, 나머지 효과음 5종 | 이 저장소에서 합성 | 오리지널 |
| 캐릭터·배경·이펙트 그림 | 이 저장소에서 제작 | 오리지널 |

글꼴은 원본 파일을 고치지 않고 넣었다. 효과음은 겹치고 다듬어 썼으며, 받은 경로와 파일별 출처는
[assets/audio/CREDITS.md](assets/audio/CREDITS.md)에 있다. 엔진은 [Godot Engine](https://godotengine.org)(MIT)이다.
