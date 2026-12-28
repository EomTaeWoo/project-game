extends Node2D
## 터치 버튼 그림(기본공격·일시정지·스킬·각성기). 스킬 버튼은 쿨타임 동안 어두운 오버레이가 시계 방향으로 걷힌다.

const Data := preload("res://data/skill_data.gd")
const Icon := preload("res://scripts/skill_icon.gd")
const UiText := preload("res://scripts/ui_text.gd")
const GOLD := Icon.GOLD
const CYAN := Icon.CYAN

var pressed := false
var radius := 115.0
var label := "ATK"
var caption := ""
var skill := -1          # -1 = 스킬이 아닌 버튼, 그 외 Data.SKILLS 번호


func _process(_delta: float) -> void:
	if skill >= 0:
		queue_redraw()


func _draw() -> void:
	var r := radius * (0.92 if pressed else 1.0)
	var col := GOLD if skill < 0 else CYAN
	draw_circle(Vector2.ZERO, r, Color(col, 0.32 if pressed else 0.16))
	if skill < 0:
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, col, 5.0)
		draw_string(ThemeDB.fallback_font, Vector2(-r, 16), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 48, Color.WHITE)
		return
	var skills: Node = get_tree().get_first_node_in_group("player").skills
	var ready: bool = skills.block_reason(skill) == ""
	var cd: float = skills.cooldowns[skill]
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(col, 1.0 if ready else 0.35), 5.0)
	if Data.SKILLS[skill].needs_gauge:   # 각성기: 게이지가 테두리를 따라 찬다
		draw_arc(Vector2.ZERO, r + 9.0, -PI * 0.5, -PI * 0.5 + TAU * skills.gauge / Data.GAUGE_MAX, 64, GOLD, 8.0)
	var alpha := 1.0 if ready or cd > 0.0 else 0.45
	Icon.symbol(self, skill, Vector2(0.0, -6.0), r * 0.62, alpha)
	if cd > 0.0:
		Icon.cooldown_shade(self, Vector2.ZERO, r, cd / Data.SKILLS[skill].cooldown, false)
		UiText.draw(self, Icon.cooldown_text(cd), Vector2(-r, 12.0), r * 2.0, 48, Color.WHITE)
	UiText.draw(self, label, Vector2(-r - 4.0, -r * 0.55), 40.0, 30, Color(GOLD, alpha))
	UiText.draw(self, caption, Vector2(-r, r * 0.72), r * 2.0, 18, Color(1.0, 1.0, 1.0, alpha))
