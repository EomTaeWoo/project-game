extends Node2D
## 붉은 위험 장판(타원). #E63946은 이 예고 전용 색이다. 씬에서 z_index = -5(그림자 아래)로 둔다.
## 그림만 담당한다. 피해 판정과 치우기는 장판을 만든 쪽(monster.gd)이 한다.
## progress(0~1)를 주면 안쪽이 차오르며, 가득 차는 순간이 타격 순간이다.

const FILL := Color("E63946")

@export var radius := Vector2(230.0, 80.0)
var progress := -1.0   # -1 = 차오름 표시 없음
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var pts := PackedVector2Array()
	for i in 49:
		var a := TAU * i / 48.0
		pts.append(Vector2(cos(a) * radius.x, sin(a) * radius.y))
	var pulse := 0.5 + 0.5 * sin(_t * 8.0)
	draw_colored_polygon(pts.slice(0, 48), Color(FILL, 0.45))
	if progress > 0.02:
		var inner := pts.slice(0, 48)
		for i in inner.size():
			inner[i] *= minf(progress, 1.0)
		draw_colored_polygon(inner, Color(FILL, 0.55))
	draw_polyline(pts, FILL, 14.0)
	draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.7 + 0.3 * pulse), 5.0 + 2.0 * pulse)
