extends Node2D
## 임시 플레이어 그림(오리지널 SD 사수 실루엣). 스프라이트 제작 전까지 코드로 그린다.
## 원점은 발바닥 중앙, 오른쪽을 바라보는 모습. 좌우 반전은 부모가 scale.x로 처리한다.

const OUTLINE := Color("14121c")
const COAT := Color("2EC4B6")
const COAT_DARK := Color("1d8f85")
const SKIN := Color("f2d6bd")
const HAIR := Color("6C3483")
const CANNON := Color("565D6D")
const GLOW := Color("FFC53D")

const Combat := preload("res://data/combat_data.gd")
const Data := preload("res://data/skill_data.gd")
const SLASH := Color(0.498, 0.906, 0.863)   # 달빛 청록 궤적

var moving := false
var attack_step := -1      # -1 = 공격 안 함, 0~2 = 3연타 단계
var attack_time := 0.0
var skill := -1            # -1 = 스킬 안 씀, 그 외 Data.SKILLS 번호
var skill_time := 0.0
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var step := sin(_time * 12.0) if moving else 0.0
	var bob := absf(step) * 6.0 if moving else sin(_time * 2.5) * 2.0
	# 다리
	_box(Rect2(-26 + step * 10.0, -70, 22, 70), Color("2a2f3b"))
	_box(Rect2(4 - step * 10.0, -70, 22, 70), Color("323846"))
	# 몸통(코트)
	_box(Rect2(-36, -150 - bob, 72, 86), COAT)
	_box(Rect2(-36, -150 - bob, 18, 86), COAT_DARK)
	# 머리(2.5등신이라 크게)
	var head := Vector2(4, -196 - bob)
	draw_circle(head, 50.0, OUTLINE)
	draw_circle(head, 45.0, SKIN)
	draw_colored_polygon(_half_disc(head + Vector2(-4, -6), 49.0), HAIR)   # 앞머리(위쪽 반원)
	draw_circle(head + Vector2(-38, 4), 16.0, HAIR)                        # 뒷머리
	draw_circle(head + Vector2(22, 8), 6.0, OUTLINE)    # 눈: 바라보는 방향 표시
	draw_line(head + Vector2(18, 26), head + Vector2(30, 24), OUTLINE, 3.0)
	# 어깨에 멘 중화기(몸보다 크게 과장). 공격 단계마다 각도를 바꿔 휘두른다.
	var pose := _attack_pose() if skill < 0 else _skill_pose()
	var shoulder := Vector2(10, -138 - bob)
	if pose.arc:
		_draw_arc(shoulder, pose)
	draw_set_transform(shoulder + Vector2(pose.push, 0), pose.angle, Vector2.ONE)
	var cannon := Rect2(-80, -20, 170, 42)
	_box(cannon, CANNON)
	_box(Rect2(cannon.end.x - 14, cannon.position.y - 6, 26, 58), Color("3A3F4B"))
	draw_rect(Rect2(cannon.position.x + 40, cannon.position.y + 16, 50, 14), GLOW)
	if pose.blast > 0.0:   # 포구 폭발(3타·스킬)
		var muzzle := Vector2(cannon.end.x + 18, 1)
		draw_circle(muzzle, 46.0 * pose.blast, Color(1.0, 0.77, 0.24, 0.55 * pose.blast))
		draw_circle(muzzle, 26.0 * pose.blast, Color(1.0, 0.95, 0.69, 0.9 * pose.blast))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 공격 단계별 중화기 각도/밀기/궤적. 판정 시간(active) 동안 궤적과 포구 폭발을 그린다.
func _attack_pose() -> Dictionary:
	var pose := {"angle": 0.0, "push": 0.0, "arc": false, "from": 0.0, "blast": 0.0}
	if attack_step < 0:
		return pose
	var a: Dictionary = Combat.COMBO[attack_step]
	var swing := clampf((attack_time - a.startup * 0.5) / (a.startup * 0.5 + a.active), 0.0, 1.0)
	var active: bool = attack_time >= a.startup and attack_time <= a.startup + a.active + 0.05
	match attack_step:
		0:   # 위에서 아래로 내려치기
			pose.from = -0.9
			pose.angle = lerpf(-0.9, 0.6, swing)
		1:   # 아래에서 위로 올려치기
			pose.from = 0.7
			pose.angle = lerpf(0.7, -0.8, swing)
		2:   # 앞으로 내지르며 근접 포격
			pose.angle = 0.0
			pose.push = 40.0 * swing
			if active:
				pose.blast = 1.0 - clampf((attack_time - a.startup) / (a.active + 0.05), 0.0, 1.0)
	pose.arc = active and attack_step < 2
	return pose


## 스킬 자세: 선딜에 포신을 들고 빛을 모으고, 발동 순간 뒤로 밀렸다가 후딜에 돌아온다.
func _skill_pose() -> Dictionary:
	var s: Dictionary = Data.SKILLS[skill]
	var charge := clampf(skill_time / s.startup, 0.0, 1.0)
	var after: float = skill_time - s.startup
	var back := clampf(after / (s.active + s.recovery), 0.0, 1.0)
	var pose := {"angle": 0.0, "push": 0.0, "arc": false, "from": 0.0, "blast": 0.0}
	var raised := -1.2 if skill == Data.SHOCK else -0.35   # 충격파는 포신을 치켜든다
	if after < 0.0:
		pose.angle = raised * charge
		pose.blast = 0.5 * charge
	elif skill == Data.FLAME:
		pose.push = -8.0 + sin(skill_time * 60.0) * 3.0 if after < s.active else 0.0
	else:
		pose.angle = (0.5 if skill == Data.SHOCK else 0.0) * (1.0 - back)
		pose.push = -45.0 * (1.0 - back)
		pose.blast = maxf(0.0, 1.0 - after / 0.15)
	return pose


func _draw_arc(center: Vector2, pose: Dictionary) -> void:
	var lo := minf(pose.from, pose.angle)
	var hi := maxf(pose.from, pose.angle)
	draw_arc(center, 150.0, lo, hi, 24, Color(SLASH, 0.35), 26.0)
	draw_arc(center, 160.0, lo, hi, 24, Color(1, 1, 1, 0.9), 5.0)


func _box(rect: Rect2, fill: Color) -> void:
	draw_rect(rect.grow(4.0), OUTLINE)
	draw_rect(rect, fill)


func _half_disc(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts
