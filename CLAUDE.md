# project-game — 작업 지침

던전앤파이터류 벨트스크롤 액션 토이 프로젝트. 엔진은 Godot 4.x(GDScript), 해상도 1920x1080.

## 먼저 읽을 문서

1. `docs/01-video-analysis.md` — 참고 영상 분석과 가져올/버릴 요소
2. `docs/02-development-plan.md` — 단계별 개발 계획과 단계별 완료 기준
3. `docs/03-art-and-graphics-guide.md` — 아트 디렉션, 색상, 스프라이트/VFX 규격, 타격감 수치

## 작업 규칙

- 한 번에 한 단계만 진행한다. 단계 시작 전 해당 절을 읽고, 완료 기준을 체크리스트로 확인한다.
- 범위를 임의로 넓히지 않는다. 계획 변경이 필요하면 `docs/02-development-plan.md`를 먼저 수정하고 이유를 남긴다.
- 각 단계 완료 시 실행해 동작을 확인하고, 변경 파일과 테스트 결과를 요약한 뒤 커밋한다.
- 기존 코드 검증과 오류 수정은 `/code-review --fix` 실행 후 `/verify`로 확인한다.
- 새 기능 개발은 `/feature-dev` 흐름(탐색 → 설계 → 구현 → 리뷰)을 따른다.

## 반드시 지킬 것

- 원작 게임(던전앤파이터 등)의 에셋, 캐릭터, 명칭, 음악, UI를 복제하지 않는다.
  모든 리소스는 오리지널 제작 또는 라이선스가 확인된 것만 사용하고, 출처를 기록한다.
- 붉은색 장판은 위험 예고 전용이다. 화염 이펙트에 같은 빨강을 쓰지 않는다.
- 레이어 순서: 장판 < 그림자 < 캐릭터(Y-sort) < 이펙트 < 데미지 숫자 < HUD.
- 이펙트가 커도 캐릭터 실루엣과 장판이 항상 보여야 한다.

## 폴더 구조

- `scenes/` — Godot 씬
- `scripts/` — GDScript
- `assets/sprites/`, `assets/vfx/`, `assets/audio/` — 리소스 (출처 기록 포함)
- `data/` — 몬스터/스킬 수치 데이터
- `docs/` — 분석·계획·가이드 문서

## 진행 상황 (2026-12-28 기준)

| 단계 | 이슈 | 상태 |
|---|---|---|
| 0 프로젝트 뼈대(벨트 이동·Y정렬·카메라·디버그·터치 패드·웹 빌드) | #1 | PR #2 머지 완료 |
| 1 전투 코어(3연타·피격·데미지 숫자·콤보·Counter/Back Attack·터치 ATK) | #3 | PR #4 머지 완료 |
| 2 스킬과 이펙트(스킬 4개·각성기·쿨타임/마나/게이지·터치 스킬 버튼) | #5 | PR #6 머지 완료 |
| 3 몬스터와 방 진행(몬스터 3종 AI·플레이어 피격·방 3개·GO) | #7 | PR #8 머지 완료 |
| 4 보스전(네임드·보스 2단계·체력바·달빛 바다·MISSION Clear·보상 화면) | #9 | PR #10 머지 완료 |
| 5 HUD와 게임 흐름(체력·마나·게이지 바·스킬 아이콘·타이틀·일시정지·게임오버·다시 하기) | #11 | PR #12 머지 완료 |
| 6 그래픽 마감(SVG 조각 그림·패럴랙스 배경·이펙트·한글 글꼴·소리) | #13 | PR #14 머지 완료 |
| 7 밸런스와 배포(수치 조정·난이도·GitHub Pages·README·Kenney 효과음) | #15 | 구현 완료, 머지 대기 |

계획한 단계는 7이 마지막이다. 새 작업은 이슈가 없으면 사용자에게 만들지 먼저 묻는다.

## 작업 방식

- 이슈 하나 = 브랜치 하나 = PR 하나. 브랜치 이름은 `feature/stage<N>-<짧은-이름>` (예: `feature/stage2-skills`).
- main에 직접 푸시하지 않는다. PR은 사용자가 열어 달라고 할 때 연다. 머지는 항상 사용자가 한다.
- 커밋 메시지는 한국어로, 첫 줄에 `단계 N: 요약 (#이슈)` 형식.
- 이슈의 완료 기준마다 `tests/`에 헤드리스 확인 스크립트를 만들거나 늘리고, 결과를 PR 설명에 적는다.
- 화면에 보이는 변경은 스크린샷으로도 확인한다(아래 명령).
- 웹 빌드는 단계가 끝날 때마다 다시 만들어 폰에서 확인할 수 있게 한다.

