extends Node
## 방 진행: 무리(wave) 등장 → 전멸 → GO → 오른쪽 끝으로 이동 → 다음 방. 구성은 data/room_data.gd.
## 보스방: 등장 컷인(intro) → fight → 처치 연출(finish, 느린 화면) → MISSION Clear(clear) → 보상 화면(reward).
## 플레이어의 체력이 다하면 어느 때든 gameover. 게임오버와 보상 화면이 뜰 때 ended를 보내고, 다음 판은 game.gd가 연다.
## phase: off(훈련장) / fight / cleared / leaving(암전) / entering(밝아짐) / intro / finish / clear / reward / gameover

const Data := preload("res://data/room_data.gd")
const Room := preload("res://scripts/room_config.gd")
const MonsterScene := preload("res://scenes/monster.tscn")
const BossScene := preload("res://scenes/boss.tscn")
const BossData := preload("res://data/boss_data.gd")
const BossCutin := preload("res://scripts/boss_cutin.gd")
const Skill := preload("res://data/skill_data.gd")
const Fx := preload("res://scripts/fx.gd")

signal ended(outcome: String)   # "gameover" / "result"

@export var enabled := true

var index := 0
var phase := "off"
var elapsed := 0.0      # 플레이 시간(초). 보스를 잡거나 쓰러지면 멈춘다
var wave := 0           # 다음에 내보낼 무리

var _delay := 0.0
var _fade := 0.0        # 0 = 밝음, 1 = 완전히 어두움
var _boss: Node2D
var _time := 0.0        # finish / clear에서 흐른 실제 시간(느린 화면의 영향을 받지 않는다)
var _blasts := 0
var _finish_at := Vector2.ZERO

@onready var main: Node2D = get_parent()
@onready var player: Node2D = $"../World/Player"
@onready var world: Node2D = $"../World"
@onready var background: Node2D = $"../Background"
@onready var go_sign: Node2D = $"../HUD/GoSign"
@onready var curtain: ColorRect = $"../Transition/Curtain"
@onready var moon_sea: Node2D = $"../MoonSea"
@onready var result: Control = $"../Result/ResultScreen"


func _ready() -> void:
	add_to_group("room_flow")
	player.died.connect(_on_player_died)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## main.gd가 준비를 마친 뒤 부른다.
func start() -> void:
	if enabled:
		Sound.music("garden")
		load_room(0)
		phase = "fight"


## 판이 끝나 마지막 화면이 떴는가. 이때부터는 일시정지를 열지 않는다.
func is_over() -> bool:
	return phase in ["reward", "gameover"]


func is_last() -> bool:
	return index >= Data.ROOMS.size() - 1


func has_boss(i: int) -> bool:
	return i < Data.ROOMS.size() and Data.ROOMS[i].get("boss", false)


## 이전 방의 몬스터·장판·투사체를 치우고, 폭·카메라·플레이어 위치를 새 방에 맞춘다.
func load_room(i: int) -> void:
	index = i
	wave = 0
	_delay = Data.WAVE_DELAY
	for m in get_tree().get_nodes_in_group("monsters"):
		m.free()
	for group in ["effects", "hazards", "damage_numbers"]:
		for node in get_tree().get_first_node_in_group(group).get_children():
			node.queue_free()
	player.position.x = Data.ENTRY_X
	player._set_facing(1)
	background.variant = i
	background.exit_open = false
	background.boss_gate = has_boss(i + 1)
	moon_sea.reset()
	result.mode = ""
	go_sign.mode = ""
	main.set_room_width(Data.ROOMS[i].width)


func _physics_process(delta: float) -> void:
	if player.hp > 0 and not phase in ["off", "finish", "clear"] and not is_over():
		elapsed += delta
	match phase:
		"fight":
			_update_fight(delta)
		"cleared":
			if not is_last() and player.state == "free" \
					and player.position.x >= Room.width - Room.EDGE_MARGIN - Data.EXIT_ZONE:
				phase = "leaving"
				player.invuln = Data.ENTRY_INVULN   # 날아오던 투사체에 맞지 않게
				player.set_physics_process(false)
		"leaving":
			_fade = minf(1.0, _fade + delta / Data.FADE_TIME)
			if _fade >= 1.0:
				load_room(index + 1)
				phase = "entering"
		"entering":
			_fade = maxf(0.0, _fade - delta / Data.FADE_TIME)
			if _fade <= 0.0:
				if has_boss(index):
					_begin_intro()
				else:
					phase = "fight"
					player.set_physics_process(true)
		"intro":
			if _boss.state != "spawn":
				phase = "fight"
				player.set_physics_process(true)
		"finish":
			_update_finish(delta / Engine.time_scale)
		"clear":
			_time += delta
			if _time >= BossData.CLEAR_TIME and player.state == "free":
				phase = "reward"
				result.elapsed = elapsed
				result.best_combo = main.combo.best
				result.mode = "reward"
				Sound.music("garden")
				_freeze_player()
				ended.emit("result")
	curtain.visible = _fade > 0.0
	curtain.color.a = _fade


