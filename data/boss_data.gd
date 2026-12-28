extends RefCounted
## 네임드와 보스 수치(단계 4). 시간은 초, 거리는 픽셀, 속도는 px/s(1920x1080 기준).
## 공통 항목(size, hp, speed, attack ...)은 data/monster_data.gd와 같은 형식이다.
## 진행: 접근 → windup(붉은 장판 예고, warn초) → strike(타격과 빈틈) → cooldown 동안 다시 접근.
## warn은 장판이 뜬 뒤 맞기까지의 시간이고, 어떤 패턴도 WARN_MIN보다 짧으면 안 된다(테스트가 확인한다).

const WARN_MIN := 0.8
const ALIGN := 45.0                # 돌진은 깊이가 이만큼 맞아야 시작한다
const ALIGN_WAIT := 1.5            # 이만큼 기다려도 라인이 안 맞으면 그대로 돌진한다
const FLINCH_TIME := 0.14          # 강한 타격(다운·띄우기 공격)에 움찔하는 시간. 예고·타격 중에는 움찔하지 않는다
const FLINCH_GAP := 2.0            # 움찔은 이 간격에 한 번만(홀딩 불가)
const SLAM_HEIGHT := 260.0         # 내려찍기 때 뛰어오르는 높이

const INTRO_TIME := 2.4            # 보스 등장 컷인
const TRANSITION_TIME := 1.8       # 2단계 전환(무적). 배경은 이 안에 1초 동안 바뀐다
const ARENA_FADE := 1.0

const FINISH_SLOW := 0.25          # 처치 순간의 배속
const FINISH_TIME := 1.6           # 느린 화면이 이어지는 실제 시간
const CLEAR_TIME := 2.8            # MISSION Clear를 보여 주는 시간. 이어서 보상 화면

## 보상 화면의 임시 목록(실제 아이템 시스템은 없다)
const REWARDS := [
	{"name": "MOON SHARD", "amount": "x3", "color": Color("7FE7DC")},
	{"name": "TIDE CORE", "amount": "x1", "color": Color("C58CFF")},
	{"name": "GOLD", "amount": "1,200", "color": Color("FFC53D")},
]

const KINDS := {
	# 네임드: 방 3의 마지막 무리. 돌진 + 잡몹 소환 1회
	"named": {
		"title": "BRIAR WARDEN", "bar": Color("9B59B6"),
		"size": Vector2(170.0, 250.0), "fill": Color("4F6B58"), "shadow": Vector2(105.0, 28.0),
		"hp": 1000, "super_armor": true, "spawn_time": 1.0, "stand": 330.0,
		"summon": {"at": 0.6, "windup": 0.8, "wave": [
			["melee", "portal", Vector2(-420, 690)], ["melee", "portal", Vector2(420, 880)]]},
		"phases": [
			{"speed": Vector2(230.0, 170.0), "cooldown": Vector2(1.3, 2.0), "patterns": {
				"charge": {"warn": 1.0, "strike": 0.9, "length": 950.0, "depth": 62.0, "speed": 1500.0, "shake": 6.0,
					"attack": {"damage": 80, "knockback": 140.0, "hitstun": 0.0, "knockdown": true, "hitstop": 0.06}},
			}},
		]},
	# 보스: 1단계 패턴 3개, 체력 50% 이하에서 2단계(강화 + 광역 장판)
	"boss": {
		"title": "MOONTIDE REGENT", "bar": Color("2EC4B6"),
		"size": Vector2(220.0, 340.0), "fill": Color("34508A"), "shadow": Vector2(140.0, 36.0),
		"hp": 2800, "super_armor": true, "spawn_time": INTRO_TIME, "stand": 240.0,
		"phase2_at": 0.5,
		"phases": [
			{"speed": Vector2(170.0, 130.0), "cooldown": Vector2(1.2, 1.8), "patterns": {
				"slam": {"warn": 1.1, "strike": 0.9, "radius": Vector2(300.0, 108.0), "shake": 12.0,
					"attack": {"damage": 110, "knockback": 140.0, "hitstun": 0.0, "knockdown": true, "hitstop": 0.06}},
				"charge": {"warn": 1.1, "strike": 0.9, "length": 1100.0, "depth": 72.0, "speed": 1500.0, "shake": 6.0,
					"attack": {"damage": 90, "knockback": 140.0, "hitstun": 0.0, "knockdown": true, "hitstop": 0.06}},
				"chain": {"warn": 1.0, "strike": 0.7, "count": 3, "gap": 0.5, "radius": Vector2(190.0, 70.0), "shake": 6.0,
					"attack": {"damage": 60, "knockback": 60.0, "hitstun": 0.35, "knockdown": false, "hitstop": 0.03}},
			}},
			{"speed": Vector2(230.0, 175.0), "cooldown": Vector2(0.7, 1.2), "patterns": {
				"slam": {"warn": 0.9, "strike": 0.8, "radius": Vector2(360.0, 126.0), "shake": 14.0,
					"attack": {"damage": 130, "knockback": 140.0, "hitstun": 0.0, "knockdown": true, "hitstop": 0.06}},
				"charge": {"warn": 0.9, "strike": 0.8, "length": 1450.0, "depth": 88.0, "speed": 1900.0, "shake": 8.0,
					"attack": {"damage": 110, "knockback": 140.0, "hitstun": 0.0, "knockdown": true, "hitstop": 0.06}},
				"chain": {"warn": 0.9, "strike": 0.6, "count": 5, "gap": 0.38, "radius": Vector2(215.0, 80.0), "shake": 6.0,
					"attack": {"damage": 70, "knockback": 60.0, "hitstun": 0.35, "knockdown": false, "hitstop": 0.03}},
				# 바닥 전체가 장판이고 안전지대만 비어 있다. 안전지대는 플레이어에게서 safe_min~safe_max 거리에 둔다.
				"flood": {"warn": 2.6, "strike": 1.2, "safe_radius": Vector2(190.0, 78.0), "safe_min": 260.0, "safe_max": 460.0,
					"shake": 16.0,
					"attack": {"damage": 180, "knockback": 160.0, "hitstun": 0.0, "knockdown": true, "hitstop": 0.12}},
			}},
		]},
}
