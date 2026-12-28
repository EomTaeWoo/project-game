extends Node2D
## 임시 몬스터(훈련용 더미). 단계 1: 체력과 피격 상태만 있고 AI는 없다(단계 3).
## attacks = true인 더미는 주기적으로 공격 모션만 취한다(Counter 판정 확인용, 플레이어를 때리지 않음).
## 원점은 발바닥 중앙. facing 쪽에 눈(바이저)을 그려 등 뒤를 알아볼 수 있게 한다.

const Room := preload("res://scripts/room_config.gd")
const Combat := preload("res://data/combat_data.gd")
const Fx := preload("res://scripts/fx.gd")

const OUTLINE := Color("14121c")
const ARM := Color("FF6B35")

@export var size := Vector2(130.0, 190.0)
@export var fill := Color("9B59B6")
@export var max_hp := 400
@export var attacks := false
@export var facing := -1

var hp := 0
var state := "idle"     # idle / hitstun / airborne / knockdown / down / getup / windup / strike
var state_time := 0.0
var hitstop := 0.0
var flash := 0.0
var height := 0.0       # 다운 타격으로 떠오른 높이(그림만 위로, 그림자는 바닥에)

var _hitstun := 0.0
var _kb_remaining := 0.0
var _vz := 0.0
var _fall_dir := 1
var _attack_timer := 0.0
var _stack := 0
var _stack_time := 0.0
var _callout_time := {}

@onready var shadow = $Shadow


func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	_attack_timer = randf_range(0.8, Combat.DUMMY_ATTACK_INTERVAL)


var half_width: float:
	get:
		return size.x * 0.5


## hits_down: 넘어지거나 일어나는 적도 맞히는 공격(각성기)
func can_be_hit(hits_down := false) -> bool:
	return hits_down or not (state in ["knockdown", "down", "getup"])


func is_attacking() -> bool:
	return state == "windup" or state == "strike"


## dir: 공격자가 바라보는 방향(밀려나는 방향). attack: Combat.COMBO의 한 항목.
func take_hit(damage: int, dir: int, attack: Dictionary, crit: bool, tags: Array) -> void:
	hp -= damage
	flash = Combat.HIT_FLASH
	hitstop = maxf(hitstop, attack.hitstop)   # 컷신 정지 중 날아온 탄에 맞아도 정지가 풀리지 않게
	state_time = 0.0
	_kb_remaining = dir * attack.knockback
	# 다단히트 숫자가 겹치지 않게 위로 쌓고 좌우로 흩뜨린다.
	_stack = _stack + 1 if _stack_time < 0.5 else 0
	_stack_time = 0.0
	var top := position.y - size.y - 30.0 - height
	var head := Vector2(position.x + randf_range(-36.0, 36.0), top - 58.0 * (_stack % 3))
	Fx.number(get_tree(), head, damage, crit)
	# 판정 문구는 숫자 묶음보다 위 고정 자리에, 같은 문구는 0.5초에 한 번만.
	var y := top - 190.0
	for tag: String in tags:
		if _callout_time.get(tag, 99.0) > 0.5:
			Fx.callout(get_tree(), Vector2(position.x, y), tag)
			_callout_time[tag] = 0.0
		y -= 50.0
	Fx.spark(get_tree(), position + Vector2(-dir * half_width * 0.6, -size.y * 0.55 - height), attack.knockdown)
	if attack.knockdown or hp <= 0:
		state = "knockdown"
		_vz = Combat.LAUNCH_SPEED
		_fall_dir = dir
	elif attack.has("launch") or state == "airborne":
		# 띄우기: 공중에 있는 동안은 계속 맞는다(저글). 추가타는 살짝만 다시 띄운다.
		_vz = attack.get("launch", maxf(_vz, Combat.JUGGLE_SPEED))
		state = "airborne"
		_fall_dir = dir
	else:
		state = "hitstun"
		_hitstun = attack.hitstun


