extends Node2D
## 플레이어 그림(오리지널 SD 달빛 포수). 조각(assets/sprites/player.svg)을 관절마다 돌려 모션을 만든다.
## 원점은 발바닥 중앙, 오른쪽을 바라보는 모습. 좌우 반전·넘어짐은 부모가 scale.x와 rotation으로 처리한다.

const Rig := preload("res://scripts/rig.gd")
const Fx := preload("res://scripts/fx.gd")
const Combat := preload("res://data/combat_data.gd")
const Data := preload("res://data/skill_data.gd")
const SLASH := Color("CBB6FF")   # 휘두르는 궤적(달빛 보라)
const SHOULDER := Vector2(12.0, -122.0)

var moving := false
var attack_step := -1      # -1 = 공격 안 함, 0~2 = 3연타 단계
var attack_time := 0.0
var skill := -1            # -1 = 스킬 안 씀, 그 외 Data.SKILLS 번호
var skill_time := 0.0
var hurt := false          # 맞았거나 넘어진 표정
var fall := 0.0            # 0 = 서 있음, 1 = 누움
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if Rig.reflection <= 0.0 or fall > 0.0 or get_parent() is Control:
		_figure(Transform2D.IDENTITY)
		return
	var flip := Transform2D(0.0, Vector2(1.0, -Rig.REFLECT_SQUASH), 0.0, Vector2.ZERO)
	Rig.mirrored = true
	_figure(transform.affine_inverse() * flip * transform, Color(0.6, 0.9, 1.0, Rig.REFLECT_ALPHA * Rig.reflection))
	Rig.mirrored = false
	_figure(Transform2D.IDENTITY)


func _figure(base: Transform2D, tint := Color.WHITE) -> void:
	Rig.begin(base, tint)
	var stride := sin(_time * 12.0) if moving else 0.0
	var breath := sin(_time * 2.6)
	var bob := absf(cos(_time * 12.0)) * 7.0 if moving else breath * 1.8
	var pose := _attack_pose() if skill < 0 else _skill_pose()
	var lean: float = pose.lean + (0.08 if moving else 0.0) - (0.14 if hurt else 0.0)
	var sway := stride * 0.18 + breath * 0.06 - (0.45 if moving else 0.0) - fall * 0.5
	var up := Rig.at(Vector2(0.0, -72.0 - bob), lean)          # 허리 위쪽 전체
	var crouch: float = pose.crouch
	# 다리: 벌어진 자세(공격·스킬)일수록 앞뒤로 디딘다
	_part("leg", Rig.at(Vector2(-13.0, -74.0 + maxf(0.0, -stride) * -8.0), -stride * 0.55 + crouch * 0.4 + fall * 0.25), Color(0.72, 0.72, 0.82))
	_part("tail", up * Rig.at(Vector2(-30.0, -132.0), 0.12 - sway * 0.9))
	_part("scarf", up * Rig.at(Vector2(-14.0, -76.0), sway * 1.3 + sin(_time * 7.0) * 0.06))
	_part("leg", Rig.at(Vector2(13.0, -74.0 + maxf(0.0, stride) * -8.0), stride * 0.55 - crouch * 0.45 - fall * 0.15))
	_part("body", up * Rig.at(Vector2.ZERO, 0.0, Vector2(1.0 - breath * 0.008, 1.0 + breath * 0.012)))
	_part("collar", up * Rig.at(Vector2(2.0, -78.0)))
	var face := "head_hurt" if hurt or fall > 0.0 else ("head_attack" if attack_step >= 0 or skill >= 0 else "head")
	_part(face, up * Rig.at(Vector2(4.0, -78.0), -lean * 0.6 - fall * 0.2 + breath * 0.015))
	var grip: Transform2D = up * Rig.at(SHOULDER + Vector2(pose.push, 72.0), pose.angle + fall * 0.5)
	if pose.arc and not Rig.mirrored:
		draw_set_transform_matrix(base * up * Rig.at(SHOULDER + Vector2(0.0, 72.0)))
		Fx.slash(self, 168.0, 58.0, pose.from, pose.angle, SLASH)
	_part("cannon", grip)
	_part("arm", up * Rig.at(Vector2(-10.0 + pose.push * 0.6, -62.0), pose.angle * 0.7))
	if pose.blast > 0.0 and not Rig.mirrored:   # 포구 폭발(3타·스킬)
		draw_set_transform_matrix(base * grip)
		var c: Color = pose.color
		Fx.dot(self, Vector2(116.0, 0.0), 120.0 * pose.blast, Color(c, 0.75 * pose.blast))
		Fx.dot(self, Vector2(114.0, 0.0), 58.0 * pose.blast, Color(1.0, 0.97, 0.85, pose.blast))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _part(part_name: String, local: Transform2D, tint := Color.WHITE) -> void:
	Rig.part(self, "player", part_name, local, tint)


func _rest() -> Dictionary:
	return {"angle": 0.04, "push": 0.0, "arc": false, "from": 0.0, "blast": 0.0, "lean": 0.0, "crouch": 0.0,
		"color": Color("FFC53D")}


## 공격 단계별 중화기 각도/밀기/궤적. 판정 시간(active) 동안 궤적과 포구 폭발을 그린다.
func _attack_pose() -> Dictionary:
	var pose := _rest()
	if attack_step < 0:
		return pose
	var a: Dictionary = Combat.COMBO[attack_step]
	var swing := clampf((attack_time - a.startup * 0.5) / (a.startup * 0.5 + a.active), 0.0, 1.0)
	var active: bool = attack_time >= a.startup and attack_time <= a.startup + a.active + 0.05
	pose.crouch = 0.9
	match attack_step:
		0:   # 위에서 아래로 내려치기
			pose.from = -1.2
			pose.angle = lerpf(-1.2, 0.6, swing)
			pose.lean = lerpf(-0.16, 0.2, swing)
		1:   # 아래에서 위로 올려치기
			pose.from = 0.7
			pose.angle = lerpf(0.7, -1.0, swing)
			pose.lean = lerpf(0.2, -0.12, swing)
		2:   # 앞으로 내지르며 근접 포격
			pose.angle = 0.0
			pose.push = lerpf(-24.0, 40.0, swing)
			pose.lean = lerpf(-0.18, 0.2, swing)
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
	var pose := _rest()
	pose.crouch = 1.0 - back
	if skill == Data.SHOCK:
		pose.color = Color("7FE7DC")
	elif skill == Data.CRESCENT:
		pose.color = Color("B58CFF")
	var raised := -1.2 if skill == Data.SHOCK else -0.35   # 충격파는 포신을 치켜든다
	if after < 0.0:
		pose.angle = raised * charge
		pose.blast = 0.5 * charge
		pose.lean = -0.12 * charge
	elif skill == Data.FLAME:
		var firing: bool = after < s.active
		pose.push = -8.0 + sin(skill_time * 60.0) * 3.0 if firing else 0.0
		pose.lean = 0.08 if firing else 0.0
		pose.crouch = 1.0 if firing else 0.0
	else:
		pose.angle = (0.5 if skill == Data.SHOCK else 0.0) * (1.0 - back)
		pose.push = -45.0 * (1.0 - back)
		pose.lean = -0.2 * (1.0 - back)
		pose.blast = maxf(0.0, 1.0 - after / 0.15)
	return pose
