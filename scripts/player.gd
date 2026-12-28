extends Node2D
## 벨트스크롤 플레이어: 좌우(X) + 깊이(Y) 이동, 기본공격 3연타, 스킬(player_skills.gd).
## position은 발바닥 위치이며, 부모 World의 Y-sort 기준이 된다.

const Room := preload("res://scripts/room_config.gd")
const Combat := preload("res://data/combat_data.gd")
const Hit := preload("res://scripts/hit_resolver.gd")

@export var speed_x := 520.0   # 좌우 이동 속도(px/s)
@export var speed_y := 320.0   # 깊이 이동은 좌우보다 느리게

var facing := 1
var state := "free"            # free / attack / skill
var combo_step := -1
var attack_time := 0.0
var hitstop := 0.0

var _buffer := 0.0
var _attack_down := false
var _hit_this_swing := {}

@onready var body = $Body
@onready var skills = $Skills


func _ready() -> void:
	add_to_group("player")


func _physics_process(delta: float) -> void:
	# 누른 순간을 직접 잡는다(한 번 누름 = 한 번 입력, 키·터치 모두 같은 방식).
	var down := Input.is_action_pressed("attack")
	if down and not _attack_down:
		_buffer = Combat.INPUT_BUFFER
	elif _buffer > 0.0:
		_buffer -= delta
	_attack_down = down
	skills.tick(delta)
	if hitstop > 0.0:            # 히트스톱: 공격자와 피격자만 잠깐 멈춘다
		hitstop -= delta
		return
	match state:
		"free":
			_update_free(delta)
		"attack":
			_update_attack(delta)
		"skill":
			if skills.update(delta):
				state = "free"
	body.attack_step = combo_step if state == "attack" else -1
	body.attack_time = attack_time
	body.skill = skills.current
	body.skill_time = skills.time


func _wants_attack() -> bool:
	return _buffer > 0.0 or Input.is_action_pressed("attack")


func _update_free(delta: float) -> void:
	if _start_skill():
		return
	if _wants_attack():
		_start_attack(0)
		return
	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down"))
	if input.length() > 1.0:
		input = input.normalized()
	position.x += input.x * speed_x * delta
	position.y += input.y * speed_y * delta
	_clamp_to_room()
	if input.x != 0.0:
		_set_facing(1 if input.x > 0.0 else -1)
	body.moving = input != Vector2.ZERO


## 버퍼에 담긴 스킬이 있고 쓸 수 있으면 시작한다. 선딜 직전에 누른 방향으로 돌아선다.
func _start_skill() -> bool:
	if not skills.try_start():
		return false
	face_input()
	state = "skill"
	combo_step = -1
	_buffer = 0.0
	body.moving = false
	return true


func face_input() -> void:
	var x_in := Input.get_axis("move_left", "move_right")
	if x_in != 0.0:
		_set_facing(1 if x_in > 0.0 else -1)


func _start_attack(step: int) -> void:
	_buffer = 0.0
	face_input()
	state = "attack"
	combo_step = step
	attack_time = 0.0
	_hit_this_swing.clear()
	body.moving = false


func _update_attack(delta: float) -> void:
	var a: Dictionary = Combat.COMBO[combo_step]
	var prev := attack_time
	attack_time += delta
	if prev < a.startup and attack_time >= a.startup:
		position.x += facing * a.lunge
		_clamp_to_room()
	if attack_time >= a.startup and prev <= a.startup + a.active:
		_resolve_hits(a)
	if attack_time >= a.startup + a.active and _start_skill():   # 타격 뒤 후딜은 스킬로 끊을 수 있다
		return
	var last := combo_step >= Combat.COMBO.size() - 1
	if not last and attack_time >= a.startup + a.active and _wants_attack():
		_start_attack(combo_step + 1)
		return
	if attack_time >= a.total:
		state = "free"
		combo_step = -1


## 판정: 앞쪽 X 범위 + Y 깊이 허용 오차(같은 라인만 맞음).
func _resolve_hits(a: Dictionary) -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var id: int = enemy.get_instance_id()
		if _hit_this_swing.has(id) or not enemy.can_be_hit():
			continue
		if absf(enemy.position.y - position.y) > Combat.DEPTH_TOLERANCE:
			continue
		var dx: float = (enemy.position.x - position.x) * facing
		if dx < -20.0 or dx > a.reach + enemy.half_width:
			continue
		_hit_this_swing[id] = true
		Hit.strike(self, enemy, facing, a)
		hitstop = maxf(hitstop, a.hitstop)


func _set_facing(f: int) -> void:
	facing = f
	body.scale.x = facing    # 좌우 반전으로 반대 방향 처리(별도 스프라이트 없음)


func _clamp_to_room() -> void:
	position.x = clampf(position.x, Room.EDGE_MARGIN, Room.ROOM_WIDTH - Room.EDGE_MARGIN)
	position.y = clampf(position.y, Room.FLOOR_TOP, Room.FLOOR_BOTTOM)
