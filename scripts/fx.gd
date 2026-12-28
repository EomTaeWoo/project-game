extends RefCounted
## 이펙트/데미지 숫자 생성 도우미. 레이어 규칙: 캐릭터 < 이펙트(z 10) < 데미지 숫자(z 20) < HUD.

const FloatingText := preload("res://scripts/floating_text.gd")
const HitSpark := preload("res://scripts/hit_spark.gd")
const Data := preload("res://data/skill_data.gd")

static var _dot: GradientTexture2D
static var _add: CanvasItemMaterial

const CRIT_COLOR := Color("FFD60A")
const COUNTER_COLOR := Color("7FE7DC")
const BACK_COLOR := Color("FFC53D")
const DOT_SIZE := 64


static func number(tree: SceneTree, pos: Vector2, value: int, crit: bool) -> void:
	var t := FloatingText.new()
	t.text = str(value)
	t.color = CRIT_COLOR if crit else Color.WHITE
	t.font_size = 72 if crit else 48
	t.pop = crit
	t.position = pos
	add(tree, "damage_numbers", t)


## 플레이어가 받은 피해. 적에게 준 피해(흰색·노란색)와 구분되게 보라색으로 표시한다.
static func hurt_number(tree: SceneTree, pos: Vector2, value: int) -> void:
	var t := FloatingText.new()
	t.text = "-%d" % value
	t.color = Color("D9A6FF")
	t.font_size = 48
	t.position = pos
	add(tree, "damage_numbers", t)


static func callout(tree: SceneTree, pos: Vector2, text: String) -> void:
	var t := FloatingText.new()
	t.text = text
	t.color = COUNTER_COLOR if text == "카운터" else BACK_COLOR
	t.font_size = 48
	t.life = 0.8
	t.rise = 40.0
	t.pop = true
	t.position = pos
	add(tree, "damage_numbers", t)


static func spark(tree: SceneTree, pos: Vector2, strong: bool) -> void:
	var s := HitSpark.new()
	s.radius = 70.0 if strong else 44.0
	s.position = pos
	add(tree, "effects", s)


## 스킬을 쓸 수 없는 이유 등 짧은 안내
static func notice(tree: SceneTree, pos: Vector2, text: String) -> void:
	var t := FloatingText.new()
	t.text = text
	t.color = Color("B8C4D6")
	t.font_size = 36
	t.life = 0.6
	t.rise = 24.0
	t.position = pos
	add(tree, "damage_numbers", t)


## 화염 폭발: 바닥 빛 + 고리 + 불꽃/연기 파티클
static func explosion(tree: SceneTree, pos: Vector2, radius: float, sparks: int) -> void:
	Sound.play("explosion", clampf(280.0 / radius, 0.6, 1.3))   # 큰 폭발일수록 낮게
	glow(tree, pos, radius * 1.3, Color("FFC53D"))
	var e: Node2D = load("res://scripts/explosion_fx.gd").new()
	e.radius = radius
	e.position = pos
	e.modulate.a = 1.0 / (1.0 + 0.4 * tree.get_nodes_in_group("explosions").size())   # 겹칠수록 옅게: 장판 테두리가 묻히지 않게
	e.add_to_group("explosions")
	add(tree, "effects", e)
	burst(tree, pos, sparks, Color("FFC53D"), radius * 2.6, 16.0, true)
	burst(tree, pos, 10, Color(0.34, 0.36, 0.43, 0.16), radius * 0.8, 90.0, false)


static func shock(tree: SceneTree, pos: Vector2, radius: Vector2) -> void:
	glow(tree, pos, radius.x, Color("2EC4B6"))
	var e: Node2D = load("res://scripts/shock_fx.gd").new()
	e.radius = radius
	e.position = pos
	add(tree, "effects", e)
	burst(tree, pos + Vector2(0.0, -80.0), 24, Color("7FE7DC"), 700.0, 12.0, true)


static func glow(tree: SceneTree, pos: Vector2, radius: float, color: Color) -> void:
	var g: Node2D = load("res://scripts/glow_fx.gd").new()
	g.radius = radius
	g.color = color
	g.position = pos
	add(tree, "effects", g)


static func shake(tree: SceneTree, amplitude: float) -> void:
	tree.call_group("screen_shake", "add_shake", amplitude)


## 한 번 터지는 파티클. 살아 있는 총량이 PARTICLE_BUDGET을 넘지 않게 개수를 줄인다.
static func burst(tree: SceneTree, pos: Vector2, amount: int, color: Color, speed: float, size: float,
		additive: bool) -> void:
	amount = mini(amount, Data.PARTICLE_BUDGET - live_particles(tree))
	if amount <= 0:
		return
	var p := CPUParticles2D.new()
	p.add_to_group("fx_particles")
	p.position = pos
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.4
	p.direction = Vector2.UP
	p.spread = 180.0
	p.gravity = Vector2(0.0, 500.0) if additive else Vector2(0.0, -200.0)
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.texture = soft_dot()
	p.scale_amount_min = size * 0.5 / DOT_SIZE
	p.scale_amount_max = size * 1.5 / DOT_SIZE
	p.color = color
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	p.color_ramp = fade
	if additive:
		p.material = additive()
	p.finished.connect(p.queue_free)
	add(tree, "effects", p)
	p.emitting = true


static func live_particles(tree: SceneTree) -> int:
	var total := 0
	for p in tree.get_nodes_in_group("fx_particles"):
		total += p.amount
	return total


## 가산 블렌딩 재질(이펙트 공용). 하나를 함께 써야 그리기가 묶인다.
static func additive() -> CanvasItemMaterial:
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add


## 가장자리가 부드러운 흰 점(파티클·바닥 빛 공용)
static func soft_dot() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.width = DOT_SIZE
		_dot.height = DOT_SIZE
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
	return _dot


## 부드러운 빛 하나. draw_circle보다 싸고(한 텍스처로 묶임) 가장자리가 번진다.
static func dot(ci: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	ci.draw_texture_rect(soft_dot(), Rect2(at.x - r, at.y - r, r * 2.0, r * 2.0), false, color)


## 휘두른 궤적: from에서 to로 갈수록 두껍고 진해지는 초승달 띠. 원점이 회전 중심.
static func slash(ci: CanvasItem, r: float, thick: float, from: float, to: float, color: Color) -> void:
	const N := 14
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in N + 1:
		var k := float(i) / N
		pts.append(Vector2.from_angle(lerpf(from, to, k)) * r)
		cols.append(Color(color.lightened(0.6 * k), color.a * k))
	for i in range(N, -1, -1):
		var k := float(i) / N
		pts.append(Vector2.from_angle(lerpf(from, to, k)) * (r - thick * sin(k * PI * 0.62) - 1.0))
		cols.append(Color(color, 0.0))
	if absf(to - from) > 0.05:
		ci.draw_polygon(pts, cols)


## group 레이어(effects / damage_numbers / cutin)에 붙인다.
static func add(tree: SceneTree, group: String, node: Node) -> void:
	var layer := tree.get_first_node_in_group(group)
	if layer:
		layer.add_child(node)
	else:
		node.free()