func _physics_process(delta: float) -> void:
	if flash > 0.0:
		flash -= delta
	_stack_time += delta
	for tag in _callout_time:
		_callout_time[tag] += delta
	if hitstop > 0.0:
		hitstop -= delta
		queue_redraw()
		return
	state_time += delta
	_apply_knockback(delta)
	match state:
		"hitstun":
			if state_time >= _hitstun:
				_to_idle()
		"knockdown", "airborne":
			_vz -= Combat.GRAVITY * delta
			height = maxf(0.0, height + _vz * delta)
			if height <= 0.0 and _vz < 0.0:
				state = "down"
				state_time = 0.0
		"down":
			if state_time >= Combat.DOWN_TIME:
				state = "getup"
				state_time = 0.0
		"getup":
			if state_time >= Combat.GETUP_TIME:
				if hp <= 0:
					hp = max_hp   # 훈련용: 체력이 다하면 다시 채운다
				_to_idle()
		"idle":
			if attacks:
				_attack_timer -= delta
				if _attack_timer <= 0.0:
					state = "windup"
					state_time = 0.0
		"windup":
			if state_time >= Combat.DUMMY_WINDUP:
				state = "strike"
				state_time = 0.0
		"strike":
			if state_time >= Combat.DUMMY_STRIKE:
				_to_idle()
	shadow.height_ratio = clampf(1.0 - height / 300.0, 0.4, 1.0)
	queue_redraw()


func _to_idle() -> void:
	state = "idle"
	state_time = 0.0
	_attack_timer = Combat.DUMMY_ATTACK_INTERVAL


func _apply_knockback(delta: float) -> void:
	if _kb_remaining == 0.0:
		return
	var step := signf(_kb_remaining) * minf(absf(_kb_remaining), Combat.KNOCKBACK_SPEED * delta)
	var before := position.x
	position.x = clampf(position.x + step, Room.EDGE_MARGIN, Room.ROOM_WIDTH - Room.EDGE_MARGIN)
	_kb_remaining -= step
	if is_equal_approx(before, position.x):
		_kb_remaining = 0.0   # 방 경계에서 멈춤


## 넘어진 정도(0 = 서 있음, 1 = 누움)
func _fall_amount() -> float:
	match state:
		"knockdown":
			return clampf(state_time / 0.3, 0.0, 1.0)
		"airborne":
			return clampf(state_time / 0.4, 0.0, 1.0) * 0.5
		"down":
			return 1.0
		"getup":
			return 1.0 - clampf(state_time / Combat.GETUP_TIME, 0.0, 1.0)
	return 0.0


func _draw() -> void:
	var white := flash > 0.0
	var body_col := Color.WHITE if white else fill
	var line_col := Color.WHITE if white else OUTLINE
	draw_set_transform(Vector2(0.0, -height), _fall_dir * _fall_amount() * PI * 0.5, Vector2.ONE)
	var shake := Vector2(sin(state_time * 90.0) * 6.0, 0.0) if state == "hitstun" and state_time < 0.15 else Vector2.ZERO
	var rect := Rect2(Vector2(-size.x * 0.5, -size.y) + shake, size)
	draw_rect(rect.grow(4.0), line_col)
	draw_rect(rect, body_col)
	# 바이저(바라보는 쪽 표시)
	var visor_x := rect.position.x + size.x * (0.62 if facing > 0 else 0.08)
	draw_rect(Rect2(visor_x, rect.position.y + 28.0, size.x * 0.3, 16.0), Color.WHITE if white else Color("7FE7DC"))
	# 공격 모션(팔): windup은 뒤로 들어 올리고, strike는 앞으로 내지른다.
	if state == "windup" or state == "strike":
		var k := state_time / Combat.DUMMY_WINDUP if state == "windup" else 1.0
		var shoulder := rect.position + Vector2(size.x * (0.5 + 0.35 * facing), 60.0)
		var tip := shoulder + (Vector2(-facing * 30.0, -150.0 * k) if state == "windup"
			else Vector2(facing * 150.0, 10.0))
		draw_line(shoulder, tip, line_col, 30.0)
		draw_line(shoulder, tip, Color.WHITE if white else ARM, 20.0)
		if state == "windup":   # 공격 예고 표시
			draw_string(ThemeDB.fallback_font, Vector2(-30.0, rect.position.y - 40.0), "!",
				HORIZONTAL_ALIGNMENT_CENTER, 60.0, 72, ARM)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(rect.position.x, rect.position.y + size.y * 0.62), "DUMMY",
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, OUTLINE if white else Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
