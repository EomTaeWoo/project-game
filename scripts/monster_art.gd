extends RefCounted
## 몬스터 임시 그림(오리지널 도형). 스프라이트 제작 전까지 코드로 그린다.
## 모두 오른쪽을 보는 모습으로 그리고 facing으로 뒤집는다. 빨강은 장판 전용이라 쓰지 않는다.

const Data := preload("res://data/monster_data.gd")
const GLOW := Color("7FE7DC")
const WARN := Color("FFC53D")


static func draw(m: Node2D, offset: Vector2, body: Color, line: Color, white: bool) -> void:
	var rise := 1.0
	if m.state == "spawn" and m.spawn_from == "portal":
		rise = clampf(m.state_time / Data.SPAWN_PORTAL_TIME, 0.02, 1.0)
		_portal(m, rise)
	var step := sin(m.walk_time * 11.0) if m.moving else 0.0
	m.draw_set_transform(Vector2(0.0, -m.height - absf(step) * 5.0) + offset,
		m._fall_dir * m._fall_amount() * PI * 0.5, Vector2(m.facing, rise))
	var wind := 0.0      # 0 → 1 예고 자세
	if m.state == "windup":
		wind = clampf(m.state_time / m.data.windup * 1.6, 0.0, 1.0)
	var eye := Color.WHITE if white else GLOW
	match m.kind:
		"melee":
			_melee(m, body, line, eye, wind, step)
		"ranged":
			_ranged(m, body, line, eye, wind, step)
		"heavy":
			_heavy(m, body, line, eye, wind, step, white)
	if wind > 0.0 and m.kind != "heavy":   # 덩치형은 장판이 예고를 대신한다
		m.draw_string(ThemeDB.fallback_font, Vector2(-30.0, -m.size.y - 26.0), "!",
			HORIZONTAL_ALIGNMENT_CENTER, 60.0, 64, WARN)


## 낫팔을 단 덤불 짐승
static func _melee(m: Node2D, body: Color, line: Color, eye: Color, wind: float, step: float) -> void:
	_box(m, Rect2(-34 + step * 9.0, -46, 20, 46), body.darkened(0.45), line)
	_box(m, Rect2(12 - step * 9.0, -46, 20, 46), body.darkened(0.35), line)
	_blob(m, PackedVector2Array([Vector2(-56, -60), Vector2(-48, -128), Vector2(-62, -158), Vector2(-20, -142),
		Vector2(2, -166), Vector2(18, -142), Vector2(48, -150), Vector2(46, -104), Vector2(54, -52), Vector2(0, -36)]),
		body, line)
	m.draw_circle(Vector2(26, -108), 10.0, eye)
	var angle := lerpf(0.35, -1.9, wind)
	if m.state == "strike":
		angle = lerpf(-1.4, 0.7, clampf(m.state_time / 0.08, 0.0, 1.0))
		m.draw_arc(Vector2(20, -84), 118.0, -1.3, angle, 16, Color(1.0, 1.0, 1.0, 0.6), 12.0)
	var hand := Vector2(20, -84) + Vector2.from_angle(angle) * 74.0
	m.draw_line(Vector2(20, -84), hand, line, 24.0)
	m.draw_line(Vector2(20, -84), hand, body.lightened(0.2), 15.0)
	var tip := hand + Vector2.from_angle(angle + 0.5) * 58.0
	_blob(m, PackedVector2Array([hand + Vector2.from_angle(angle - 1.4) * 14.0, tip,
		hand + Vector2.from_angle(angle + 1.7) * 14.0]), Color("d5deea"), line)


