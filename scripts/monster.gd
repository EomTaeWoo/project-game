extends "res://scripts/enemy.gd"
## 몬스터 3종(근접형 / 원거리형 / 덩치형)의 AI와 등장·사망 연출. 수치는 data/monster_data.gd.
## 깊이 AI: 플레이어와 같은 라인(Y)으로 맞춘 뒤 공격한다. 같은 쪽에 먼저 붙은 몬스터가 있으면
## 빈 반대쪽으로 돌아가거나 뒤에서 비켜서서 기다리고, 서 있는 몬스터끼리는 서로 밀어낸다.

const Data := preload("res://data/monster_data.gd")
const Difficulty := preload("res://data/difficulty_data.gd")
const Hit := preload("res://scripts/hit_resolver.gd")
const Art := preload("res://scripts/monster_art.gd")
const HazardZone := preload("res://scripts/hazard_zone.gd")
const Projectile := preload("res://scripts/enemy_projectile.gd")

var kind := "melee"
var data: Dictionary
var spawn_from := "portal"        # portal / walk
var spawn_target := Vector2.ZERO  # walk일 때 걸어 들어올 자리
var invuln := 0.0
var cooldown := 0.0
var side := 1                     # 플레이어의 어느 쪽에 설지(1 = 오른쪽)
var moving := false
var walk_time := 0.0
var anim_time := get_instance_id() % 628 * 0.01   # 숨쉬기·망토 흔들림. 몬스터마다 어긋나게 시작한다

var _flanking := false
var _think := 0.0
var _dying := 0.0
var _zone: Node2D

@onready var player: Node2D = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	data = _load_data()
	size = data.size
	fill = data.fill
	max_hp = roundi(data.hp * Difficulty.level().enemy_hp)
	super_armor = data.super_armor
	shadow.radius = data.shadow
	super()
	state = "spawn"
	side = _side_now()
	facing = -side
	cooldown = randf_range(0.3, 1.0)
	if spawn_from == "portal":
		Sound.play("portal")


## 종류별 수치. 네임드·보스(boss.gd)는 다른 표를 쓴다.
func _load_data() -> Dictionary:
	return Data.KINDS[kind]


func _exit_tree() -> void:
	_clear_zone()


func can_be_hit(hits_down := false) -> bool:
	return hp > 0 and state != "spawn" and invuln <= 0.0 and super(hits_down)


## 바닥에 서서 자리를 차지하고 있는가(넘어졌거나 떠 있으면 아님).
func is_standing() -> bool:
	return state in ["spawn", "idle", "hitstun", "windup", "strike", "getup"]


func _physics_process(delta: float) -> void:
	moving = false
	invuln = maxf(0.0, invuln - delta)   # 각성기 컷신으로 멈춘 동안에도 줄어야 폭발이 빗나가지 않는다
	super(delta)
	if hitstop > 0.0:
		return
	cooldown = maxf(0.0, cooldown - delta)
	if not _keeps_zone():
		_clear_zone()
	if is_standing():
		_separate(delta)
	walk_time += delta if moving else 0.0
	anim_time += delta
	modulate.a = 1.0 - _dying / Data.DEATH_FADE
	if invuln > 0.0:
		modulate.a = 0.55


func _act(delta: float) -> void:
	match state:
		"spawn":
			_update_spawn(delta)
		"idle":
			_update_chase(delta)
		"windup":
			if _zone:
				_zone.progress = state_time / data.windup
			if state_time >= data.windup:
				state = "strike"
				state_time = 0.0
				_strike()
		"strike":
			if state_time >= data.strike:
				cooldown = randf_range(data.cooldown.x, data.cooldown.y)
				_to_idle()


func _die(delta: float) -> bool:
	_dying += delta
	if _dying >= Data.DEATH_FADE:
		queue_free()
	return true


# --- 등장 ---

func _update_spawn(delta: float) -> void:
	if spawn_from == "walk":
		facing = 1 if spawn_target.x > position.x else -1
		if not _step_to(spawn_target, delta, Data.SPAWN_WALK_MULT) and state_time < Data.SPAWN_WALK_TIME:
			return
	elif state_time < Data.SPAWN_PORTAL_TIME:
		return
	_clamp_to_room()
	invuln = Data.SPAWN_INVULN
	side = _side_now()
	_to_idle()


# --- 이동과 공격 ---

func _update_chase(delta: float) -> void:
	var to := player.position - position
	if to.x != 0.0:
		facing = 1 if to.x > 0.0 else -1
	if cooldown <= 0.0 and not player.is_down() and absf(to.x) <= data.reach - 15.0 and absf(to.y) <= Data.ALIGN \
			and _on_screen():
		_start_windup()
		return
	_think -= delta
	if _think <= 0.0:
		_think = Data.THINK_INTERVAL
		_choose_side()
	_step_to(_goal(), delta, 1.0)
	_clamp_to_room()


func _goal() -> Vector2:
	var p := player.position
	var y := p.y
	if kind == "ranged":      # 너무 가까우면 물러나고, 멀면 다가가고, 그 사이면 라인만 맞춘다
		var dist := absf(p.x - position.x)
		var x := position.x
		if dist < data.keep.x or dist > data.keep.y:
			x = p.x + _side_now() * (data.keep.x + data.keep.y) * 0.5
		return Vector2(clampf(x, Room.EDGE_MARGIN, Room.width - Room.EDGE_MARGIN), y)
	var rank := _rank()
	if _side_now() != side and absf(p.x - position.x) < data.stand + Data.QUEUE_GAP:   # 반대쪽으로 돌아가는 중
		y = _beside(p.y, Data.FLANK_DEPTH)
	elif rank > 0:
		y = _beside(p.y, Data.QUEUE_DEPTH)
	return Vector2(p.x + side * (data.stand + rank * Data.QUEUE_GAP), y)


## 라인에서 depth만큼 비켜선 깊이. 지금 있는 쪽으로 비키되 벨트를 벗어나면 반대쪽.
func _beside(y: float, depth: float) -> float:
	var away := 1.0 if position.y >= y else -1.0
	if y + away * depth > Room.FLOOR_BOTTOM or y + away * depth < Room.FLOOR_TOP:
		away = -away
	return y + away * depth


func _side_now() -> int:
	return 1 if position.x >= player.position.x else -1


func _choose_side() -> void:
	if _side_now() == side:
		_flanking = false
	elif not _flanking:       # 플레이어가 지나쳐 갔으면 지금 있는 쪽을 그대로 쓴다
		side = _side_now()
	if not _flanking and _rank() > 0 and _melee_on(-side).is_empty():
		side = -side
		_flanking = true


## 같은 쪽에서 나보다 플레이어에 가까운 근접 몬스터 수(0이면 내가 맨 앞).
func _rank() -> int:
	var mine := absf(position.x - player.position.x)
	return _melee_on(side).filter(func(m: Node2D) -> bool:
		var d := absf(m.position.x - player.position.x)
		return d < mine or (d == mine and m.get_instance_id() < get_instance_id())).size()


func _melee_on(which: int) -> Array:
	return get_tree().get_nodes_in_group("monsters").filter(func(m: Node2D) -> bool:
		return m != self and m.kind != "ranged" and m.side == which and m.is_standing())


func _speed() -> Vector2:
	return data.speed


## goal 쪽으로 한 걸음. 도착했으면 true.
func _step_to(goal: Vector2, delta: float, mult: float) -> bool:
	var to := goal - position
	var step := _speed() * mult * delta
	if to.length() <= 6.0:
		return true
	position += Vector2(clampf(to.x, -step.x, step.x), clampf(to.y, -step.y, step.y))
	moving = true
	return false


func _start_windup() -> void:
	state = "windup"
	state_time = 0.0
	if kind == "heavy":
		_zone = HazardZone.new()
		_zone.radius = data.radius
		_zone.progress = 0.0
		_zone.position = player.position
		Fx.add(get_tree(), "hazards", _zone)


func _strike() -> void:
	match kind:
		"melee":
			Sound.play("swing", 0.8)
			var dx := (player.position.x - position.x) * facing
			if dx >= -20.0 and dx <= data.reach and Hit.same_line(player, position.y):
				player.take_hit(facing, data.attack)
		"ranged":
			Sound.play("orb")
			var shot := Projectile.new()
			shot.player = player
			shot.dir = facing
			shot.data = data
			shot.position = position + Vector2(facing * 70.0, 0.0)
			Fx.add(get_tree(), "effects", shot)
		"heavy":
			Sound.play("slam")
			var center := _zone.position
			Fx.shake(get_tree(), data.shake)
			Fx.burst(get_tree(), center, 24, Color("B8C4D6"), 520.0, 26.0, false)
			if Hit.inside(player.position, center, data.radius):
				var away := signf(player.position.x - position.x)
				player.take_hit(int(away) if away != 0.0 else facing, data.attack)


## 지금 상태에서 장판을 남겨 두는가(아니면 치운다).
func _keeps_zone() -> bool:
	return state == "windup"


func _clear_zone() -> void:
	if _zone:
		_zone.queue_free()
		_zone = null


func _on_screen() -> bool:
	var camera := get_viewport().get_camera_2d()
	return camera == null or absf(position.x - camera.get_screen_center_position().x) <= Room.VIEW_SIZE.x * 0.5


# --- 서로 밀어내기 ---

## 겹친 정도(1 이상 = 떨어져 있음). 옆으로는 몸 폭, 깊이로는 SEPARATE_DEPTH가 기준인 타원.
func spacing(other: Node2D) -> float:
	return _gap(other).length()


func _gap(other: Node2D) -> Vector2:
	return (position - other.position) / Vector2(half_width + other.half_width, Data.SEPARATE_DEPTH)


func _separate(delta: float) -> void:
	if state == "spawn":
		return
	var push := Vector2.ZERO
	for other in get_tree().get_nodes_in_group("monsters"):
		if other == self or not other.is_standing():
			continue
		var gap := _gap(other)
		var d := gap.length()
		if d >= 1.0:
			continue
		var share := 0.5
		if _is_planted() != other._is_planted():   # 공격 중이거나 일어나는 쪽은 버티고, 상대가 비킨다
			share = 0.0 if _is_planted() else 1.0
		var way := gap / d if d > 0.01 else Vector2.ZERO
		if absf(way.x) < 0.3:                      # 앞뒤로만 겹치면 벨트 끝에서 막히므로 옆으로도 민다
			var tie := 1.0 if get_instance_id() > other.get_instance_id() else -1.0
			way.x = 0.3 * (signf(gap.x) if absf(gap.x) > 0.01 else tie)
		push += way * (1.0 - d) * (half_width + other.half_width) * share
	if push != Vector2.ZERO:
		position += (push * Data.SEPARATE_RATE).limit_length(Data.SEPARATE_MAX * delta)
		_clamp_to_room()


func _is_planted() -> bool:
	return state in ["spawn", "windup", "strike", "getup"]


func _clamp_to_room() -> void:
	position = Room.clamp_to_floor(position)


func _draw_body(offset: Vector2, _body_col: Color, _line_col: Color, _white: bool) -> void:
	Art.draw(self, offset)
