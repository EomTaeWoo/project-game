extends Node2D
## 폭발의 넓은 빛. 배경 위, 장판(z -5) 아래에 깔아서 장판과 캐릭터 실루엣을 가리지 않는다.

const Fx := preload("res://scripts/fx.gd")

var radius := 300.0
var color := Color("FFC53D")
var life := 0.4
var _t := 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = -6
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
	var r := radius * (0.6 + 0.6 * k)
	draw_texture_rect(Fx.soft_dot(), Rect2(-r, -r, r * 2.0, r * 2.0), false, Color(color, 0.8 * (1.0 - k)))
