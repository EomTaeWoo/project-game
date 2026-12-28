extends Node2D
## 메인 씬: 카메라 추적(좌우만, 방 경계에서 정지), 화면 흔들림, 디버그 표시. 방 진행은 room_flow.gd.

const Room := preload("res://scripts/room_config.gd")
const Skill := preload("res://data/skill_data.gd")

var _shake := 0.0        # 현재 흔들림 진폭(px)
var _shake_from := 0.0   # 감쇠를 시작한 진폭

@onready var player: Node2D = $World/Player
@onready var camera: Camera2D = $Camera2D
@onready var debug_label: Label = $DebugLayer/DebugLabel
@onready var rooms: Node = $Rooms
@onready var touch: CanvasLayer = $TouchControls
@onready var combo: Control = $HUD/ComboCounter


func _ready() -> void:
	add_to_group("screen_shake")
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_bottom = int(Room.VIEW_SIZE.y)
	set_room_width(Room.DEFAULT_WIDTH)
	rooms.start()


## 방 폭을 바꾸고 카메라 경계·배경·암전 크기를 맞춘다. 카메라는 새 위치로 바로 옮긴다.
func set_room_width(w: float) -> void:
	Room.width = w
	camera.limit_right = int(w)
	camera.position = camera_target()
	camera.reset_smoothing()
	$Background.queue_redraw()
	$ScreenDim.queue_redraw()


func _physics_process(delta: float) -> void:
	camera.position = camera_target()
	_shake = maxf(0.0, _shake - _shake_from * delta / Skill.SHAKE_TIME)
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake


## 폭발이 이어지면 더해지지만 SHAKE_MAX를 넘지 않는다.
func add_shake(amplitude: float) -> void:
	_shake = minf(Skill.SHAKE_MAX, _shake + amplitude)
	_shake_from = _shake


func _process(_delta: float) -> void:
	if debug_label.visible:
		debug_label.text = "FPS %d\nPlayer (%.0f, %.0f)\nCamera X %.0f\n[F3] toggle debug" % [
			Engine.get_frames_per_second(), player.position.x, player.position.y,
			camera.get_screen_center_position().x]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		debug_label.visible = not debug_label.visible


## 플레이어 X만 따라가고, 화면 절반 폭만큼 안쪽으로 고정해 방 밖이 보이지 않게 한다.
func camera_target() -> Vector2:
	var half := Room.VIEW_SIZE.x * 0.5
	return Vector2(clampf(player.position.x, half, Room.width - half), Room.VIEW_SIZE.y * 0.5)
