# 소리 출처

| 파일 | 만든 방법 | 라이선스 |
|---|---|---|
| `bgm/garden.ogg` | 타이틀·일반 방·보상 화면 (84 BPM, 46초 반복). `tools/audio/make_audio.py`로 합성 | 이 저장소의 오리지널 |
| `bgm/boss.ogg` | 보스방 (138 BPM, 42초 반복). 같은 도구로 합성 | 이 저장소의 오리지널 |
| `sfx/` charge, tide, roar, clear, gameover | 같은 도구로 합성(Kenney 팩에 맞는 소리가 없는 것) | 이 저장소의 오리지널 |
| `sfx/` 나머지 | Kenney 효과음을 겹치고 다듬음(아래 표). `tools/audio/build_kenney.py` | CC0 1.0 |

## Kenney 효과음 (CC0 1.0)

제작: Kenney (https://kenney.nl). 전문은 [CC0-1.0.txt](CC0-1.0.txt). 표기 의무는 없지만 출처로 남긴다. Kenney 로고는 쓰지 않는다.

| 팩 | 쓰인 파일 |
|---|---|
| [Impact Sounds](https://kenney.nl/assets/impact-sounds) | hit_1~3, hit_heavy, launch, hurt, slam |
| [Sci-fi Sounds](https://kenney.nl/assets/sci-fi-sounds) | flame, launch, explosion_1~2, shock, crescent, awaken, orb, slam, portal |
| [RPG Audio](https://kenney.nl/assets/rpg-audio) | swing_1~3, crescent, dash |
| [Interface Sounds](https://kenney.nl/assets/interface-sounds) | go, ui_move, ui_select |

원본 파일별 조합은 `tools/audio/build_kenney.py`의 표에 있다.

받은 경로: kenney.nl이 자동 다운로드를 거부해서, 같은 팩을 mp3로 담아 배포하는 npm 패키지
[game-sound-effects](https://www.npmjs.com/package/game-sound-effects) 0.2.6에서 받았다(README에 Kenney 제작, CC0 1.0로 적혀 있다).
이 사본에는 팩에 들어 있는 `License.txt`가 없어 CC0 1.0 전문을 대신 넣었다. 원본 팩을 구하면 `License.txt`도 여기에 넣는다.
