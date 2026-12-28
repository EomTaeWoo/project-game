extends RefCounted
## 몬스터 그림(오리지널). 조각(assets/sprites)을 관절마다 돌려 대기·이동·공격·피격·다운 모션을 만든다.
## 모두 오른쪽을 보는 모습으로 그리고 facing으로 뒤집는다. 빨강은 장판 전용이라 쓰지 않는다.

const Rig := preload("res://scripts/rig.gd")
const Fx := preload("res://scripts/fx.gd")
const Data := preload("res://data/monster_data.gd")
const GLOW := Color("7FE7DC")
const WARN := Color("FFC53D")
const BACK := Color(0.68, 0.68, 0.8)      # 몸 뒤쪽 팔다리


static func draw(m: Node2D, offset: Vector2) -> void:
	var rise := 1.0
	if m.state == "spawn" and m.spawn_from == "portal":
		rise = clampf(m.state_time / Data.SPAWN_PORTAL_TIME, 0.02, 1.0)
		portal(m, rise)
	var step := sin(m.walk_time * 11.0) if m.moving else 0.0
	var wind := 0.0      # 0 → 1 예고 자세
	if m.state == "windup":
		wind = clampf(m.state_time / m.data.windup * 1.6, 0.0, 1.0)
	Rig.draw_with_reflection(stand(m, offset, rise, absf(step) * 5.0), _figure.bind(m, wind, step))
	if wind > 0.0 and m.kind != "heavy":   # 덩치형은 장판이 예고를 대신한다
		m.draw_set_transform(Vector2(0.0, -m.size.y - 44.0 - 8.0 * sin(wind * PI)))
		_alert(m)
	m.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _figure(base: Transform2D, m: Node2D, wind: float, step: float) -> void:
	Rig.begin(base, Rig.tint)
	match m.kind:
		"melee":
			_melee(m, base, wind, step)
		"ranged":
			_ranged(m, base, wind, step)
		"heavy":
			_heavy(m, base, wind, step)


## 몸 전체의 변환: 떠오른 높이, 밀려난 방향으로 넘어짐, 피격 때 뒤로 젖힘, 좌우 반전
static func stand(m: Node2D, offset: Vector2, rise := 1.0, bob := 0.0, lean := 0.0) -> Transform2D:
	var fall: float = m._fall_amount()
	if m.state == "hitstun":
		fall = 0.13
	return Transform2D(m._fall_dir * fall * PI * 0.5 + m.facing * lean, Vector2(m.facing, rise), 0.0,
		Vector2(0.0, -m.height - bob - fall * 26.0) + offset)


## 느낌표: 곧 공격한다
static func _alert(m: CanvasItem) -> void:
	m.draw_colored_polygon(PackedVector2Array([Vector2(-13, -48), Vector2(13, -48), Vector2(8, -8), Vector2(-8, -8)]), Color("14121c"))
	m.draw_circle(Vector2(0, 6), 11.0, Color("14121c"))
	m.draw_colored_polygon(PackedVector2Array([Vector2(-8, -44), Vector2(8, -44), Vector2(5, -12), Vector2(-5, -12)]), WARN)
	m.draw_circle(Vector2(0, 6), 7.0, WARN)


## 낫팔 덤불 짐승
static func _melee(m: Node2D, base: Transform2D, wind: float, step: float) -> void:
	var breath := sin(m.anim_time * 3.2)
	var struck: bool = m.state == "strike"
	var lunge := 14.0 if struck else -10.0 * wind
	var limp: float = m._fall_amount()
	for leg in [[-36.0, 1.0, BACK], [22.0, -1.0, BACK], [-20.0, -1.0, Color.WHITE], [38.0, 1.0, Color.WHITE]]:
		Rig.part(m, "melee", "leg", Rig.at(Vector2(leg[0], -46.0), leg[1] * step * 0.55 + limp * leg[1] * 0.6), leg[2])
	var angle := lerpf(0.35, -1.9, wind) + breath * 0.05
	if struck:
		angle = lerpf(-1.9, 0.7, clampf(m.state_time / 0.08, 0.0, 1.0))
	elif m.state == "hitstun" or limp > 0.0:
		angle = 1.1
	var body := Rig.at(Vector2(lunge, -36.0), -0.10 * wind + (0.12 if struck else 0.0), Vector2(1.0, 1.0 + breath * 0.02))
	Rig.part(m, "melee", "arm", body * Rig.at(Vector2(30.0, -44.0), angle + 0.35, Vector2(0.9, 0.9)), BACK)
	Rig.part(m, "melee", "body", body)
	if struck and not Rig.mirrored:
		m.draw_set_transform_matrix(base * body * Rig.at(Vector2(6.0, -34.0)))
		Fx.slash(m, 158.0, 46.0, -1.9, angle, Color(1.0, 1.0, 1.0, 0.8 * maxf(0.0, 1.0 - m.state_time / 0.25)))
	Rig.part(m, "melee", "arm", body * Rig.at(Vector2(6.0, -34.0), angle))