func _update_fight(delta: float) -> void:
	if player.hp <= 0:   # 함께 쓰러졌으면 게임오버가 먼저다
		return
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.hp > 0:
			return
	var waves: Array = Data.ROOMS[index].waves
	if wave >= waves.size():
		if has_boss(index):
			_begin_finish()
			return
		phase = "cleared"
		background.exit_open = true
		go_sign.mode = "go"
		Sound.play("go")
		return
	_delay -= delta
	if _delay > 0.0:
		return
	_delay = Data.WAVE_DELAY
	spawn_wave(waves[wave])
	wave += 1


## 무리 하나를 내보낸다. 네임드의 소환도 이것을 쓴다.
func spawn_wave(entries: Array) -> void:
	for entry: Array in entries:
		_spawn(entry[0], entry[1], entry[2])


func _spawn(kind: String, from: String, at: Vector2) -> Node2D:
	var m := BossScene.instantiate() if BossData.KINDS.has(kind) else MonsterScene.instantiate()
	m.kind = kind
	m.add_to_group("monsters")
	var center: float = main.camera_target().x
	var half := Room.VIEW_SIZE.x * 0.5
	if from == "portal":
		var x := center + at.x
		if absf(x - player.position.x) < Data.PORTAL_CLEARANCE:   # 넓게 남은 쪽으로 옮긴다
			x = player.position.x + Data.PORTAL_CLEARANCE * (1.0 if player.position.x < center else -1.0)
		m.position = Room.clamp_to_floor(Vector2(x, at.y))
	else:
		var out := 1.0 if from == "right" else -1.0
		m.spawn_from = "walk"
		m.position = Vector2(center + out * (half + 140.0), at.y)
		m.spawn_target = Room.clamp_to_floor(Vector2(center + out * (half - at.x), at.y))
	world.add_child(m)
	return m


func _on_player_died() -> void:
	phase = "gameover"
	Sound.music("")
	Sound.play("gameover")
	go_sign.mode = ""
	_freeze_player()
	ended.emit("gameover")


func _freeze_player() -> void:
	player.set_physics_process(false)
	player.body.moving = false


# --- 보스방 ---

## 암전 + 이름 컷인. 보스가 다 나타날 때까지 플레이어는 멈춰 있다.
func _begin_intro() -> void:
	phase = "intro"
	Sound.music("boss")
	_freeze_player()
	var entry: Array = Data.ROOMS[index].waves[0][0]
	_boss = _spawn(entry[0], entry[1], entry[2])
	_boss.phase_changed.connect(_on_phase_changed)
	wave = 1
	_cutin("물에 잠긴 정원의 주인", BossData.INTRO_TIME, false)


func _on_phase_changed() -> void:
	moon_sea.reveal()
	_cutin("달빛 바다가 차오른다", BossData.TRANSITION_TIME, true)


func _cutin(caption: String, duration: float, awake: bool) -> void:
	get_tree().call_group("screen_dim", "play", duration - Skill.DIM_OUT)
	var cutin := BossCutin.new()
	cutin.kind = _boss.kind
	cutin.caption = caption
	cutin.awake = awake
	cutin.duration = duration
	Fx.add(get_tree(), "cutin", cutin)


func _begin_finish() -> void:
	phase = "finish"
	Sound.music("")
	_time = 0.0
	_blasts = 0
	Engine.time_scale = BossData.FINISH_SLOW


## 느린 화면 동안 작은 폭발 3번, 속도가 돌아오는 순간 큰 폭발.
func _update_finish(real_delta: float) -> void:
	_time += real_delta
	if is_instance_valid(_boss):   # 넘어지며 밀려나는 보스를 따라간다
		_finish_at = _boss.position + Vector2(0.0, -_boss.size.y * 0.35 - _boss.height)
	if _blasts < 3 and _time >= _blasts * BossData.FINISH_TIME / 3.0:
		_blasts += 1
		Fx.explosion(get_tree(), _finish_at + Vector2(randf_range(-110.0, 110.0), randf_range(-90.0, 90.0)), 190.0, 18)
		Fx.shake(get_tree(), 5.0)
	if _time < BossData.FINISH_TIME:
		return
	Engine.time_scale = 1.0
	Fx.explosion(get_tree(), _finish_at, 760.0, 60)
	Fx.shock(get_tree(), _finish_at + Vector2(0.0, 150.0), Vector2(620.0, 230.0))
	Fx.shake(get_tree(), Skill.SHAKE_MAX)
	phase = "clear"
	_time = 0.0
	result.mode = "clear"
	Sound.play("clear")
