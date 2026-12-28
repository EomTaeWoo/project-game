extends Node2D
## 타격 지점의 짧은 불꽃(0.15초). 가산 블렌딩.

const Fx := preload("res://scripts/fx.gd")

var radius := 44.0
var life := 0.15
var _t := 0.0
var _angle := 0.0


func _ready() -> void:
	material = Fx.additive()
	_angle = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / life
	var r := radius * (0.6 + 0.9 * k)
	var a := 1.0 - k
	Fx.dot(self, Vector2.ZERO, r * 1.1, Color(1.0, 0.8, 0.45, 0.6 * a))
	for i in 8:   # 끝이 뾰족한 별 모양 섬광
		var way := Vector2.from_angle(_angle + TAU * i / 8.0)
		var tip := way * (r * 1.25 if i % 2 == 0 else r * 0.7)
		var side := way.orthogonal() * radius * 0.13 * a
		draw_primitive(PackedVector2Array([side, tip, -side]), PackedColorArray([Color(1.0, 1.0, 1.0, a),
			Color(1.0, 0.85, 0.5, 0.2 * a), Color(1.0, 1.0, 1.0, a)]), PackedVector2Array())
	draw_arc(Vector2.ZERO, r * 0.8, 0.0, TAU, 28, Color(1.0, 0.95, 0.75, 0.7 * a), 5.0 * a + 1.0, true)