## 확정된 키 배치

| 동작 | 키보드 | 터치 | 단계 |
|---|---|---|---|
| 이동 | 방향키 / WASD | 화면 왼쪽 절반 가상 패드 | 0 |
| 기본 공격 | Z / J (누르고 있으면 연타) | 오른쪽 아래 공격 버튼 | 1 |
| 스킬 1~4 | 숫자 1~4 | ATK 주변 버튼 | 2 |
| 각성기 | R | 스킬 버튼 위 R 버튼 | 2 |
| 일시정지 | Esc / P | 오른쪽 위 II 버튼 | 5 |
| 소리 끄기 / 켜기 | M | 오른쪽 위 스피커 버튼, 일시정지 메뉴 | 6 |
| 메뉴 고르기 / 누르기 | 방향키·WASD / Enter·Space (마우스도 됨) | 버튼 터치 | 5 |
| 점프 / 대시 | Space / Shift | 미정 | 이후 |
| 디버그 표시 | F3 | 오른쪽 위 디버그 버튼 | 0 |

입력 액션은 `scripts/game_input.gd`(autoload `GameInput`)에서 코드로 등록한다. `project.godot`의 InputMap은 쓰지 않는다.

## 실행 · 테스트 · 빌드 (Godot 4.3 표준판)

`godot`은 Godot 4.3 실행 파일 경로로 바꿔 쓴다.

```sh
# 게임 실행
godot --path . scenes/game.tscn

# 헤드리스 확인 스크립트 (값을 출력하고 스스로 종료)
godot --headless --path . res://tests/stage0_move.tscn     # 이동·경계·카메라·Y정렬
godot --headless --path . res://tests/stage0_touch.tscn    # 터치 패드·DEBUG 버튼
godot --headless --path . res://tests/stage1_combat.tscn   # 3연타 다운·기상·콤보 리셋·깊이 판정·Back/Counter·터치 ATK
godot --headless --path . res://tests/stage1_tap.tscn      # 한 번 탭 = 한 번 타격
godot --headless --fixed-fps 60 --path . res://tests/stage2_skills.tscn   # 스킬 5개·쿨타임·마나·각성기·터치 버튼
godot --headless --fixed-fps 60 --path . res://tests/stage3_monsters.tscn # 등장·몬스터 3종·슈퍼아머·장판·플레이어 피격·겹침
godot --headless --fixed-fps 60 --path . res://tests/stage3_rooms.tscn    # 봇이 실제 입력으로 방 3개 클리어
godot --headless --fixed-fps 60 --path . res://tests/stage4_boss.tscn     # 체력바·패턴별 예고 시간과 장판 안팎·2단계·클리어 연출
godot --headless --fixed-fps 60 --path . res://tests/stage4_run.tscn      # 봇이 보스를 잡고 보상 화면까지 (시드 3개)
godot --headless --fixed-fps 60 --path . res://tests/stage5_flow.tscn     # 메뉴·일시정지·게임오버·재시작 때 상태 초기화
godot --headless --fixed-fps 60 --path . res://tests/stage5_run.tscn      # 터치만으로 타이틀 → 보스 → 다시 하기, HUD 값 매 프레임 비교
godot --headless --fixed-fps 60 --path . res://tests/stage6_finish.tscn   # 패럴랙스 속도·한글·소리와 배경음악 전환·음소거
godot --headless --fixed-fps 60 --path . res://tests/stage7_difficulty.tscn  # 난이도 고르기·배율·재시작 때 유지
python3 tools/balance.py godot 12     # 한 판 3~5분·보스전 1~2분 판정. 수치를 바꾸면 다시 잰다(4코어에서 2~4분)

# 스크린샷 (리눅스는 xvfb 필요, /tmp/st1_*.png로 저장)
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1920x1080 res://tests/stage1_screenshots.tscn
xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 --resolution 1920x1080 res://tests/stage2_screenshots.tscn   # /tmp/st2_*.png
xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 --resolution 1920x1080 res://tests/stage3_screenshots.tscn   # /tmp/st3_*.png
xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 --resolution 1920x1080 res://tests/stage4_screenshots.tscn   # /tmp/st4_*.png
xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 --resolution 1920x1080 res://tests/stage5_screenshots.tscn   # /tmp/st5_*.png
xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 --resolution 1920x1080 res://tests/stage6_screenshots.tscn   # /tmp/st6_*.png, 실루엣 겹침·그리기 횟수도 잰다

# 그림·소리 다시 만들기 (결과물은 저장소에 들어 있다)
python3 tools/art/build_sprites.py && python3 tools/audio/make_audio.py && godot --headless --path . --import

# 웹 빌드 (nothreads 템플릿, export_presets.cfg의 "Web" 프리셋)
godot --headless --path . --export-release "Web" build/web/index.html
python3 tools/web_postprocess.py build/web
```

