extends Node2D
## 터치 버튼 그림(기본공격·스킬·각성기). 스킬 버튼은 쿨타임 동안 어두운 오버레이가 시계 방향으로 걷힌다.

const Data := preload("res://data/skill_data.gd")
const GOLD := Color("FFC53D")
const CYAN := Color("7FE7DC")

var pressed := false
var radius := 115.0
var label := "ATK"
var caption := ""
var skill := -1          # -1 = 기본공격, 그 외 Data.SKILLS 번호


func _process(_delta: float) -> void:
	if skill >= 0:
		queue_redraw()


func _draw() -> void:
	var r := radius * (0.92 if pressed else 1.0)
	var col := GOLD if skill < 0 else CYAN
	var font := ThemeDB.fallback_font
	draw_circle(Vector2.ZERO, r, Color(col, 0.32 if pressed else 0.16))
	if skill < 0:
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, col, 5.0)
		draw_string(font, Vector2(-r, 16), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 48, Color.WHITE)
		return
	var skills: Node = get_tree().get_first_node_in_group("player").skills
	var ready: bool = skills.block_reason(skill) == ""
	var cd: float = skills.cooldowns[skill]
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(col, 1.0 if ready else 0.35), 5.0)
	if Data.SKILLS[skill].needs_gauge:   # 각성기: 게이지가 테두리를 따라 찬다
		draw_arc(Vector2.ZERO, r + 9.0, -PI * 0.5, -PI * 0.5 + TAU * skills.gauge / Data.GAUGE_MAX, 64, GOLD, 8.0)
	if cd > 0.0:
		_draw_cooldown(r, cd / Data.SKILLS[skill].cooldown)
	var text := label if cd <= 0.0 else ("%.1f" % cd if cd < 1.0 else str(ceili(cd)))
	var white := Color(1.0, 1.0, 1.0, 1.0 if ready or cd > 0.0 else 0.45)
	draw_string_outline(font, Vector2(-r, 12), text, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 44, 8, Color.BLACK)
	draw_string(font, Vector2(-r, 12), text, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 44, white)
	draw_string(font, Vector2(-r, 40), caption, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 18, white)


## 남은 비율만큼의 부채꼴. 12시에서 시작해 시계 방향으로 걷힌다.
func _draw_cooldown(r: float, ratio: float) -> void:
	var shade := Color(0.0, 0.0, 0.0, 0.6)
	var from := -PI * 0.5 + TAU * (1.0 - ratio)
	for i in 32:
		var a := Vector2.from_angle(lerpf(from, PI * 1.5, i / 32.0)) * r
		var b := Vector2.from_angle(lerpf(from, PI * 1.5, (i + 1) / 32.0)) * r
		draw_primitive(PackedVector2Array([Vector2.ZERO, a, b]), PackedColorArray([shade, shade, shade]),
			PackedVector2Array())
