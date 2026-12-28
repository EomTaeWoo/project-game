extends Node2D
## 원거리형 몬스터의 투사체. 원점은 바닥 위치(깊이 판정 기준)이고 탄은 HEIGHT만큼 위에 그린다.
## 같은 라인의 플레이어에게 닿으면 사라진다. 무적인 플레이어는 그냥 지나간다.

const Fx := preload("res://scripts/fx.gd")
const Hit := preload("res://scripts/hit_resolver.gd")
const Shadow := preload("res://scripts/shadow.gd")
const Room := preload("res://scripts/room_config.gd")

const HEIGHT := 112.0
const RADIUS := 22.0
const TOUCH_X := 46.0

var player: Node2D
var data: Dictionary
var dir := 1
var _travelled := 0.0


func _ready() -> void:
	var shadow := Shadow.new()
	shadow.radius = Vector2(30.0, 9.0)
	shadow.z_as_relative = false
	shadow.z_index = -1
	add_child(shadow)


func _physics_process(delta: float) -> void:
	var step: float = data.projectile.speed * delta
	position.x += dir * step
	_travelled += step
	queue_redraw()
	if absf(player.position.x - position.x) <= TOUCH_X and Hit.same_line(player, position.y) \
			and player.take_hit(dir, data.attack):
		queue_free()
	elif _travelled >= data.projectile.range or position.x < 0.0 or position.x > Room.width:
		queue_free()


func _draw() -> void:
	var c := Vector2(0.0, -HEIGHT)
	for i in 4:
		var k := float(i + 1) / 4.0
		Fx.dot(self, c + Vector2(-dir * 80.0 * k, sin(_travelled * 0.04 + i) * 6.0), RADIUS * (1.9 - 1.1 * k),
			Color(0.72, 0.45, 1.0, 0.8 * (1.0 - k) + 0.1))
	Fx.dot(self, c, RADIUS * 2.6, Color(0.77, 0.55, 1.0, 0.55))
	draw_circle(c, RADIUS + 4.0, Color("14121c"))
	draw_circle(c, RADIUS, Color("C58CFF"))
	draw_circle(c, RADIUS * 0.55, Color("F3E6FF"))
