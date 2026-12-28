extends "res://tests/bot.gd"
## 밸런스 측정용 봇: 사람처럼 늦게 알아채고, 가끔 놓치고, 쿨타임이 돌면 알맞은 거리에서 스킬을 쓴다. 체력은 채워 주지 않는다.
## react: 장판을 알아채는 데 걸리는 시간, miss: 장판을 끝까지 못 피하는 비율, sidestep: 근접·투사체 예고를 보고 비켜서는 비율,
## think: 스킬을 한 번 쓰고 다음을 고를 때까지의 시간, idle: 무리를 잡은 뒤나 GO가 뜬 뒤 머뭇거리는 시간,
## rest: 적을 때리는 도중 손을 놓는 시간의 비율.
const Skill := preload("res://data/skill_data.gd")
const PROFILES := {
	"능숙": {"react": 0.3, "miss": 0.05, "sidestep": 0.5, "think": 0.5, "idle": 0.5, "rest": 0.05},
	"보통": {"react": 0.45, "miss": 0.2, "sidestep": 0.25, "think": 1.2, "idle": 1.0, "rest": 0.2},
	"초보": {"react": 0.6, "miss": 0.4, "sidestep": 0.1, "think": 2.5, "idle": 1.8, "rest": 0.35},
}

var o: Dictionary
var rng := RandomNumberGenerator.new()
var now := 0.0
var _seen := {}          # 장판·예고 → {since, ignore}
var _skill_at := 0.0
var _held := ""          # 지금 누르고 있는 스킬
var _resting := false
var _rest_until := 0.0


func _init(main_node: Node, profile: String, s: int) -> void:
	super(main_node)
	o = PROFILES[profile]
	rng.seed = s


## 처음 보이고 react초가 지나야 알아챈 것으로 친다. chance 비율로는 끝내 놓친다.
func _noticed(id: int, chance: float) -> bool:
	if not _seen.has(id): _seen[id] = {"since": now, "ignore": rng.randf() < chance}
	return not _seen[id].ignore and now - _seen[id].since >= o.react


func sees(zone) -> bool:      # 바닥 전체가 물드는 광역은 놓치기 어렵다
	return _noticed(zone.get_instance_id(), o.miss * (0.3 if zone.shape == "flood" else 1.0))


## 같은 라인에서 공격을 준비하는 몬스터를 보면 깊이로 비켜선다. 예고마다 한 번씩 새로 판단한다.
func _sidestep() -> bool:
	for m in main.get_tree().get_nodes_in_group("monsters"):
		if not m.kind in ["melee", "ranged"] or m.state != "windup": continue
		if absf(m.position.y - p.position.y) > 50.0 or absf(m.position.x - p.position.x) > m.data.reach: continue
		var id := hash([m.get_instance_id(), roundi((now - m.state_time) * 10.0)])
		if not _noticed(id, 1.0 - o.sidestep): continue
		walk_to(p.position + Vector2(0.0, 60.0 if p.position.y < 780.0 else -60.0))
		return true
	return false


func fight(delta: float) -> void:
	now += delta
	release()
	if dodge() or _sidestep(): return
	var best = null; var near := 0
	for m in main.get_tree().get_nodes_in_group("monsters"):
		if m.hp <= 0 or m.state == "spawn": continue
		if absf(m.position.x - p.position.x) < 330.0 and absf(m.position.y - p.position.y) < 120.0: near += 1
		if best == null or m.position.distance_to(p.position) < best.position.distance_to(p.position): best = m
	if best == null: return
	if now >= _rest_until:       # 1초 단위로 손을 놓을지 정한다
		_rest_until = now + 1.0
		_resting = rng.randf() < o.rest
	var dx: float = best.position.x - p.position.x
	var dy := absf(best.position.y - p.position.y)
	if _resting: return
	if now >= _skill_at and dy < 34.0 and best.can_be_hit():
		var i := _pick_skill(absf(dx), near)
		if i >= 0:
			if signf(dx) != p.facing: press("move_right" if dx > 0.0 else "move_left")
			press(Skill.SKILLS[i].action)
			_skill_at = now + o.think
			return
	walk_to(Vector2(best.position.x - signf(dx) * 110.0, best.position.y))
	if absf(dx) < 150.0 and dy < 30.0:
		release()
		if signf(dx) != p.facing: press("move_right" if dx > 0.0 else "move_left")
		if best.can_be_hit(): press("attack")


func _pick_skill(dist: float, near: int) -> int:
	for i in [Skill.AWAKENING, Skill.SHELL, Skill.SHOCK, Skill.FLAME, Skill.CRESCENT]:
		if p.skills.block_reason(i) != "": continue
		match i:
			Skill.SHOCK:
				if near == 0: continue
			Skill.FLAME:
				if dist > 380.0: continue
			Skill.SHELL, Skill.CRESCENT:
				if dist > 900.0: continue
		return i
	return -1
