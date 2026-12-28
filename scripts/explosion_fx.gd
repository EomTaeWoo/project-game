extends Node2D
## 폭발(0.4초). 앞쪽에는 고리와 불꽃 갈래만 그려 캐릭터가 비쳐 보이게 하고,
## 넓은 빛은 Fx.glow가 장판보다 아래 레이어에 깐다.

var radius := 280.0
var life := 0.4
var _t := 0.0
var _angle := randf() * TAU


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / life
	var out := 1.0 - pow(1.0 - k, 3.0)
	var a := 1.0 - k
	var r := radius * (0.25 + 0.75 * out)
	draw_circle(Vector2.ZERO, r * 0.85, Color(1.0, 0.42, 0.21, 0.16 * a))
	draw_circle(Vector2.ZERO, r * 0.45, Color(1.0, 0.77, 0.24, 0.28 * a * a))
	for i in 14:
		var ang := _angle + TAU * i / 14.0
		var dir := Vector2(cos(ang), sin(ang))
		var side := dir.orthogonal() * r * 0.05 * a
		var tip := dir * r * (1.0 if i % 2 == 0 else 0.72)
		var col := Color(1.0, 0.77, 0.24, 0.6 * a)
		draw_primitive(PackedVector2Array([dir * r * 0.4 - side, tip, dir * r * 0.4 + side]),
			PackedColorArray([col, col, col]), PackedVector2Array())
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(1.0, 0.95, 0.69, 0.75 * a), 14.0 * a + 2.0)
