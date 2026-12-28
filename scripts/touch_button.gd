extends Node2D
## 터치 기본공격 버튼 그림.

const RADIUS := 115.0

var pressed := false


func _draw() -> void:
	var r := RADIUS * (0.92 if pressed else 1.0)
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.77, 0.24, 0.32 if pressed else 0.16))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color("FFC53D"), 5.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(-r, 16), "ATK", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 48, Color.WHITE)
