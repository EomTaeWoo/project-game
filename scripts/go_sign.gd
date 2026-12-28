extends Node2D
## 방 클리어 안내(HUD). mode: ""(숨김) / "go"(다음 방 화살표) / "end"(마지막 방: 보스방 입구 도착)

const GOLD := Color("FFC53D")
const DARK := Color("14121c")

var mode := "":
	set(value):
		mode = value
		visible = mode != ""
		_t = 0.0
var _t := 0.0


func _ready() -> void:
	visible = mode != ""


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if mode == "go":
		var x := absf(sin(_t * 5.0)) * 26.0
		var arrow := PackedVector2Array([Vector2(110, -34), Vector2(190, -34), Vector2(190, -80), Vector2(290, 0),
			Vector2(190, 80), Vector2(190, 34), Vector2(110, 34)])
		for i in arrow.size():
			arrow[i].x += x
		draw_colored_polygon(arrow, GOLD)
		arrow.append(arrow[0])
		draw_polyline(arrow, DARK, 10.0)
		_text("GO", Vector2(-120, 44), 210.0, 130)
	elif mode == "end":
		_text("ALL ROOMS CLEAR", Vector2(-500, 0), 1000.0, 84)
		_text("BOSS GATE AHEAD - COMING NEXT", Vector2(-500, 60), 1000.0, 38)


func _text(text: String, at: Vector2, w: float, font_size: int) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, 18, DARK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, GOLD)