## 떠다니는 등불 술사
static func _ranged(m: Node2D, base: Transform2D, wind: float, step: float) -> void:
	var hover := sin(m.anim_time * 2.4) * 5.0
	var limp: float = m._fall_amount()
	var kick := 0.12 if m.state == "strike" else 0.0
	var body := Rig.at(Vector2(0.0, -16.0 + hover * (1.0 - limp)), step * 0.05 - 0.08 * wind + kick, Vector2(0.94, 0.94))
	var hand := Vector2(58.0, -74.0 - wind * 40.0 + hover * 0.4)
	Rig.part(m, "ranged", "robe", body * Transform2D(0.0, Vector2.ONE, step * 0.12 + sin(m.anim_time * 3.0) * 0.05, Vector2.ZERO))
	Rig.part(m, "ranged", "hood", body * Rig.at(Vector2(2.0, -92.0), sin(m.anim_time * 2.4 + 0.8) * 0.04 - limp * 0.4))
	var staff := body * Rig.at(hand, 0.06 + 0.12 * wind + kick * 2.0 + limp * 0.7)
	if not Rig.mirrored:
		m.draw_set_transform_matrix(base * staff)
		Fx.dot(m, Vector2(34.0, -56.0), 60.0 + 70.0 * wind, Color(0.77, 0.55, 1.0, 0.45 + 0.4 * wind))
	Rig.part(m, "ranged", "staff", staff)
	Rig.limb(m, "ranged", "arm", (body * Vector2(16.0, -84.0)), body * hand, 44.0)


## 이끼 낀 석상 거인. 두 주먹을 들어 올렸다가 내려찍는다.
static func _heavy(m: Node2D, base: Transform2D, wind: float, step: float) -> void:
	var breath := sin(m.anim_time * 1.8)
	var down := clampf(m.state_time / 0.07, 0.0, 1.0) if m.state == "strike" else 0.0
	var limp: float = m._fall_amount()
	var fist := Vector2(104.0, -92.0 + breath * 4.0).lerp(Vector2(48.0, -326.0), wind)
	if m.state == "strike":
		fist = Vector2(48.0, -326.0).lerp(Vector2(142.0, -40.0), down)
	var torso := Rig.at(Vector2(8.0 * down, -72.0 + 12.0 * down + breath * 2.0), step * 0.04 - 0.10 * wind + 0.2 * down)
	Rig.part(m, "heavy", "leg", Rig.at(Vector2(-42.0, -76.0), step * 0.3 + limp * 0.2), BACK)
	_heavy_arm(m, torso * Vector2(-60.0, -112.0), fist + Vector2(-150.0 + 118.0 * maxf(wind, down), 6.0), BACK)
	Rig.part(m, "heavy", "leg", Rig.at(Vector2(42.0, -76.0), -step * 0.3 - limp * 0.15))
	Rig.part(m, "heavy", "torso", torso)
	Rig.part(m, "heavy", "cracks", torso * Rig.at(Vector2(4.0, -6.0)), Color(1.0, 1.0, 1.0, 0.25 + 0.75 * maxf(wind, down)))   # 힘을 모으면 균열이 빛난다
	Rig.part(m, "heavy", "head", torso * Rig.at(Vector2(38.0, -156.0), breath * 0.02 + 0.1 * wind))
	_heavy_arm(m, torso * Vector2(70.0, -114.0), fist, Color.WHITE)


static func _heavy_arm(m: Node2D, shoulder: Vector2, fist: Vector2, tint: Color) -> void:
	Rig.limb(m, "heavy", "arm", shoulder, fist, 112.0, tint)
	Rig.part(m, "heavy", "fist", Rig.at(fist), tint)


## 등장 포털
static func portal(m: Node2D, k: float) -> void:
	var open := sin(minf(1.0, k * 1.15) * PI * 0.5) * (1.0 if k < 0.8 else (1.0 - k) / 0.2)
	m.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
	var r: float = (m.half_width + 50.0) * open
	Fx.dot(m, Vector2.ZERO, r * 1.7, Color(0.61, 0.49, 0.87, 0.7))
	m.draw_circle(Vector2.ZERO, r, Color(0.2, 0.11, 0.36, 0.85))
	m.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, GLOW, 9.0, true)
	for i in 3:
		var a := k * 9.0 + TAU * i / 3.0
		m.draw_arc(Vector2.ZERO, r * (0.75 - 0.18 * i), a, a + 2.4, 16, Color(0.85, 0.76, 1.0, 0.85), 6.0, true)
