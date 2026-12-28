extends Node2D
## 대형 폭발탄. 원점은 바닥 위치(깊이 판정 기준)이고 탄은 HEIGHT만큼 위에 그린다.
## 같은 라인의 적에게 닿거나, 최대 거리·방 경계에 이르면 폭발한다.

const Fx := preload("res://scripts/fx.gd")
const Hit := preload("res://scripts/hit_resolver.gd")
const Room := preload("res://scripts/room_config.gd")
const Shadow := preload("res://scripts/shadow.gd")

const HEIGHT := 125.0
const RADIUS := 34.0

var player: Node2D
var skill: Dictionary
var dir := 1
var _travelled := 0.0


func _ready() -> void:
	var shadow := Shadow.new()
	shadow.radius = Vector2(44.0, 13.0)
	shadow.z_as_relative = false
	shadow.z_index = -1
	add_child(shadow)
	position.x += dir * 80.0   # 겹쳐 선 적도 첫 프레임에 닿는 거리


func _physics_process(delta: float) -> void:
	var step: float = skill.speed * delta
	position.x += dir * step
	_travelled += step
	queue_redraw()
	var at_edge := position.x <= Room.EDGE_MARGIN or position.x >= Room.width - Room.EDGE_MARGIN
	if at_edge or _travelled >= skill.range or _touches_enemy():
		_explode()


func _touches_enemy() -> bool:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.can_be_hit() and Hit.same_line(enemy, position.y) \
				and absf(enemy.position.x - position.x) <= enemy.half_width + RADIUS:
			return true
	return false


func _explode() -> void:
	Fx.explosion(get_tree(), position + Vector2(0.0, -80.0), skill.radius.x, 45)
	Fx.shake(get_tree(), skill.shake)
	Hit.strike_area(player, position, skill.radius, skill.hit)
	queue_free()


func _draw() -> void:
	var c := Vector2(0.0, -HEIGHT)
	for i in 5:   # 뒤로 늘어지는 불꼬리
		var k := float(i + 1) / 5.0
		Fx.dot(self, c + Vector2(-dir * 120.0 * k, sin(_travelled * 0.05 + i) * 9.0), RADIUS * (1.9 - 1.1 * k),
			Color(1.0, 0.55 + 0.35 * (1.0 - k), 0.21, 0.85 * (1.0 - k) + 0.12))
	Fx.dot(self, c, RADIUS * 2.6, Color(1.0, 0.65, 0.25, 0.7))
	draw_circle(c, RADIUS + 4.0, Color("14121c"), true, -1.0, true)
	draw_circle(c, RADIUS, Color("FF8A35"))
	draw_circle(c, RADIUS * 0.72, Color("FFC53D"))
	draw_circle(c + Vector2(dir * 6.0, -4.0), RADIUS * 0.4, Color("FFF3B0"))
