extends Node2D
## 벨트스크롤 플레이어: 좌우(X) + 깊이(Y) 이동, 기본공격 3연타, 스킬(player_skills.gd), 피격(take_hit).
## position은 발바닥 위치이며, 부모 World의 Y-sort 기준이 된다.

const Room := preload("res://scripts/room_config.gd")
const Combat := preload("res://data/combat_data.gd")
const Difficulty := preload("res://data/difficulty_data.gd")
const Hit := preload("res://scripts/hit_resolver.gd")
const Fx := preload("res://scripts/fx.gd")
const Rig := preload("res://scripts/rig.gd")
const Skill := preload("res://data/skill_data.gd")

signal died                    # 체력이 다해 쓰러진 뒤 PLAYER_DEATH_TIME이 지났을 때 한 번

@export var speed_x := 520.0   # 좌우 이동 속도(px/s)
@export var speed_y := 320.0   # 깊이 이동은 좌우보다 느리게

var facing := 1
var state := "free"            # free / attack / skill / hitstun / knockdown / down / getup / dead
var combo_step := -1
var attack_time := 0.0
var hitstop := 0.0
var hp := Combat.PLAYER_HP
var invuln := 0.0
var flash := 0.0
var height := 0.0              # 다운될 때 떠오른 높이(그림만 위로)

var _buffer := 0.0
var _attack_down := false
var _hit_this_swing := {}
var _state_time := 0.0         # 피격 상태(hitstun ~ getup)에서 흐른 시간
var _hitstun := 0.0
var _kb_remaining := 0.0
var _vz := 0.0
var _fall_dir := 1

@onready var body = $Body
@onready var skills = $Skills
@onready var shadow = $Shadow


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
	if hp > 0:
		skills.tick(delta)
	invuln = maxf(0.0, invuln - delta)
	flash = maxf(0.0, flash - delta)
	_pose_body()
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
		_:
			_update_hurt(delta)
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
	Sound.play("swing", 1.0 + step * 0.1)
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


# --- 피격 ---

func can_be_hit() -> bool:
	return invuln <= 0.0 and not is_down() and skills.current != Skill.AWAKENING   # 각성기 중에는 무적


func is_down() -> bool:
	return state in ["knockdown", "down", "getup", "dead"]


## dir: 밀려나는 방향. attack: data/monster_data.gd의 attack. 맞았으면 true(무적이면 false).
func take_hit(dir: int, attack: Dictionary) -> bool:
	if not can_be_hit():
		return false
	var damage := roundi(attack.damage * Difficulty.level().damage)
	hp = maxi(0, hp - damage)
	flash = Combat.HIT_FLASH
	hitstop = attack.hitstop
	invuln = Combat.PLAYER_HIT_INVULN
	skills.cancel()
	Sound.play("hurt")
	combo_step = -1
	_buffer = 0.0
	body.moving = false
	_state_time = 0.0
	_kb_remaining = dir * attack.knockback
	_hitstun = attack.hitstun
	_fall_dir = dir
	state = "hitstun"
	if attack.knockdown or hp <= 0:
		state = "knockdown"
		_vz = Combat.LAUNCH_SPEED
	Fx.hurt_number(get_tree(), position + Vector2(0.0, -270.0), damage)
	Fx.spark(get_tree(), position + Vector2(-dir * 24.0, -120.0), attack.knockdown)
	return true


func _update_hurt(delta: float) -> void:
	_state_time += delta
	var step := signf(_kb_remaining) * minf(absf(_kb_remaining), Combat.KNOCKBACK_SPEED * delta)
	position.x += step
	_kb_remaining -= step
	_clamp_to_room()
	match state:
		"hitstun":
			if _state_time >= _hitstun:
				state = "free"
		"knockdown":
			_vz -= Combat.GRAVITY * delta
			height = maxf(0.0, height + _vz * delta)
			if height <= 0.0 and _vz < 0.0:
				_next_hurt("down")
		"down":
			if hp > 0 and _state_time >= Combat.PLAYER_DOWN_TIME:
				_next_hurt("getup")
			elif hp <= 0 and _state_time >= Combat.PLAYER_DEATH_TIME:
				_next_hurt("dead")
				died.emit()
		"getup":
			if _state_time >= Combat.PLAYER_GETUP_TIME:
				state = "free"
				invuln = Combat.PLAYER_GETUP_INVULN


func _next_hurt(next: String) -> void:
	state = next
	_state_time = 0.0


## 피격 자세(넘어짐·떠오름), 흰 플래시, 무적 깜빡임
func _pose_body() -> void:
	var fall := 0.0
	match state:
		"hitstun":
			fall = 0.12
		"knockdown":
			fall = clampf(_state_time / 0.3, 0.0, 1.0)
		"down", "dead":
			fall = 1.0
		"getup":
			fall = 1.0 - clampf(_state_time / Combat.PLAYER_GETUP_TIME, 0.0, 1.0)
	body.hurt = is_down() or state == "hitstun"
	body.fall = fall
	body.rotation = _fall_dir * fall * PI * 0.5
	body.position.y = -height - fall * 26.0   # 누웠을 때 등이 바닥에 닿게
	shadow.height_ratio = clampf(1.0 - height / 300.0, 0.4, 1.0)
	body.material = Rig.flash_material() if flash > 0.0 else null
	var blink := invuln > 0.0 and state == "free" and fmod(invuln, 0.16) < 0.08
	body.modulate = Color(1.0, 1.0, 1.0, 0.45 if blink else 1.0)


func _set_facing(f: int) -> void:
	facing = f
	body.scale.x = facing    # 좌우 반전으로 반대 방향 처리(별도 스프라이트 없음)


func _clamp_to_room() -> void:
	position = Room.clamp_to_floor(position)
