extends Node2D
## 화염 방사 그림(판정은 player_skills.gd). 플레이어를 따라다니고, 발동이 끝나면 잦아들며 사라진다.
## 노란 코어에서 주황 끝으로 번진다. 뒤가 비쳐 보이도록 알파를 낮게 유지하고 순수한 빨강은 쓰지 않는다.

const Fx := preload("res://scripts/fx.gd")
const PUFFS := 56
const FADE := 0.18
const HEIGHT := 122.0

var player: Node2D
var reach := 470.0
var _t := 0.0
var _fade := 0.0


func _ready() -> void:
	material = Fx.additive()
	_follow()


func _process(delta: float) -> void:
	_t += delta
	if player.skills.current != 0 or player.skills.phase() != "active":
		_fade += delta
		if _fade >= FADE:
			queue_free()
			return
	_follow()
	queue_redraw()


func _follow() -> void:
	position = player.position
	scale.x = player.facing


func _draw() -> void:
	var power := (1.0 - _fade / FADE) * minf(1.0, _t / 0.1)
	var dot := Fx.soft_dot()
	for i in PUFFS:
		var seed_v := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var k := fposmod(_t * 2.4 + float(i) / PUFFS, 1.0)
		var spread := lerpf(4.0, 92.0, k) * (seed_v * 2.0 - 1.0)
		var p := Vector2(118.0 + k * (reach - 118.0), -HEIGHT + spread - 34.0 * k * k + sin(_t * 18.0 + i) * 8.0 * k)
		var col := Color("FFD25A").lerp(Color("FF9A30"), minf(1.0, k * 2.2)).lerp(Color("FF7A1E"), k)
		var r := lerpf(24.0, 92.0, k)
		# 진행 방향으로 늘어난 불꽃 혀
		draw_set_transform(p, (seed_v - 0.5) * 0.9 * k, Vector2(1.5 - 0.4 * k, 0.75))
		draw_texture_rect(dot, Rect2(-r, -r, r * 2.0, r * 2.0), false, Color(col, (0.26 - 0.06 * k) * minf(1.0, (1.0 - k) / 0.2) * power))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 7:   # 노란 코어
		var x := 124.0 + i * 36.0
		var r := 26.0 - i * 2.0 + sin(_t * 40.0 + i) * 3.0
		draw_texture_rect(dot, Rect2(x - r * 1.6, -HEIGHT - r, r * 3.2, r * 2.0), false, Color(1.0, 0.9, 0.5, (0.6 - i * 0.07) * power))
	for i in 9:   # 튀는 불티
		var k := fposmod(_t * 1.9 + i * 0.111, 1.0)
		var at := Vector2(150.0 + k * reach, -HEIGHT + sin(i * 5.1) * 90.0 * k - 70.0 * k * k)
		draw_circle(at, 4.5 * (1.0 - k) + 1.0, Color(1.0, 0.85, 0.45, (1.0 - k) * power))
