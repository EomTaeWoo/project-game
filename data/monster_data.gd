extends RefCounted
## 몬스터 수치(단계 3). 시간은 초, 거리는 픽셀, 속도는 px/s(1920x1080 기준).
## 진행: windup(예고) → strike(타격, 첫 프레임에 판정) → cooldown 동안 다시 접근.
## attack은 player.take_hit()에 넘기는 형식(knockback / hitstun / knockdown / hitstop).

const SPAWN_PORTAL_TIME := 0.7     # 포털에서 솟아오르는 시간
const SPAWN_WALK_MULT := 1.8       # 화면 밖에서 걸어 들어올 때 속도 배율
const SPAWN_WALK_TIME := 2.5       # 이 시간이 지나면 도착하지 못해도 싸움을 시작한다
const SPAWN_INVULN := 0.4          # 등장이 끝난 직후 무적
const DEATH_FADE := 0.45           # 쓰러진 뒤 사라지는 시간

const THINK_INTERVAL := 0.5        # 어느 쪽에 설지 다시 정하는 간격
const ALIGN := 20.0                # 이만큼 깊이가 맞아야 공격을 시작한다(판정 허용치 36보다 좁게)
const QUEUE_GAP := 150.0           # 같은 쪽에 먼저 붙은 몬스터 뒤에서 기다리는 간격
const QUEUE_DEPTH := 58.0          # 기다리는 몬스터가 비켜서는 깊이
const FLANK_DEPTH := 85.0          # 플레이어 반대쪽으로 돌아갈 때 비켜 가는 깊이

const SEPARATE_DEPTH := 54.0       # 서로 이만큼 깊이가 떨어지면 겹친 것으로 보지 않는다
const SEPARATE_RATE := 0.35        # 겹친 거리 중 한 프레임에 밀어내는 비율
const SEPARATE_MAX := 720.0        # 밀려나는 속도 상한

const KINDS := {
	# 근접형: 붙어서 휘두르기
	"melee": {
		"size": Vector2(112.0, 165.0), "fill": Color("9B59B6"), "shadow": Vector2(66.0, 19.0),
		"hp": 150, "super_armor": false, "speed": Vector2(240.0, 175.0),
		"stand": 112.0, "reach": 165.0, "windup": 0.5, "strike": 0.25, "cooldown": Vector2(1.2, 2.2),
		"attack": {"damage": 40, "knockback": 50.0, "hitstun": 0.35, "knockdown": false, "hitstop": 0.03}},
	# 원거리형: keep.x ~ keep.y 거리를 유지하며 같은 라인으로 투사체 발사
	"ranged": {
		"size": Vector2(96.0, 175.0), "fill": Color("6C3483"), "shadow": Vector2(58.0, 17.0),
		"hp": 105, "super_armor": false, "speed": Vector2(210.0, 160.0),
		"keep": Vector2(430.0, 680.0), "reach": 760.0, "windup": 0.6, "strike": 0.3, "cooldown": Vector2(1.8, 2.8),
		"projectile": {"speed": 560.0, "range": 1300.0},
		"attack": {"damage": 30, "knockback": 35.0, "hitstun": 0.3, "knockdown": false, "hitstop": 0.03}},
	# 덩치형: 슈퍼아머. 발밑 붉은 원형 장판 예고(windup) 뒤 내려찍기. windup은 0.8초 이상을 지킨다.
	"heavy": {
		"size": Vector2(210.0, 270.0), "fill": Color("565D6D"), "shadow": Vector2(120.0, 32.0),
		"hp": 480, "super_armor": true, "speed": Vector2(105.0, 85.0),
		"stand": 170.0, "reach": 230.0, "windup": 1.1, "strike": 0.6, "cooldown": Vector2(1.6, 2.4),
		"radius": Vector2(240.0, 85.0), "shake": 10.0,
		"attack": {"damage": 110, "knockback": 140.0, "hitstun": 0.0, "knockdown": true, "hitstop": 0.06}},
}
