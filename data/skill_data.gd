extends RefCounted
## 스킬 수치(단계 2). 시간은 초, 거리는 픽셀(1920x1080 기준).
## 진행: startup(선딜) → active(발동) → recovery(후딜). 쿨타임과 마나는 선딜 시작 때 적용한다.
## 이동 제한: 모든 스킬은 끝날 때까지 이동 불가. can_turn = true인 스킬만 도중에 방향을 바꿀 수 있다.
## hit은 Combat.COMBO와 같은 형식이고, launch(띄우는 속도)와 gauge(각성 게이지 충전량)를 더 쓴다.

const MP_MAX := 100.0
const MP_REGEN := 7.0             # 초당 자연 회복
const GAUGE_MAX := 100.0
const GAUGE_BASIC_HIT := 4.0      # 기본공격 1타당 각성 게이지

const FLAME := 0
const SHELL := 1
const SHOCK := 2
const CRESCENT := 3
const AWAKENING := 4

const SKILLS := [
	# 1. 화염 방사: 전방 부채꼴 다단히트. 멀수록 깊이 허용치가 넓어진다(depth_near → depth_far).
	{"action": "skill_1", "key": "1", "name": "FLAME", "mp": 20.0, "cooldown": 5.0, "needs_gauge": false,
		"startup": 0.22, "active": 1.2, "recovery": 0.28, "can_turn": true,
		"reach": 470.0, "depth_near": 36.0, "depth_far": 76.0, "interval": 0.12,
		"hit": {"damage": 7, "knockback": 6.0, "hitstun": 0.3, "knockdown": false, "hitstop": 0.03, "gauge": 1.5}},
	# 2. 대형 폭발탄: 느린 투사체 → 원형(바닥 타원) 광역 폭발
	{"action": "skill_2", "key": "2", "name": "BLAST", "mp": 30.0, "cooldown": 8.0, "needs_gauge": false,
		"startup": 0.35, "active": 0.05, "recovery": 0.45, "can_turn": false,
		"speed": 620.0, "range": 1100.0, "radius": Vector2(280.0, 120.0), "shake": 12.0,
		"hit": {"damage": 70, "knockback": 120.0, "hitstun": 0.0, "knockdown": true, "hitstop": 0.06, "gauge": 8.0}},
	# 3. 전기 충격파: 캐릭터 주변 원형(바닥 타원), 띄우기
	{"action": "skill_3", "key": "3", "name": "SHOCK", "mp": 25.0, "cooldown": 7.0, "needs_gauge": false,
		"startup": 0.18, "active": 0.12, "recovery": 0.32, "can_turn": false,
		"radius": Vector2(330.0, 140.0), "shake": 6.0,
		"hit": {"damage": 40, "knockback": 40.0, "hitstun": 0.4, "knockdown": false, "launch": 900.0,
			"hitstop": 0.06, "gauge": 6.0}},
	# 4. 초승달 궤적탄: 같은 라인을 관통, 적마다 한 번씩
	{"action": "skill_4", "key": "4", "name": "CRESCENT", "mp": 20.0, "cooldown": 4.0, "needs_gauge": false,
		"startup": 0.2, "active": 0.05, "recovery": 0.35, "can_turn": false,
		"speed": 1500.0, "range": 1700.0,
		"hit": {"damage": 45, "knockback": 60.0, "hitstun": 0.45, "knockdown": false, "hitstop": 0.03, "gauge": 5.0}},
	# 5. 각성기: startup 동안 암전 컷신, 이어서 화면 안의 모든 적을 타격(넘어진 적 포함)
	{"action": "awakening", "key": "R", "name": "AWAKEN", "mp": 0.0, "cooldown": 10.0, "needs_gauge": true,
		"startup": 1.0, "active": 0.1, "recovery": 0.45, "can_turn": false, "shake": 12.0,
		"hit": {"damage": 240, "knockback": 120.0, "hitstun": 0.0, "knockdown": true, "hits_down": true,
			"hitstop": 0.12, "gauge": 0.0}},
]

const SHAKE_TIME := 0.2           # 화면 흔들림 감쇠 시간
const SHAKE_MAX := 16.0           # 연속 폭발 시 누적 상한(px)
const PARTICLE_BUDGET := 220      # 동시에 살아 있는 파티클 총량 상한

const DIM_ALPHA := 0.7            # 각성기 배경 암전
const DIM_CHARACTERS := 0.6       # 암전 중 캐릭터 밝기(실루엣은 남긴다)
const DIM_IN := 0.15
const DIM_HOLD_AFTER := 0.3       # 폭발 뒤 암전 유지
const DIM_OUT := 0.3              # 복귀 페이드
