extends "res://scripts/monster.gd"
## 네임드와 보스: 장판 예고 패턴(내려찍기 / 돌진 / 장판 연쇄 / 광역), 소환, 2단계 전환.
## 수치는 data/boss_data.gd. 등장·이동·사망의 바탕은 monster.gd를 그대로 쓴다.
## 상태: spawn → idle(접근) → windup(예고) → strike(타격과 빈틈) → idle ... / transition(2단계 전환, 무적)
## 홀딩 불가: 넉백·띄우기·다운이 없고, 강한 타격에 idle일 때만 아주 짧게 움찔한다.

const BossData := preload("res://data/boss_data.gd")
const BossArt := preload("res://scripts/boss_art.gd")
const TideFx := preload("res://scripts/tide_fx.gd")

signal phase_changed

var phase := 0            # 0 = 1단계, 1 = 2단계
var pattern := ""         # 예고·타격 중인 패턴 이름
var summoned := false

var _params: Dictionary
var _bag: Array = []      # 아직 안 쓴 패턴. 비면 섞어서 다시 채운다
var _wait := 0.0          # 돌진하려고 라인을 맞추며 기다린 시간
var _flinch_gap := 0.0
var _zones: Array[Dictionary] = []   # {node, time}: 떠 있는 장판
var _laid := 0            # 이번 연쇄에서 깐 장판 수
var _from := Vector2.ZERO # 내려찍기 도약을 시작한 자리
var _dash_left := 0.0     # 남은 돌진 거리
var _dash_hit := false


func _load_data() -> Dictionary:
	return BossData.KINDS[kind]


func _ready() -> void:
	super()
	get_tree().call_group("boss_bar", "track", self)
	Sound.play("roar", 1.0 if kind == "boss" else 1.3)


func can_be_hit(hits_down := false) -> bool:
	return state != "transition" and super(hits_down)


func dashing() -> bool:
	return state == "strike" and pattern == "charge" and _dash_left > 0.0


func take_hit(damage: int, dir: int, attack: Dictionary, crit: bool, tags: Array) -> void:
	super(damage, dir, attack, crit, tags)
	if hp <= 0:
		_clear_zone()
	elif phase == 0 and data.has("phase2_at") and hp <= max_hp * data.phase2_at:
		_begin_transition()
	elif state == "idle" and _flinch_gap <= 0.0 and (attack.knockdown or attack.has("launch")):
		_flinch_gap = BossData.FLINCH_GAP
		state = "hitstun"
		state_time = 0.0
		_hitstun = BossData.FLINCH_TIME


func _physics_process(delta: float) -> void:
	super(delta)
	if hitstop <= 0.0:
		_flinch_gap = maxf(0.0, _flinch_gap - delta)


func _act(delta: float) -> void:
	match state:
		"spawn":
			if state_time >= data.spawn_time:
				side = _side_now()
				cooldown = 0.6
				_to_idle()
		"idle":
			_update_chase(delta)
		"windup":
			_update_windup(delta)
		"strike":
			_update_strike(delta)
		"transition":
			height = maxf(0.0, height - 1200.0 * delta)
			if state_time >= BossData.TRANSITION_TIME:
				cooldown = 0.3
				_to_idle()


# --- 접근과 패턴 고르기 ---

func _update_chase(delta: float) -> void:
	_face_player()
	if cooldown <= 0.0 and not player.is_down() and _on_screen():
		if data.has("summon") and not summoned and hp <= max_hp * data.summon.at:
			_start_summon()
			return
		if _bag.is_empty():
			_refill_bag()
		if _bag[0] != "charge" or absf(player.position.y - position.y) <= BossData.ALIGN or _wait >= BossData.ALIGN_WAIT:
			start_pattern(_bag.pop_front())
			return
		_wait += delta
	side = _side_now()
	_step_to(Vector2(player.position.x + side * data.stand, player.position.y), delta, 1.0)
	_clamp_to_room()


func _speed() -> Vector2:
	return data.phases[phase].speed


func _face_player() -> void:
	if player.position.x != position.x:
		facing = 1 if player.position.x > position.x else -1


## 단계의 패턴을 한 번씩 섞어 담는다. 방금 쓴 패턴이 바로 이어지지 않게 한다.
func _refill_bag() -> void:
	_bag = data.phases[phase].patterns.keys()
	_bag.shuffle()
	if _bag.size() > 1 and _bag[0] == pattern:
		_bag.push_back(_bag.pop_front())


func start_pattern(which: String) -> void:
	pattern = which
	_params = data.phases[phase].patterns[which]
	state = "windup"
	state_time = 0.0
	_wait = 0.0
	_laid = 0
	_from = position
	_face_player()
	match which:
		"slam":
			_add_zone(player.position, _params.radius)
		"charge":
			var zone := _add_zone(position, Vector2.ZERO)
			var end := clampf(position.x + facing * _params.length, Room.EDGE_MARGIN, Room.width - Room.EDGE_MARGIN)
			zone.shape = "rect"
			zone.length = end - position.x
			zone.depth = _params.depth
		"flood":
			var zone := _add_zone(_safe_spot(), _params.safe_radius)
			zone.shape = "flood"
			zone.area = Rect2(0.0, Room.FLOOR_TOP, Room.width, Room.FLOOR_BOTTOM - Room.FLOOR_TOP).grow(26.0)


func _start_summon() -> void:
	summoned = true
	pattern = "summon"
	state = "windup"
	state_time = 0.0


