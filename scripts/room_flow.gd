extends Node
## 방 진행: 무리(wave) 등장 → 전멸 → GO → 오른쪽 끝으로 이동 → 다음 방. 구성은 data/room_data.gd.
## phase: off(훈련장) / fight / cleared / leaving(암전) / entering(밝아짐)

const Data := preload("res://data/room_data.gd")
const Room := preload("res://scripts/room_config.gd")
const MonsterScene := preload("res://scenes/monster.tscn")

@export var enabled := true

var index := 0
var phase := "off"
var wave := 0           # 다음에 내보낼 무리

var _delay := 0.0
var _fade := 0.0        # 0 = 밝음, 1 = 완전히 어두움

@onready var main: Node2D = get_parent()
@onready var player: Node2D = $"../World/Player"
@onready var world: Node2D = $"../World"
@onready var background: Node2D = $"../Background"
@onready var go_sign: Node2D = $"../HUD/GoSign"
@onready var curtain: ColorRect = $"../Transition/Curtain"


func _ready() -> void:
	add_to_group("room_flow")


## main.gd가 준비를 마친 뒤 부른다.
func start() -> void:
	if enabled:
		load_room(0)
		phase = "fight"


func is_last() -> bool:
	return index >= Data.ROOMS.size() - 1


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
	background.exit_open = false
	background.last_room = is_last()
	go_sign.mode = ""
	main.set_room_width(Data.ROOMS[i].width)


func _physics_process(delta: float) -> void:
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
				phase = "fight"
				player.set_physics_process(true)
	curtain.visible = _fade > 0.0
	curtain.color.a = _fade


func _update_fight(delta: float) -> void:
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.hp > 0:
			return
	var waves: Array = Data.ROOMS[index].waves
	if wave >= waves.size():
		phase = "cleared"
		background.exit_open = true
		go_sign.mode = "end" if is_last() else "go"
		return
	_delay -= delta
	if _delay > 0.0:
		return
	_delay = Data.WAVE_DELAY
	for entry: Array in waves[wave]:
		_spawn(entry[0], entry[1], entry[2])
	wave += 1


func _spawn(kind: String, from: String, at: Vector2) -> void:
	var m := MonsterScene.instantiate()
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
