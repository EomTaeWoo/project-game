extends Node2D
## 붉은 위험 장판. #E63946은 이 예고 전용 색이다. 씬에서 z_index = -5(그림자 아래)로 둔다.
## 그림과 모양(contains)만 담당한다. 피해와 치우기는 장판을 만든 쪽(monster.gd, boss.gd)이 한다.
## progress(0~1)를 주면 안쪽이 차오르며, 가득 차는 순간이 타격 순간이다.
## shape: ellipse(radius) / rect(원점에서 length만큼 앞으로, 위아래 depth) / flood(area 전체, 원점의 radius 타원만 안전)

const FILL := Color("E63946")
const SAFE := Color("7FE7DC")
const SEGMENTS := 48

@export var radius := Vector2(230.0, 80.0)
var shape := "ellipse"
var length := 0.0      # rect: 부호가 방향(음수 = 왼쪽)
var depth := 0.0
var area := Rect2()    # flood: 덮는 범위(월드 좌표)
var progress := -1.0   # -1 = 차오름 표시 없음
var _t := 0.0


## 발 위치(월드 좌표)가 위험한 자리인가. 그려진 테두리와 똑같이 본다.
func contains(pos: Vector2) -> bool:
	var at := pos - position
	match shape:
		"rect":
			return at.x * signf(length) >= 0.0 and absf(at.x) <= absf(length) and absf(at.y) <= depth
		"flood":
			return area.has_point(pos) and (at / radius).length_squared() > 1.0
	return (at / radius).length_squared() <= 1.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 8.0)
	match shape:
		"rect":
			_draw_rect_zone(pulse)
		"flood":
			_draw_flood(pulse)
		_:
			_draw_ellipse(pulse)


func _ellipse_points() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in SEGMENTS + 1:
		pts.append(Vector2.from_angle(TAU * i / SEGMENTS) * radius)
	return pts


func _draw_ellipse(pulse: float) -> void:
	var pts := _ellipse_points()
	draw_colored_polygon(pts.slice(0, SEGMENTS), Color(FILL, 0.45))
	if progress > 0.02:
		var inner := pts.slice(0, SEGMENTS)
		for i in inner.size():
			inner[i] *= minf(progress, 1.0)
		draw_colored_polygon(inner, Color(FILL, 0.55))
	_draw_border(pts, pulse)


func _draw_rect_zone(pulse: float) -> void:
	var box := Rect2(minf(0.0, length), -depth, absf(length), depth * 2.0)
	draw_rect(box, Color(FILL, 0.45))
	if progress > 0.0:
		var filled := length * minf(progress, 1.0)
		draw_rect(Rect2(minf(0.0, filled), -depth, absf(filled), depth * 2.0), Color(FILL, 0.55))
	var way := signf(length)
	for i in int(absf(length) / 180.0):   # 돌진 방향 화살표
		var x := way * (110.0 + 180.0 * i)
		draw_polyline(PackedVector2Array([Vector2(x - way * 22.0, -depth * 0.45), Vector2(x + way * 22.0, 0.0),
			Vector2(x - way * 22.0, depth * 0.45)]), Color(1.0, 1.0, 1.0, 0.35 + 0.25 * pulse), 8.0)
	_draw_border(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end,
		Vector2(box.position.x, box.end.y), box.position]), pulse)


func _draw_flood(pulse: float) -> void:
	var red := Color(FILL, 0.4 + 0.35 * clampf(progress, 0.0, 1.0))
	var box := Rect2(area.position - position, area.size)
	# 안전지대를 감싸는 네모의 바깥 네 면
	draw_rect(Rect2(box.position, Vector2(box.size.x, maxf(0.0, -radius.y - box.position.y))), red)
	draw_rect(Rect2(box.position.x, radius.y, box.size.x, maxf(0.0, box.end.y - radius.y)), red)
	draw_rect(Rect2(box.position.x, -radius.y, -radius.x - box.position.x, radius.y * 2.0), red)
	draw_rect(Rect2(radius.x, -radius.y, box.end.x - radius.x, radius.y * 2.0), red)
	# 네모와 타원 사이
	var pts := _ellipse_points()
	var colors := PackedColorArray([red, red, red])
	for i in SEGMENTS:
		var a := _to_box(pts[i])
		var b := _to_box(pts[i + 1])
		draw_primitive(PackedVector2Array([pts[i], a, b]), colors, PackedVector2Array())
		draw_primitive(PackedVector2Array([pts[i], b, pts[i + 1]]), colors, PackedVector2Array())
	_draw_border(pts, pulse)
	var inner := pts.duplicate()
	for i in inner.size():
		inner[i] *= 0.86
	draw_colored_polygon(inner.slice(0, SEGMENTS), Color(SAFE, 0.22 + 0.12 * pulse))
	draw_polyline(inner, SAFE, 8.0)
	var font := ThemeDB.fallback_font
	draw_string_outline(font, Vector2(-100.0, 16.0), "SAFE", HORIZONTAL_ALIGNMENT_CENTER, 200.0, 46, 10, Color.BLACK)
	draw_string(font, Vector2(-100.0, 16.0), "SAFE", HORIZONTAL_ALIGNMENT_CENTER, 200.0, 46, SAFE)


## 타원 위의 점을 같은 방향으로 늘려 감싸는 네모 위로 옮긴다.
func _to_box(p: Vector2) -> Vector2:
	return p / maxf(absf(p.x) / radius.x, absf(p.y) / radius.y)


func _draw_border(pts: PackedVector2Array, pulse: float) -> void:
	draw_polyline(pts, FILL, 14.0)
	draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.7 + 0.3 * pulse), 5.0 + 2.0 * pulse)
