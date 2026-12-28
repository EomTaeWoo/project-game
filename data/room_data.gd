extends RefCounted
## 방 구성(단계 3·4). 방마다 waves를 차례로 내보내고, 모두 쓰러뜨리면 GO와 함께 다음 방이 열린다.
## 등장 하나: [종류, 방식, 위치]. 종류는 data/monster_data.gd 또는 data/boss_data.gd의 KINDS 이름.
##   "left" / "right" — 화면 밖에서 걸어 들어온다. 위치는 (화면 끝에서 안쪽으로 들어올 거리, 깊이 Y)
##   "portal"         — 포털에서 솟아오른다. 위치는 (화면 가운데 기준 X, 깊이 Y)

const WAVE_DELAY := 0.8            # 방에 들어온 뒤, 또는 앞 무리를 잡은 뒤 다음 무리까지
const PORTAL_CLEARANCE := 260.0    # 포털은 플레이어에게서 이만큼은 떨어져 열린다
const EXIT_ZONE := 70.0            # 오른쪽 끝에서 이 거리 안에 들어오면 다음 방으로
const FADE_TIME := 0.25            # 방 전환 암전(나갈 때와 들어올 때 각각)
const ENTRY_INVULN := 0.5          # 새 방에 들어온 직후 무적
const ENTRY_X := 260.0

const ROOMS := [
	# 1. 일반
	{"width": 2400.0, "waves": [
		[["melee", "right", Vector2(260, 700)], ["melee", "right", Vector2(180, 860)]],
		[["melee", "portal", Vector2(380, 680)], ["melee", "left", Vector2(200, 900)],
			["ranged", "right", Vector2(200, 780)]],
	]},
	# 2. 일반 + 덩치형
	{"width": 2880.0, "waves": [
		[["melee", "right", Vector2(280, 660)], ["melee", "portal", Vector2(420, 900)],
			["ranged", "right", Vector2(180, 780)]],
		[["heavy", "portal", Vector2(480, 780)], ["melee", "left", Vector2(220, 680)],
			["melee", "right", Vector2(200, 900)]],
	]},
	# 3. 보스방 앞. 일반 무리 둘을 잡으면 네임드가 나온다.
	{"width": 3360.0, "waves": [
		[["melee", "right", Vector2(300, 650)], ["melee", "right", Vector2(200, 780)],
			["melee", "right", Vector2(300, 920)]],
		[["melee", "left", Vector2(220, 700)], ["melee", "portal", Vector2(300, 880)],
			["ranged", "right", Vector2(200, 680)], ["ranged", "right", Vector2(260, 900)]],
		[["named", "portal", Vector2(480, 780)]],
	]},
	# 4. 보스방. 들어오면 등장 컷인 뒤 전투가 시작되고, 보스를 잡으면 클리어 연출로 이어진다.
	{"width": 2400.0, "boss": true, "waves": [
		[["boss", "portal", Vector2(420, 780)]],
	]},
]