- `tests/`는 웹 빌드에서 빠진다(`exclude_filter="tests/*"`).
- 단계 2~7 테스트는 PASS/FAIL과 종료 코드로 판정한다. 단계 0·1 테스트는 판정 없이 값을 출력한다. 각 줄 옆 기대값(예: `should drop`)과 비교한다.
- 웹 빌드는 wasm(35MB)을 gzip으로 줄이고 페이지가 `DecompressionStream`으로 풀어 쓴다. 정적 호스팅 아무 곳에나 `build/web`을 올리면 된다.
- 배포: main에 머지되면 `.github/workflows/pages.yml`이 https://eomtaewoo.github.io/project-game/ 에 올린다. PR에서는 빌드만 한다.
- `docs/`에는 `.gdignore`가 있어 Godot이 가져오지 않는다. README 그림은 `docs/images/`에 둔다.

## 코드 구조와 관례

- `scenes/game.tscn` — 실행 씬(`scripts/game.gd`). 타이틀·메뉴(`Menu`, CanvasLayer 8, `scripts/menu_screen.gd`)를 갖고, 판마다 `main.tscn`을 새로 만들고 지운다. 다시 시작할 때 상태를 하나씩 되돌리는 코드를 만들지 않는다. 판 밖에 남는 것(배속·일시정지·누르고 있던 터치·static 값)만 직접 푼다.
- `scenes/main.tscn` — 한 판. 테스트는 대부분 이 씬을 바로 연다. `World`(Y-sort: 플레이어·몬스터), `Rooms`(방 진행), `Hazards`(z -5, 장판), `Effects`(z 10), `DamageNumbers`(z 20), `Camera2D`, `Transition`(CanvasLayer 3, 방 전환 암전), `HUD`(CanvasLayer 4, 체력·마나·게이지·스킬 아이콘 `Status`(`scripts/hud.gd`)·콤보 카운터·GO 표시·보스 체력바), `TouchControls`(CanvasLayer 5), `Result`(CanvasLayer 6, MISSION Clear·보상 화면), `DebugLayer`(CanvasLayer 10).
- z_index: 배경 -10, 그림자 -1, 캐릭터 0, 이펙트 10, 데미지 숫자 20. 장판 -5, 폭발의 넓은 빛 -6, 각성기 암전 -8, 달빛 바다(보스 2단계) -9, 안개·반딧불 -7.
- `scripts/player.gd` — 상태 `free` / `attack` / `skill` / `hitstun` / `knockdown` / `down` / `getup` / `dead`. 체력이 다하면 `died`를 보내고 일어나지 않는다. `take_hit(dir, attack)`이 피격 진입점(무적이면 false). 공격 입력은 직접 엣지 검출 + 0.2초 버퍼(`is_action_just_pressed`는 터치에서 두 번 잡혀서 쓰지 않음). 판정은 `_resolve_hits()`.
- `scripts/player_skills.gd` — 플레이어의 자식 `Skills`. 스킬 입력·쿨타임·마나·게이지와 발동. 수치는 `data/skill_data.gd`.
- `scripts/hit_resolver.gd` — 기본공격과 스킬이 함께 쓰는 타격 처리(Counter/Back Attack/크리티컬/콤보/게이지)와 범위 도우미.
- `scripts/player_body.gd` — 플레이어 그리기. `attack_step`, `attack_time`으로 모션을 정한다.
- `scripts/rig.gd` — SVG 조각을 관절마다 돌려 그리는 도우미. 조각 표 `data/sprite_parts.gd`는 `tools/art/build_sprites.py`가 만들므로 직접 고치지 않는다. 캐릭터 시트의 `.import`는 `svg/scale=2.0`이어야 한다. 물그림자(`Rig.reflection`)와 피격 플래시 재질도 여기 있다.
- `scripts/background.gd` — 원경 0.2 / 중경 0.5 / 근경 1.0 레이어. 방이 바뀔 때만 `redraw()`하고 평소에는 위치만 옮긴다. `scripts/ambience.gd`(z -7)는 안개·반딧불·꽃잎.
- `scripts/sound.gd` — autoload `Sound`. `play("이름")` / `hit()` / `music("garden" | "boss" | "")` / `muted`. 표는 `data/sound_data.gd`, 출처는 `assets/audio/CREDITS.md`. 효과음 대부분은 Kenney CC0 소리를 `tools/audio/build_kenney.py`로 다듬은 것이다(원본은 저장소에 없고 받는 법은 파일 머리말에 있다).
- `scripts/ui_text.gd` — `draw()`는 Galmuri11 Bold(크기는 12의 배수로 맞춤), `body()`는 긴 문장용 Pretendard. 화면 문구는 한글로 쓴다.
- `scripts/enemy.gd` — 적 공통(그룹 `enemies`). 몬스터와 더미가 상속해 `_act` / `_die` / `_draw_body`만 채운다. `super_armor`면 플래시만. 상태 idle / hitstun / airborne(띄우기, 추가타 가능) / knockdown / down / getup / windup / strike. `take_hit(damage, dir, attack, crit, tags)`가 피격 진입점. 보스도 이 인터페이스를 쓴다.
- `scripts/monster.gd` — 몬스터 3종 AI·등장·서로 밀어내기(그룹 `monsters`). 수치 `data/monster_data.gd`, 그림 `scripts/monster_art.gd`.
- `scripts/boss.gd` — 네임드·보스(`monster.gd` 상속). `start_pattern(이름)`으로 slam / charge / chain / flood를 시작하고 장판은 `_zones`로 관리한다. 수치 `data/boss_data.gd`, 그림 `scripts/boss_art.gd`(컷인 `boss_cutin.gd`와 함께 씀). 새 패턴의 예고(`warn`)는 0.8초 이상.
- `data/difficulty_data.gd` — 난이도 배율(적 체력, 받는 피해). `monster.gd`의 `_ready()`와 `player.gd`의 `take_hit()`에서만 곱한다. 고른 값은 static이라 판이 바뀌어도 남는다.
- `scripts/hazard_zone.gd` — 붉은 장판(타원 / 직사각형 / 안전지대가 있는 광역). 판정은 그림과 같은 `contains()`로 한다.
- `scripts/room_flow.gd` — 무리 등장 → 전멸 → GO → 다음 방. 보스방은 intro → fight → finish(느린 화면) → clear → reward. 체력이 다하면 gameover. 끝나면 `ended("result" / "gameover")`를 보낸다. 구성은 `data/room_data.gd`. 방 폭은 `Room.width`이고 `main.gd`의 `set_room_width()`로만 바꾼다.
- `scripts/skill_icon.gd` — 스킬 아이콘과 쿨타임 오버레이·글자. HUD와 터치 버튼이 함께 쓴다. 터치 버튼이 보이면 HUD의 아이콘 줄은 숨는다.
- `tests/training_room.tscn` — 더미 3개를 둔 훈련장(방 진행 꺼짐). 단계 0~2 테스트가 쓴다.
- `scripts/fx.gd` — 데미지 숫자·콜아웃·타격 불꽃·폭발·파티클(총량 상한)·화면 흔들림 헬퍼(정적 함수).
- `data/combat_data.gd` — 전투 수치(콤보 프레임, 사거리, 데미지, 넉백, 히트스톱, 깊이 허용치 등). 수치는 코드에 박지 말고 여기에 둔다. 스킬 수치도 `data/`에 같은 방식으로 둔다.
- 히트스톱은 공격자·피격자 각자 멈춘다(전역 `Engine.time_scale`을 쓰지 않음. 보스 처치 슬로모션만 예외).
- 가산 블렌딩은 `Fx.additive()`, 번지는 빛은 `Fx.dot()`을 쓴다(재질과 텍스처를 함께 써야 그리기가 묶인다).
- 들여쓰기는 탭, 타입 힌트를 붙인다(`var x: float`, `:=`).