## 떠다니는 등불 술사
static func _ranged(m: Node2D, body: Color, line: Color, eye: Color, wind: float, step: float) -> void:
	var sway := sin(m.walk_time * 6.0) * 4.0 + step * 3.0
	_blob(m, PackedVector2Array([Vector2(-40 + sway, -6), Vector2(-34, -100), Vector2(-20, -136), Vector2(22, -136),
		Vector2(34, -100), Vector2(38 + sway, -10), Vector2(14, -24), Vector2(-10, -4)]), body, line)
	_blob(m, PackedVector2Array([Vector2(-42, -122), Vector2(-8, -178), Vector2(8, -168), Vector2(40, -122),
		Vector2(0, -108)]), body.lightened(0.15), line)
	m.draw_circle(Vector2(16, -124), 7.0, eye)
	var lamp := Vector2(58, -104 - wind * 34.0)
	m.draw_line(Vector2(18, -92), lamp, line, 14.0)
	m.draw_line(Vector2(18, -92), lamp, body.lightened(0.3), 7.0)
	var r := 14.0 + wind * 18.0
	m.draw_circle(lamp, r + 8.0, Color(0.78, 0.56, 1.0, 0.3))
	m.draw_circle(lamp, r, Color("C58CFF"))
	m.draw_circle(lamp, r * 0.5, Color("F3E6FF"))


## 이끼 낀 석상 거인. 두 주먹을 들어 올렸다가 내려찍는다.
static func _heavy(m: Node2D, body: Color, line: Color, eye: Color, wind: float, step: float, white: bool) -> void:
	var moss := Color.WHITE if white else Color("6C3483")
	_box(m, Rect2(-74 + step * 8.0, -74, 56, 74), body.darkened(0.35), line)
	_box(m, Rect2(18 - step * 8.0, -74, 56, 74), body.darkened(0.25), line)
	_blob(m, PackedVector2Array([Vector2(-78, -66), Vector2(-105, -190), Vector2(-70, -238), Vector2(74, -238),
		Vector2(105, -186), Vector2(78, -66)]), body, line)
	_blob(m, PackedVector2Array([Vector2(-104, -192), Vector2(-70, -240), Vector2(20, -240), Vector2(-14, -212),
		Vector2(-46, -214), Vector2(-64, -176)]), moss, line)
	_box(m, Rect2(14, -270, 66, 54), body.lightened(0.12), line)
	m.draw_rect(Rect2(44, -250, 34, 12), eye)
	m.draw_polyline(PackedVector2Array([Vector2(10, -190), Vector2(-8, -150), Vector2(16, -126), Vector2(2, -92)]),
		eye if wind > 0.0 else line, 5.0)   # 힘을 모으면 균열이 빛난다
	var fist := Vector2(100, -96).lerp(Vector2(40, -330), wind)
	if m.state == "strike":
		fist = Vector2(40, -330).lerp(Vector2(142, -34), clampf(m.state_time / 0.07, 0.0, 1.0))
	m.draw_line(Vector2(66, -190), fist, line, 52.0)
	m.draw_line(Vector2(66, -190), fist, body.lightened(0.08), 42.0)
	_box(m, Rect2(fist - Vector2(40, 34), Vector2(80, 68)), body.lightened(0.18), line)


static func _portal(m: Node2D, k: float) -> void:
	var open := sin(minf(1.0, k * 1.15) * PI * 0.5) * (1.0 if k < 0.8 else (1.0 - k) / 0.2)
	m.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
	var r: float = (m.half_width + 50.0) * open
	m.draw_circle(Vector2.ZERO, r, Color(0.43, 0.2, 0.51, 0.75))
	m.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, GLOW, 9.0)
	m.draw_arc(Vector2.ZERO, r * 0.62, k * 9.0, k * 9.0 + 4.0, 24, Color(1.0, 1.0, 1.0, 0.8), 6.0)


static func _box(m: CanvasItem, rect: Rect2, fill: Color, line: Color) -> void:
	m.draw_rect(rect.grow(4.0), line)
	m.draw_rect(rect, fill)


static func _blob(m: CanvasItem, pts: PackedVector2Array, fill: Color, line: Color) -> void:
	m.draw_colored_polygon(pts, fill)
	var ring := pts.duplicate()
	ring.append(pts[0])
	m.draw_polyline(ring, line, 6.0)
