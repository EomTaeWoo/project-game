extends RefCounted
## 전투 수치(단계 1). 시간은 초, 거리는 픽셀(1920x1080 기준).
## 타격감 수치는 docs/03-art-and-graphics-guide.md 6절을 따른다.

const Skill := preload("res://data/skill_data.gd")

const DEPTH_TOLERANCE := 36.0     # 같은 라인으로 보는 깊이(Y) 허용 오차
const CRIT_CHANCE := 0.12
const CRIT_MULT := 1.5
const COUNTER_MULT := 1.25        # 적 공격 모션 중 타격
const BACK_ATTACK_MULT := 1.2     # 적 등 뒤에서 타격
const COMBO_RESET := 2.0          # 이 시간 동안 못 때리면 콤보 초기화
const INPUT_BUFFER := 0.2         # 다음 타격 입력을 미리 받아 두는 시간

const HIT_FLASH := 0.08           # 피격 플래시(흰색) 80ms
const KNOCKBACK_SPEED := 900.0    # 넉백 이동 속도(px/s)
const LAUNCH_SPEED := 520.0       # 다운 타격 시 떠오르는 속도
const GRAVITY := 2400.0
const JUGGLE_SPEED := 260.0       # 떠 있는 적을 다시 맞혔을 때 살짝 튀어 오르는 속도
const DOWN_TIME := 0.8            # 넘어져 있는 시간
const GETUP_TIME := 0.4           # 일어나는 시간(무적)

## 기본공격 3연타. startup → active(판정) → total(후딜 포함 끝).
const COMBO := [
	{"startup": 0.06, "active": 0.08, "total": 0.26, "reach": 150.0, "damage": 10,
		"knockback": 40.0, "hitstun": 0.35, "knockdown": false, "hitstop": 0.03, "lunge": 14.0,
		"gauge": Skill.GAUGE_BASIC_HIT},
	{"startup": 0.07, "active": 0.08, "total": 0.28, "reach": 160.0, "damage": 12,
		"knockback": 40.0, "hitstun": 0.35, "knockdown": false, "hitstop": 0.03, "lunge": 14.0,
		"gauge": Skill.GAUGE_BASIC_HIT},
	{"startup": 0.12, "active": 0.10, "total": 0.46, "reach": 200.0, "damage": 22,
		"knockback": 120.0, "hitstun": 0.0, "knockdown": true, "hitstop": 0.06, "lunge": 24.0,
		"gauge": Skill.GAUGE_BASIC_HIT},
]

## 플레이어 체력과 피격(단계 3)
const PLAYER_HP := 500
const PLAYER_HIT_INVULN := 0.8     # 맞은 순간부터의 무적(경직 0.35초보다 길어 연속 피격이 없다)
const PLAYER_DOWN_TIME := 0.6
const PLAYER_GETUP_TIME := 0.35
const PLAYER_GETUP_INVULN := 0.8   # 다 일어난 뒤의 무적
const PLAYER_REVIVE_TIME := 1.6    # 체력이 다했을 때 누워 있는 시간(게임오버 화면은 단계 5)
const PLAYER_REVIVE_INVULN := 2.0

## Counter 확인용 더미의 공격 모션
const DUMMY_ATTACK_INTERVAL := 2.4
const DUMMY_WINDUP := 0.6
const DUMMY_STRIKE := 0.25
