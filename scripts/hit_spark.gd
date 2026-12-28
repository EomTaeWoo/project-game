extends Node2D
## 타격 지점의 짧은 불꽃(0.15초). 가산 블렌딩.

var radius := 44.0
var life := 0.15
var _t := 0.0
var _angle := 0.0


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	_angle = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / life
	var r := radius * (0.5 + 0.8 * k)
	var a := 1.0 - k
	for i in 8:
		var ang := _angle + TAU * float(i) / 8.0
		var dir := Vector2(cos(ang), sin(ang))
		var len := r if i % 2 == 0 else r * 0.55
		draw_line(dir * r * 0.25, dir * len, Color(1.0, 0.95, 0.75, a), 5.0 * a + 1.0)
	draw_circle(Vector2.ZERO, 14.0 * a + 2.0, Color(1.0, 1.0, 1.0, a))
