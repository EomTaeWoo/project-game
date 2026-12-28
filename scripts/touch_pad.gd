extends Node2D
## 가상 패드 그림(바깥 원 + 손잡이).

const RADIUS := 130.0

var knob := Vector2.ZERO
var active := false


func _draw() -> void:
	var a := 1.0 if active else 0.55
	draw_circle(Vector2.ZERO, RADIUS, Color(1, 1, 1, 0.08 * a))
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 64, Color(0.498, 0.906, 0.863, 0.6 * a), 4.0)
	draw_circle(knob, 56.0, Color(0.498, 0.906, 0.863, 0.35 * a))
	draw_arc(knob, 56.0, 0.0, TAU, 48, Color(1, 1, 1, 0.7 * a), 3.0)
