extends Node2D
## 메인 씬: 카메라 추적(좌우만, 방 경계에서 정지)과 디버그 표시.

const Room := preload("res://scripts/room_config.gd")

@onready var player: Node2D = $World/Player
@onready var camera: Camera2D = $Camera2D
@onready var debug_label: Label = $DebugLayer/DebugLabel


func _ready() -> void:
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(Room.ROOM_WIDTH)
	camera.limit_bottom = int(Room.VIEW_SIZE.y)
	camera.position = _camera_target()
	camera.reset_smoothing()


func _physics_process(_delta: float) -> void:
	camera.position = _camera_target()


func _process(_delta: float) -> void:
	if debug_label.visible:
		debug_label.text = "FPS %d\nPlayer (%.0f, %.0f)\nCamera X %.0f\n[F3] toggle debug" % [
			Engine.get_frames_per_second(), player.position.x, player.position.y,
			camera.get_screen_center_position().x]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		debug_label.visible = not debug_label.visible


## 플레이어 X만 따라가고, 화면 절반 폭만큼 안쪽으로 고정해 방 밖이 보이지 않게 한다.
func _camera_target() -> Vector2:
	var half := Room.VIEW_SIZE.x * 0.5
	return Vector2(clampf(player.position.x, half, Room.ROOM_WIDTH - half), Room.VIEW_SIZE.y * 0.5)
