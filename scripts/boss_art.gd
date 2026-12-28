extends RefCounted
## 네임드·보스 임시 그림(오리지널 도형). 오른쪽을 보는 모습으로 그리고 facing으로 뒤집는다.
## warden / regent는 노드 상태를 읽지 않아 등장 컷인(boss_cutin.gd)에서도 같은 그림을 쓴다.
## 빨강은 장판 전용이라 쓰지 않는다.

const MonsterArt := preload("res://scripts/monster_art.gd")
const Data := preload("res://data/boss_data.gd")
const GLOW := Color("7FE7DC")
const GOLD := Color("FFC53D")
const PALE := Color("E8F4EF")


static func draw(m: Node2D, offset: Vector2, body: Color, line: Color, white: bool) -> void:
	var rise := 1.0
	if m.state == "spawn":
		rise = clampf(m.state_time / 0.8, 0.02, 1.0)
		MonsterArt._portal(m, rise)
	var step := sin(m.walk_time * 9.0) if m.moving else 0.0
	var wind := 0.0       # 0 → 1 예고 자세
	if m.state == "windup":
		wind = clampf(m.state_time / 0.45, 0.0, 1.0)
	elif m.state == "transition":
		wind = sin(clampf(m.state_time / Data.TRANSITION_TIME, 0.0, 1.0) * PI)
	var lean := 0.0
	if m.dashing():
		lean = 0.3
		wind = 1.0       # 창끝을 앞으로 겨눈 채
	elif m.state == "windup" and m.pattern == "charge":
		lean = -0.12 * wind
	m.draw_set_transform(Vector2(0.0, -m.height - absf(step) * 5.0) + offset,
		m.facing * m._fall_dir * m._fall_amount() * PI * 0.5 + lean, Vector2(m.facing, rise))   # 좌우 반전이 회전도 뒤집는다
	var thrust: bool = m.pattern == "charge" and (m.state == "windup" or m.dashing())
	if m.kind == "named":
		warden(m, body, line, white, wind, step, thrust)
	else:
		regent(m, body, line, white, wind, step, thrust, m.phase == 1)


## 가시덤불 갑옷의 파수꾼. 긴 가시창을 겨눠 돌진한다.
static func warden(m: CanvasItem, body: Color, line: Color, white: bool, wind: float, step: float, thrust: bool) -> void:
	var vine := Color.WHITE if white else Color("6C3483")
	var steel := Color.WHITE if white else Color("8792A6")
	MonsterArt._box(m, Rect2(-52 + step * 10.0, -84, 38, 84), body.darkened(0.45), line)
	MonsterArt._box(m, Rect2(14 - step * 10.0, -84, 38, 84), body.darkened(0.35), line)
	MonsterArt._blob(m, PackedVector2Array([Vector2(-60, -78), Vector2(-78, -172), Vector2(-34, -196), Vector2(40, -196),
		Vector2(74, -168), Vector2(58, -78)]), body, line)
	for i in 3:   # 몸을 감은 덩굴
		m.draw_line(Vector2(-66, -102 - i * 30.0), Vector2(64, -122 - i * 28.0), vine, 9.0)
	for side in [-1.0, 1.0]:   # 어깨 가시
		MonsterArt._blob(m, PackedVector2Array([Vector2(side * 38, -190), Vector2(side * 96, -232), Vector2(side * 88, -160)]),
			vine, line)
	MonsterArt._blob(m, PackedVector2Array([Vector2(-34, -196), Vector2(-38, -236), Vector2(0, -262), Vector2(40, -236),
		Vector2(38, -196)]), steel, line)
	m.draw_rect(Rect2(4, -230, 34, 9), GLOW)
	var hand := Vector2(56, -140).lerp(Vector2(20, -150), wind)
	var angle := lerpf(-1.1, -0.02, wind) if thrust else lerpf(-1.1, -1.55, wind)
	_spear(m, hand, angle, 210.0, line, steel, vine)


