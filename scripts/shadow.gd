extends Node2D
## 발밑 타원 그림자. 레이어 규칙(장판 < 그림자 < 캐릭터)을 위해 씬에서 z_index = -1로 둔다.
## 점프(단계 1 이후)에서는 height_ratio를 줄여 바닥에 남은 그림자가 작아지게 한다.

@export var radius := Vector2(70.0, 20.0)
@export var color := Color(0.0, 0.0, 0.0, 0.4)
@export_range(0.2, 1.0) var height_ratio := 1.0:
	set(value):
		height_ratio = value
		queue_redraw()


func _draw() -> void:
	var r := radius * height_ratio
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, r.y / r.x))
	draw_circle(Vector2.ZERO, r.x, color, true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
