extends Node2D
## 벨트스크롤 플레이어: 좌우(X) + 깊이(Y) 이동.
## position은 발바닥 위치이며, 부모 World의 Y-sort 기준이 된다.

const Room := preload("res://scripts/room_config.gd")

@export var speed_x := 520.0   # 좌우 이동 속도(px/s)
@export var speed_y := 320.0   # 깊이 이동은 좌우보다 느리게

var facing := 1

@onready var body = $Body


func _physics_process(delta: float) -> void:
	var input := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down"))
	if input.length() > 1.0:
		input = input.normalized()

	position.x += input.x * speed_x * delta
	position.y += input.y * speed_y * delta
	position.x = clampf(position.x, Room.EDGE_MARGIN, Room.ROOM_WIDTH - Room.EDGE_MARGIN)
	position.y = clampf(position.y, Room.FLOOR_TOP, Room.FLOOR_BOTTOM)

	if input.x != 0.0:
		facing = 1 if input.x > 0.0 else -1
		body.scale.x = facing    # 좌우 반전으로 반대 방향 처리(별도 스프라이트 없음)
	body.moving = input != Vector2.ZERO
