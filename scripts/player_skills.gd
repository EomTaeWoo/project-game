extends Node
## 플레이어의 스킬: 입력 버퍼, 쿨타임·마나·각성 게이지, 스킬별 발동.
## player.gd가 매 물리 프레임 tick()을 부르고, state가 "skill"인 동안 update()를 부른다.

const Combat := preload("res://data/combat_data.gd")
const Data := preload("res://data/skill_data.gd")
const Fx := preload("res://scripts/fx.gd")
const Hit := preload("res://scripts/hit_resolver.gd")
const Room := preload("res://scripts/room_config.gd")
const FlameFx := preload("res://scripts/flame_fx.gd")
const Shell := preload("res://scripts/shell_projectile.gd")
const Crescent := preload("res://scripts/crescent_projectile.gd")
const Awakening := preload("res://scripts/awakening_cutin.gd")

const MUZZLE_X := 120.0

var mp := Data.MP_MAX
var gauge := 0.0
var cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var current := -1              # 사용 중인 스킬 번호(-1 = 없음)
var time := 0.0

var _down: Array[bool] = [false, false, false, false, false]
var _wanted := -1
var _buffer := 0.0
var _fired := false
var _next_tick := 0.0

@onready var player: Node2D = get_parent()


## 쿨타임·마나 회복과 입력. 누른 순간만 잡아 한 번 누르면 한 번만 발동한다.
func tick(delta: float) -> void:
	mp = minf(Data.MP_MAX, mp + Data.MP_REGEN * delta)
	_buffer = maxf(0.0, _buffer - delta)
	for i in Data.SKILLS.size():
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
		var down := Input.is_action_pressed(Data.SKILLS[i].action)
		if down and not _down[i]:
			_wanted = i
			_buffer = Combat.INPUT_BUFFER
			if i != current and block_reason(i) != "":
				Fx.notice(get_tree(), player.position + Vector2(0.0, -290.0), block_reason(i))
		_down[i] = down


func add_gauge(amount: float) -> void:
	gauge = minf(Data.GAUGE_MAX, gauge + amount)


## 지금 쓸 수 없는 이유(쓸 수 있으면 빈 문자열).
func block_reason(i: int) -> String:
	var s: Dictionary = Data.SKILLS[i]
	if cooldowns[i] > 0.0:
		return "재사용 대기"
	if s.needs_gauge and gauge < Data.GAUGE_MAX:
		return "각성 게이지 부족"
	if mp < s.mp:
		return "마나 부족"
	return ""


## 버퍼에 담긴 스킬을 시작한다. 시작했으면 true.
func try_start() -> bool:
	if _buffer <= 0.0 or block_reason(_wanted) != "":
		return false
	_buffer = 0.0
	current = _wanted
	time = 0.0
	_fired = false
	_next_tick = 0.0
	var s: Dictionary = Data.SKILLS[current]
	mp -= s.mp
	cooldowns[current] = s.cooldown
	if s.needs_gauge:
		gauge = 0.0
		_begin_cutscene(s)
	return true


## 맞아서 끊긴 스킬. 이미 낸 마나와 쿨타임은 돌려주지 않는다.
func cancel() -> void:
	if current == Data.FLAME:
		Sound.stop("flame")
	current = -1
	_buffer = 0.0


func phase() -> String:
	if current < 0:
		return ""
	var s: Dictionary = Data.SKILLS[current]
	if time < s.startup:
		return "startup"
	return "active" if time < s.startup + s.active else "recovery"


## 끝났으면 true.
func update(delta: float) -> bool:
	var s: Dictionary = Data.SKILLS[current]
	time += delta
	if s.can_turn and phase() != "recovery":
		player.face_input()
	if time >= s.startup:
		if not _fired:
			_fired = true
			_fire(s)
		if current == Data.FLAME:
			_flame_ticks(s)
	if time >= s.startup + s.active + s.recovery:
		current = -1
		return true
	return false


func _fire(s: Dictionary) -> void:
	var tree := get_tree()
	var pos := player.position
	match current:
		Data.FLAME:
			Sound.play("flame")
			var flame := FlameFx.new()
			flame.player = player
			flame.reach = s.reach
			Fx.add(tree, "effects", flame)
		Data.SHELL:
			Sound.play("launch")
			_launch(Shell.new(), s)
		Data.CRESCENT:
			Sound.play("crescent")
			_launch(Crescent.new(), s)
		Data.SHOCK:
			Sound.play("shock")
			Fx.shock(tree, pos, s.radius)
			Fx.shake(tree, s.shake)
			if Hit.strike_area(player, pos, s.radius, s.hit) > 0:
				player.hitstop = s.hit.hitstop
		Data.AWAKENING:
			_awakening_blast(s)


func _launch(projectile: Node2D, s: Dictionary) -> void:
	projectile.player = player
	projectile.skill = s
	projectile.dir = player.facing
	projectile.position = player.position
	Fx.add(get_tree(), "effects", projectile)


## 부채꼴: 앞쪽 reach 안에서, 멀수록 넓어지는 깊이 허용치 안의 적을 interval마다 때린다.
func _flame_ticks(s: Dictionary) -> void:
	while _next_tick < s.active - 0.001 and time - s.startup >= _next_tick:
		_next_tick += s.interval
		for enemy in get_tree().get_nodes_in_group("enemies"):
			var dx: float = (enemy.position.x - player.position.x) * player.facing
			if not enemy.can_be_hit() or dx < 0.0 or dx > s.reach + enemy.half_width:
				continue
			var depth := lerpf(s.depth_near, s.depth_far, clampf(dx / s.reach, 0.0, 1.0))
			if absf(enemy.position.y - player.position.y) <= depth:
				Hit.strike(player, enemy, player.facing, s.hit)


func _begin_cutscene(s: Dictionary) -> void:
	Sound.play("charge")
	var dim := get_tree().get_first_node_in_group("screen_dim")
	if dim:
		dim.play(s.startup + s.hit.hitstop + Data.DIM_HOLD_AFTER)
	var cutin := Awakening.new()
	cutin.duration = s.startup
	Fx.add(get_tree(), "cutin", cutin)
	for enemy in _enemies_on_screen():   # 컷신 동안 화면 안의 적도 멈춘다
		enemy.hitstop = maxf(enemy.hitstop, s.startup + 0.1)


func _awakening_blast(s: Dictionary) -> void:
	Sound.play("awaken")
	var center := Vector2(_screen_center_x(), player.position.y)
	Fx.explosion(get_tree(), center + Vector2(0.0, -120.0), 900.0, 60)
	for side in [-1.0, 1.0]:
		Fx.explosion(get_tree(), center + Vector2(side * 560.0, -60.0), 420.0, 40)
	Fx.shake(get_tree(), s.shake)
	player.hitstop = s.hit.hitstop
	for enemy in _enemies_on_screen():
		if enemy.can_be_hit(s.hit.hits_down):
			var side := signf(enemy.position.x - player.position.x)
			Hit.strike(player, enemy, int(side) if side != 0.0 else player.facing, s.hit)


func _screen_center_x() -> float:
	var camera := get_viewport().get_camera_2d()
	return camera.get_screen_center_position().x if camera else player.position.x


func _enemies_on_screen() -> Array:
	var x := _screen_center_x()
	return get_tree().get_nodes_in_group("enemies").filter(func(e: Node2D) -> bool:
		return absf(e.position.x - x) <= Room.VIEW_SIZE.x * 0.5 + e.half_width)
