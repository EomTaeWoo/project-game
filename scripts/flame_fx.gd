extends Node2D
## 화염 방사 그림(판정은 player_skills.gd). 플레이어를 따라다니고, 발동이 끝나면 잦아들며 사라진다.
## 뒤가 비쳐 보이도록 알파를 낮게 유지한다(장판·캐릭터 실루엣 규칙). 순수한 빨강은 쓰지 않는다.

const PUFFS := 48
const FADE := 0.18
const HEIGHT := 128.0

var player: Node2D
var reach := 470.0
var _t := 0.0
var _fade := 0.0


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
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
	for i in PUFFS:
		var seed_v := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var k := fposmod(_t * 2.4 + float(i) / PUFFS, 1.0)
		var spread := lerpf(6.0, 88.0, k) * (seed_v * 2.0 - 1.0)
		var p := Vector2(110.0 + k * (reach - 110.0), -HEIGHT + spread + sin(_t * 18.0 + i) * 6.0 * k)
		var col := Color("FFF3B0").lerp(Color("FFC53D"), minf(1.0, k * 2.5)).lerp(Color("FF6B35"), k)
		draw_circle(p, lerpf(15.0, 50.0, k), Color(col, (0.3 - 0.12 * k) * minf(1.0, (1.0 - k) / 0.15) * power))
	for i in 5:   # 중심 불줄기
		draw_circle(Vector2(118.0 + i * 34.0, -HEIGHT), 17.0 - i * 2.0, Color(1.0, 0.95, 0.69, 0.4 * power))
