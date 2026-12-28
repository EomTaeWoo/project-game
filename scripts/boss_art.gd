extends RefCounted
## 네임드·보스 그림(오리지널). 오른쪽을 보는 모습으로 그리고 facing으로 뒤집는다.
## warden / regent는 노드 상태를 읽지 않아 등장 컷인(boss_cutin.gd)에서도 같은 그림을 쓴다.
## 빨강은 장판 전용이라 쓰지 않는다.

const Rig := preload("res://scripts/rig.gd")
const Fx := preload("res://scripts/fx.gd")
const MonsterArt := preload("res://scripts/monster_art.gd")
const Data := preload("res://data/boss_data.gd")
const GLOW := Color("7FE7DC")
const BACK := MonsterArt.BACK


static func draw(m: Node2D, offset: Vector2) -> void:
	var rise := 1.0
	if m.state == "spawn":
		rise = clampf(m.state_time / 0.8, 0.02, 1.0)
		MonsterArt.portal(m, rise)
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
	elif m.state == "strike" and m.pattern in ["slam", "chain", "flood"]:   # 내려친 뒤의 빈틈
		lean = 0.14 * maxf(0.0, 1.0 - m.state_time / 0.5)
	var thrust: bool = m.pattern == "charge" and (m.state == "windup" or m.dashing())
	Rig.draw_with_reflection(MonsterArt.stand(m, offset, rise, absf(step) * 5.0, lean), _figure.bind(m, wind, step, thrust))
	m.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _figure(base: Transform2D, m: Node2D, wind: float, step: float, thrust: bool) -> void:
	if m.kind == "named":
		warden(m, base, m.anim_time, wind, step, thrust)
	else:
		regent(m, base, m.anim_time, wind, step, thrust, m.phase == 1)


## 가시덤불 갑옷의 파수꾼. 긴 가시창을 겨눠 돌진한다.
static func warden(m: CanvasItem, base: Transform2D, time: float, wind: float, step: float, thrust: bool) -> void:
	Rig.begin(base, Rig.tint)
	var breath := sin(time * 2.0)
	var y := breath * 2.0
	var spread := 0.35 * wind if thrust else 0.0
	Rig.part(m, "warden", "cape", Rig.at(Vector2(-6.0, -190.0 + y), 0.04 + sin(time * 2.6) * 0.04 + absf(step) * 0.12 + spread * 0.8))
	Rig.part(m, "warden", "leg", Rig.at(Vector2(-24.0, -86.0), step * 0.45 + spread), BACK)
	Rig.part(m, "warden", "shoulder", Rig.at(Vector2(52.0, -178.0 + y), 0.0, Vector2(-0.9, 0.9)), BACK)
	Rig.part(m, "warden", "leg", Rig.at(Vector2(24.0, -86.0), -step * 0.45 - spread))
	Rig.part(m, "warden", "torso", Rig.at(Vector2(0.0, -92.0 + y * 0.5), 0.0, Vector2(1.0, 1.0 + breath * 0.012)))
	Rig.part(m, "warden", "head", Rig.at(Vector2(4.0, -196.0 + y), breath * 0.02))
	var hand := Vector2(78.0, -128.0 + y).lerp(Vector2(30.0, -132.0) if thrust else Vector2(64.0, -190.0), wind)
	var angle := lerpf(-1.1, -0.02, wind) if thrust else lerpf(-1.1, -1.55, wind)
	Rig.part(m, "warden", "spear", Rig.at(hand, angle))
	Rig.limb(m, "warden", "arm", Vector2(-34.0, -164.0 + y), hand, 70.0)
	Rig.part(m, "warden", "shoulder", Rig.at(Vector2(-42.0, -176.0 + y)))


## 달과 조수를 다스리는 섭정. 초승달 관과 긴 망토, 달고리 지팡이. 2단계에는 몸의 무늬와 고리가 빛난다.
static func regent(m: CanvasItem, base: Transform2D, time: float, wind: float, step: float, thrust: bool, awake: bool) -> void:
	Rig.begin(base, Rig.tint)
	var breath := sin(time * 1.8)
	var y := breath * 3.0
	if awake and not Rig.mirrored:   # 등 뒤의 달빛 고리
		m.draw_set_transform_matrix(base)
		var center := Vector2(-4.0, -270.0 + y)
		Fx.dot(m, center, 250.0, Color(GLOW, 0.38))
		m.draw_arc(center, 146.0, 0.0, TAU, 56, Color(GLOW, 0.8), 7.0, true)
		for i in 12:
			var way := Vector2.from_angle(time * 0.5 + TAU * i / 12.0)
			m.draw_line(center + way * 156.0, center + way * (176.0 if i % 3 else 196.0), Color(GLOW, 0.8), 6.0, true)
	var sway := step * 0.06 + sin(time * 2.2) * 0.025
	Rig.part(m, "regent", "cape", Transform2D(0.03 + sway, Vector2.ONE, 0.0, Vector2(-4.0, -250.0 + y)))
	var robe := Transform2D(0.0, Vector2.ONE, sway * 1.4, Vector2(0.0, -246.0 + y))
	Rig.part(m, "regent", "robe", robe)
	if awake:
		Rig.part(m, "regent", "trim", robe, Color(1.0, 1.0, 1.0, 0.8 + 0.2 * sin(time * 5.0)))
	Rig.part(m, "regent", "shoulder", Rig.at(Vector2(0.0, -248.0 + y)))
	Rig.part(m, "regent", "head", Rig.at(Vector2(4.0, -276.0 + y), breath * 0.015 - 0.05 * wind))
	var hand := Vector2(98.0, -168.0 + y).lerp(Vector2(76.0, -186.0) if thrust else Vector2(88.0, -292.0), wind)
	var staff := Rig.at(hand, lerpf(-1.4, -0.05 if thrust else -1.57, wind))
	if not Rig.mirrored:
		m.draw_set_transform_matrix(base * staff)
		Fx.dot(m, Vector2(160.0, 0.0), 60.0 + 90.0 * wind, Color(GLOW, 0.35 + 0.5 * wind))
	Rig.part(m, "regent", "staff", staff)
	Rig.limb(m, "regent", "arm", Vector2(48.0, -228.0 + y), hand, 84.0)
