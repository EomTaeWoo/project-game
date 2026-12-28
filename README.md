# project-game
토이 프로젝트 게임

## 실행

- PC: Godot 4.3 표준판으로 `project.godot`을 가져와 F5. 방향키/WASD 이동, Z/J 공격(누르고 있으면 3연타), 숫자 1~4 스킬, R 각성기(게이지가 차면), Esc/P 일시정지, F3 디버그 표시.
- 폰(웹): 화면 왼쪽 절반을 눌러 끌면 가상 패드로 이동, 오른쪽 아래 ATK 버튼으로 공격, 그 둘레의 1~4·R 버튼으로 스킬과 각성기, 오른쪽 위 II 버튼으로 일시정지, DEBUG 버튼으로 디버그 표시. 가로 화면 권장.

## 웹 빌드

```sh
godot --headless --export-release "Web" build/web/index.html
python3 tools/web_postprocess.py build/web
```

후처리는 35MB짜리 wasm을 gzip(약 8MB)으로 줄이고, 브라우저에서 풀어 쓰도록 페이지를 고친다.