## 광역 장판의 안전지대: 걸어서 닿는 거리에, 방과 벨트를 벗어나지 않게.
func _safe_spot() -> Vector2:
	var r: Vector2 = _params.safe_radius
	var dx := randf_range(_params.safe_min, _params.safe_max) * (1.0 if randf() < 0.5 else -1.0)
	var lo := Room.EDGE_MARGIN + r.x
	var hi := Room.width - Room.EDGE_MARGIN - r.x
	var x: float = player.position.x + dx
	if x < lo or x > hi:
		x = player.position.x - dx
	return Vector2(clampf(x, lo, hi), randf_range(Room.FLOOR_TOP + r.y, Room.FLOOR_BOTTOM - r.y))


# --- 예고 ---

func _update_windup(delta: float) -> void:
	if pattern == "summon":
		if state_time >= data.summon.windup:
			get_tree().call_group("room_flow", "spawn_wave", data.summon.wave)
			_begin_strike({"strike": 0.4})
		return
	if pattern == "chain" and _laid < _params.count and state_time >= _laid * _params.gap:
		_laid += 1
		_add_zone(player.position, _params.radius)
	for z in _zones:
		z.time += delta
		z.node.progress = z.time / _params.warn
	if pattern == "slam":
		_leap(minf(1.0, state_time / _params.warn))
	while not _zones.is_empty() and _zones[0].time >= _params.warn:   # 먼저 깐 장판부터 차례로 터진다
		if pattern == "charge":
			_begin_strike(_params)
			Sound.play("dash")
			_dash_left = absf(_zones[0].node.length)
			_dash_hit = false
			return
		_blast(_zones[0].node)
		_zones.pop_front().node.queue_free()
	if _zones.is_empty() and (pattern != "chain" or _laid >= _params.count):
		_begin_strike(_params)


func _begin_strike(params: Dictionary) -> void:
	_params = params
	state = "strike"
	state_time = 0.0


## 뛰어올라 장판 가운데로 옮겨 갔다가, 예고가 끝나는 순간 바닥에 닿는다.
func _leap(k: float) -> void:
	position = _from.lerp(_zones[0].node.position, smoothstep(0.3, 0.85, k))
	height = BossData.SLAM_HEIGHT * smoothstep(0.25, 0.6, k) * (1.0 - smoothstep(0.88, 1.0, k))


# --- 타격 ---

func _blast(zone: Node2D) -> void:
	Sound.play("slam" if pattern == "slam" else "tide")
	Fx.shake(get_tree(), _params.shake)
	if zone.contains(player.position):
		var away := signf(player.position.x - (position.x if pattern == "flood" else zone.position.x))
		player.take_hit(int(away) if away != 0.0 else facing, _params.attack)
	if zone.shape == "flood":
		for i in 7:   # 화면 폭에 고르게 물기둥. 안전지대에는 세우지 않는다
			var x := _view_x() + (i - 3) * 290.0
			for y in [670.0, 890.0]:
				if zone.contains(Vector2(x, y)):
					_tide(Vector2(x, y), Vector2(150.0, 54.0))
		return
	_tide(zone.position, zone.radius)
	Fx.burst(get_tree(), zone.position, 20, Color("B8F4EE"), 620.0, 22.0, true)


func _tide(at: Vector2, radius: Vector2) -> void:
	var fx := TideFx.new()
	fx.position = at
	fx.radius = radius
	Fx.add(get_tree(), "effects", fx)


func _view_x() -> float:
	var camera := get_viewport().get_camera_2d()
	return camera.get_screen_center_position().x if camera else position.x


func _update_strike(delta: float) -> void:
	if dashing():
		var step := minf(_dash_left, _params.speed * delta)
		position.x += facing * step
		_dash_left -= step
		if not _dash_hit and _zones[0].node.contains(player.position) \
				and absf(player.position.x - position.x) <= half_width and player.take_hit(facing, _params.attack):
			_dash_hit = true
		if _dash_left <= 0.0:
			Fx.shake(get_tree(), _params.shake)
			Fx.burst(get_tree(), position, 14, Color("B8C4D6"), 420.0, 24.0, false)
			state_time = 0.0
		return
	if state_time >= _params.strike:
		var gap: Vector2 = data.phases[phase].cooldown
		cooldown = randf_range(gap.x, gap.y)
		_to_idle()


# --- 2단계 전환 ---

func _begin_transition() -> void:
	Sound.play("roar")
	phase = 1
	state = "transition"
	state_time = 0.0
	hitstop = 0.0
	_dash_left = 0.0
	_clear_zone()
	_bag = data.phases[1].patterns.keys()
	_bag.shuffle()
	_bag.erase("flood")
	_bag.push_front("flood")   # 2단계는 새 패턴부터 보여 준다
	phase_changed.emit()


# --- 장판 ---

func _add_zone(at: Vector2, radius: Vector2) -> Node2D:
	var zone := HazardZone.new()
	zone.position = at
	zone.radius = radius
	zone.progress = 0.0
	Fx.add(get_tree(), "hazards", zone)
	_zones.append({"node": zone, "time": 0.0})
	return zone


func _keeps_zone() -> bool:
	return state == "windup" or dashing()


func _clear_zone() -> void:
	for z in _zones:
		z.node.queue_free()
	_zones.clear()


## 잡몹에게 밀리지 않는다. 겹치면 잡몹 쪽이 비킨다.
func _separate(_delta: float) -> void:
	pass


func _is_planted() -> bool:
	return true


func _draw_body(offset: Vector2, _body_col: Color, _line_col: Color, _white: bool) -> void:
	BossArt.draw(self, offset)
