extends RefCounted
## 스킬 아이콘(임시 도형)과 쿨타임 표시. HUD 아이콘과 터치 버튼이 함께 쓴다.

const Data := preload("res://data/skill_data.gd")
const GOLD := Color("FFC53D")
const CYAN := Color("7FE7DC")
const MOON := Color("E8F4EF")


## 남은 시간 글자. 1초 미만은 소수 첫째 자리까지, 0보다 크면 "0.0"이 되지 않게 올림한다.
static func cooldown_text(cd: float) -> String:
	if cd <= 0.0:
		return ""
	return str(ceili(cd)) if cd > 0.9 else "%.1f" % (ceilf(cd * 10.0) / 10.0)


## r: 아이콘 반지름(가운데에서 끝까지)
static func symbol(ci: CanvasItem, skill: int, c: Vector2, r: float, alpha: float) -> void:
	match skill:
		Data.FLAME:
			_poly(ci, c, r, [Vector2(0, -0.8), Vector2(0.2, -0.25), Vector2(0.42, -0.42), Vector2(0.58, 0.25),
				Vector2(0.3, 0.72), Vector2(-0.3, 0.72), Vector2(-0.58, 0.25), Vector2(-0.3, -0.15)], Color(GOLD, alpha))
			_poly(ci, c, r, [Vector2(0, -0.05), Vector2(0.26, 0.35), Vector2(0.12, 0.66), Vector2(-0.12, 0.66),
				Vector2(-0.26, 0.35)], Color(1.0, 0.96, 0.8, alpha))
		Data.SHELL:
			for i in 8:
				var ray := Vector2.from_angle(TAU * i / 8.0)
				ci.draw_line(c + ray * r * 0.52, c + ray * r * 0.82, Color(GOLD, alpha), r * 0.13)
			ci.draw_circle(c, r * 0.42, Color(GOLD, alpha))
			ci.draw_circle(c, r * 0.22, Color(1.0, 0.96, 0.8, alpha))
		Data.SHOCK:
			_poly(ci, c, r, [Vector2(0.2, -0.82), Vector2(-0.45, 0.12), Vector2(-0.05, 0.12), Vector2(-0.2, 0.82),
				Vector2(0.45, -0.14), Vector2(0.05, -0.14)], Color(CYAN, alpha))
		Data.CRESCENT:
			var points: Array[Vector2] = []
			for i in 13:
				points.append(Vector2.from_angle(lerpf(-1.9, 1.9, i / 12.0)) * 0.76)
			for i in range(1, 12):
				points.append(Vector2(-0.32, 0.0) + Vector2.from_angle(lerpf(1.5, -1.5, i / 12.0)) * 0.72)
			_poly(ci, c, r, points, Color(MOON, alpha))
		Data.AWAKENING:
			var star: Array[Vector2] = []
			for i in 16:
				star.append(Vector2.from_angle(-PI * 0.5 + TAU * i / 16.0) * ([0.86, 0.3, 0.52, 0.3][i % 4] as float))
			_poly(ci, c, r, star, Color(GOLD, alpha))
			ci.draw_circle(c, r * 0.16, Color(1.0, 1.0, 1.0, alpha))


static func _poly(ci: CanvasItem, c: Vector2, r: float, points: Array[Vector2], color: Color) -> void:
	var out := PackedVector2Array()
	for p in points:
		out.append(c + p * r)
	ci.draw_colored_polygon(out, color)


## 남은 비율만큼의 어두운 오버레이. 12시에서 시작해 시계 방향으로 걷힌다. square면 정사각형을 채운다.
static func cooldown_shade(ci: CanvasItem, c: Vector2, r: float, ratio: float, square: bool) -> void:
	var shade := Color(0.0, 0.0, 0.0, 0.65)
	var colors := PackedColorArray([shade, shade, shade])
	var from := TAU * (1.0 - clampf(ratio, 0.0, 1.0))
	var step := TAU / 32.0
	while from < TAU - 0.0001:
		var to := minf(TAU, (floorf(from / step + 0.0001) + 1.0) * step)   # 눈금에 맞춰 나눠야 모서리가 잘리지 않는다
		ci.draw_primitive(PackedVector2Array([c, c + _edge(from, r, square), c + _edge(to, r, square)]), colors,
			PackedVector2Array())
		from = to


static func _edge(angle: float, r: float, square: bool) -> Vector2:
	var v := Vector2.from_angle(angle - PI * 0.5)
	return v * r / (maxf(absf(v.x), absf(v.y)) if square else 1.0)
