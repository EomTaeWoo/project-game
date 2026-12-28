extends Node2D
## 보스의 물기둥(0.4초): 바닥 타원 고리와 솟는 물줄기. 캐릭터가 비쳐 보이게 가늘게 그린다.

const Fx := preload("res://scripts/fx.gd")
const TEAL := Color("2EC4B6")
const PALE := Color("D8FFFA")

var radius := Vector2(200.0, 72.0)
var life := 0.4
var _t := 0.0


func _ready() -> void:
	material = Fx.additive()


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / life
	var a := 1.0 - k
	var ring := PackedVector2Array()
	for i in 49:
		ring.append(Vector2.from_angle(TAU * i / 48.0) * radius * (0.5 + 0.5 * minf(1.0, k * 2.5)))
	draw_polyline(ring, Color(TEAL, 0.9 * a), 12.0 * a + 2.0, true)
	draw_texture_rect(Fx.soft_dot(), Rect2(-radius * 1.1, radius * 2.2), false, Color(TEAL, 0.5 * a))
	var rise := sin(minf(1.0, k * 1.4) * PI * 0.5)
	for i in 9:
		var x := (i - 4) / 4.5
		var base := Vector2(x * radius.x, radius.y * 0.5 * sqrt(1.0 - x * x) * (1.0 if i % 2 == 0 else -1.0))
		var top := base + Vector2(x * 40.0, -(330.0 - 220.0 * absf(x)) * rise)
		var half := Vector2(radius.x * 0.07 * a + 2.0, 0.0)
		draw_primitive(PackedVector2Array([base - half, top, base + half]),
			PackedColorArray([Color(TEAL, 0.65 * a), Color(PALE, 0.9 * a), Color(TEAL, 0.65 * a)]), PackedVector2Array())