static func _spear(m: CanvasItem, hand: Vector2, angle: float, reach: float, line: Color, steel: Color, wrap: Color) -> void:
	var way := Vector2.from_angle(angle)
	m.draw_line(hand - way * 90.0, hand + way * reach, line, 20.0)
	m.draw_line(hand - way * 86.0, hand + way * reach, wrap, 11.0)
	var tip := hand + way * reach
	MonsterArt._blob(m, PackedVector2Array([tip + way.orthogonal() * 22.0, tip + way * 74.0, tip - way.orthogonal() * 22.0,
		tip - way * 14.0]), steel, line)


## 달과 조수를 다스리는 섭정. 초승달 관과 긴 망토, 달고리 지팡이. 2단계에는 몸의 무늬와 고리가 빛난다.
static func regent(m: CanvasItem, body: Color, line: Color, white: bool, wind: float, step: float, thrust: bool,
		awake: bool) -> void:
	var trim := Color.WHITE if white else (GLOW if awake else Color("9FB4D8"))
	var cloth := Color.WHITE if white else Color("1D8F85")
	if awake:   # 등 뒤의 달빛 고리
		m.draw_circle(Vector2(-6, -236), 128.0, Color(GLOW, 0.10))
		m.draw_arc(Vector2(-6, -236), 128.0, 0.0, TAU, 48, Color(GLOW, 0.75), 7.0)
	var sway := step * 12.0
	MonsterArt._blob(m, PackedVector2Array([Vector2(-60, -250), Vector2(-122 - sway, -14), Vector2(-74 - sway, -30),
		Vector2(-40 - sway, -4), Vector2(0, -34), Vector2(30, -250)]), cloth, line)                    # 망토
	MonsterArt._blob(m, PackedVector2Array([Vector2(-58, -250), Vector2(-74 + sway, -10), Vector2(-20, 0),
		Vector2(36, -2), Vector2(78 + sway, -14), Vector2(58, -250)]), body, line)                     # 긴 옷
	m.draw_polyline(PackedVector2Array([Vector2(0, -236), Vector2(-14, -160), Vector2(12, -96), Vector2(0, -20)]), trim, 8.0)
	m.draw_polyline(PackedVector2Array([Vector2(-68 + sway, -30), Vector2(0, -44), Vector2(72 + sway, -32)]), trim, 7.0)
	MonsterArt._blob(m, PackedVector2Array([Vector2(-96, -236), Vector2(-52, -276), Vector2(52, -276), Vector2(94, -236),
		Vector2(50, -218), Vector2(-52, -218)]), body.lightened(0.18), line)                             # 어깨
	m.draw_circle(Vector2(6, -300), 40.0, line)
	m.draw_circle(Vector2(6, -300), 34.0, PALE if not white else Color.WHITE)
	m.draw_circle(Vector2(20, -302), 6.0, line)
	m.draw_line(Vector2(12, -314), Vector2(32, -310), line, 5.0)
	m.draw_arc(Vector2(4, -346), 36.0, 0.25, PI - 0.25, 20, line, 18.0)                                 # 초승달 관
	m.draw_arc(Vector2(4, -346), 36.0, 0.25, PI - 0.25, 20, GOLD, 10.0)
	var hand := Vector2(88, -170).lerp(Vector2(66, -190) if thrust else Vector2(70, -300), wind)
	var way := Vector2.from_angle(lerpf(-1.4, -0.05 if thrust else -1.57, wind))
	m.draw_line(Vector2(62, -240), hand, line, 34.0)
	m.draw_line(Vector2(62, -240), hand, body.lightened(0.1), 24.0)
	m.draw_line(hand - way * 150.0, hand + way * 120.0, line, 18.0)
	m.draw_line(hand - way * 146.0, hand + way * 120.0, trim, 9.0)
	var ring := hand + way * 158.0
	m.draw_arc(ring, 38.0, 0.0, TAU, 32, line, 19.0)
	m.draw_arc(ring, 38.0, 0.0, TAU, 32, GOLD, 10.0)
	m.draw_circle(ring, 12.0 + 12.0 * wind, Color(GLOW, 0.5 + 0.5 * wind))
