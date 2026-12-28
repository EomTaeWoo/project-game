extends Node2D
## 각성기 암전. 배경만 70% 어둡게 덮고(장판보다 아래), 캐릭터는 조금만 어둡게 해 실루엣을 남긴다.

const Data := preload("res://data/skill_data.gd")
const Room := preload("res://scripts/room_config.gd")
const PAD := 40.0

@export var world_path: NodePath

var level := 0.0        # 0 = 평소, 1 = 완전 암전
var _hold := 0.0

@onready var _world: CanvasItem = get_node(world_path)


func _ready() -> void:
	add_to_group("screen_dim")
	visible = false


func play(hold: float) -> void:
	_hold = hold


func _physics_process(delta: float) -> void:
	if _hold <= 0.0 and level <= 0.0:
		return
	if _hold > 0.0:
		_hold -= delta
		level = minf(1.0, level + delta / Data.DIM_IN)
	else:
		level = maxf(0.0, level - delta / Data.DIM_OUT)
	visible = level > 0.0
	modulate.a = level
	var bright := lerpf(1.0, Data.DIM_CHARACTERS, level)
	_world.modulate = Color(bright, bright, bright)


func _draw() -> void:
	draw_rect(Rect2(-PAD, -PAD, Room.ROOM_WIDTH + PAD * 2.0, Room.VIEW_SIZE.y + PAD * 2.0),
		Color(0.0, 0.0, 0.02, Data.DIM_ALPHA))
