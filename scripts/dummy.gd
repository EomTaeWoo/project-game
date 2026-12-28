extends Node2D
## 단계 0 전용 임시 몬스터 박스. Y-sort 확인용이며 단계 3에서 실제 몬스터로 교체한다.

@export var size := Vector2(130.0, 190.0)
@export var fill := Color("9B59B6")


func _draw() -> void:
	var rect := Rect2(Vector2(-size.x * 0.5, -size.y), size)
	draw_rect(rect.grow(4.0), Color("14121c"))
	draw_rect(rect, fill)
	draw_rect(Rect2(rect.position + Vector2(12, 24), Vector2(size.x - 24, 18)), fill.lightened(0.3))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(rect.position.x, rect.position.y + size.y * 0.6), "DUMMY",
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color.WHITE)
