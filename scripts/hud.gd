extends Node2D
## 플레이어 HUD: 왼쪽 아래 체력·마나·각성 게이지, 오른쪽 아래 스킬 아이콘 5개, 오른쪽 위 방 번호와 경과 시간.
## 값을 따로 저장하지 않고 매 프레임 플레이어에게서 읽는다(shown은 이번 프레임에 그린 값).
## 터치 버튼이 보이는 동안에는 같은 아이콘·쿨타임을 버튼이 보여 주므로 아이콘 줄은 숨긴다.

const Data := preload("res://data/skill_data.gd")
const Combat := preload("res://data/combat_data.gd")
const Icon := preload("res://scripts/skill_icon.gd")
const UiText := preload("res://scripts/ui_text.gd")

const HP_BAR := Rect2(40.0, 980.0, 480.0, 34.0)
const MP_BAR := Rect2(40.0, 1019.0, 400.0, 26.0)
const GAUGE_BAR := Rect2(40.0, 1050.0, 400.0, 20.0)
const HP_COLOR := Color("4FBF67")
const MP_COLOR := Color("3D7BE0")
const EMPTY := Color(0.04, 0.05, 0.1, 0.85)
const ICON := 64.0
const ICON_GAP := 16.0
const ICON_RIGHT := 1880.0
const ICON_Y := 1036.0          # 아이콘 줄의 가운데 높이

var shown := {}

@onready var player: Node2D = $"../../World/Player"
@onready var rooms: Node = $"../../Rooms"
@onready var touch: CanvasLayer = $"../../TouchControls"


func _process(_delta: float) -> void:
	shown = read()
	queue_redraw()


func read() -> Dictionary:
	var skills: Node = player.skills
	var out := {
		"hp": player.hp, "hp_text": "%d / %d" % [player.hp, Combat.PLAYER_HP],
		"mp": skills.mp, "mp_text": "%d / %d" % [skills.mp, Data.MP_MAX],   # 내림: 보이는 만큼은 꼭 쓸 수 있다
		"gauge": skills.gauge, "gauge_text": "%d%%" % (skills.gauge * 100.0 / Data.GAUGE_MAX),
		"cooldowns": skills.cooldowns.duplicate(), "cooldown_texts": [], "ready": [],
		"room_text": "ROOM %d/%d    %s" % [rooms.index + 1, rooms.Data.ROOMS.size(), UiText.clock(rooms.elapsed)] \
			if rooms.enabled else "",
	}
	for i in Data.SKILLS.size():
		out.cooldown_texts.append(Icon.cooldown_text(skills.cooldowns[i]))
		out.ready.append(skills.block_reason(i) == "")
	return out


func _draw() -> void:
	if shown.is_empty():
		return
	_bar(HP_BAR, float(shown.hp) / Combat.PLAYER_HP, HP_COLOR, "HP", shown.hp_text, 28)
	_bar(MP_BAR, shown.mp / Data.MP_MAX, MP_COLOR, "MP", shown.mp_text, 23)
	var full: bool = shown.gauge >= Data.GAUGE_MAX
	_bar(GAUGE_BAR, shown.gauge / Data.GAUGE_MAX, Icon.GOLD, "AWAKEN", "READY" if full else shown.gauge_text, 18)
	UiText.draw(self, shown.room_text, Vector2(1380.0, 141.0), 500.0, 28, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	if not touch.visible:
		for i in Data.SKILLS.size():
			_icon(i, icon_center(i))


func _bar(rect: Rect2, ratio: float, color: Color, caption: String, text: String, font_size: int) -> void:
	draw_rect(rect, EMPTY)
	var fill := Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y))
	draw_rect(fill, color)
	draw_rect(Rect2(fill.position, Vector2(fill.size.x, fill.size.y * 0.35)), Color(1.0, 1.0, 1.0, 0.18))
	draw_rect(rect, Color.WHITE, false, 3.0)
	var base := rect.position + Vector2(12.0, rect.size.y * 0.5 + font_size * 0.36)
	UiText.draw(self, caption, base, -1.0, font_size, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	UiText.draw(self, text, base, rect.size.x - 24.0, font_size, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)


static func icon_center(i: int) -> Vector2:
	return Vector2(ICON_RIGHT - ICON * 0.5 - (Data.SKILLS.size() - 1 - i) * (ICON + ICON_GAP), ICON_Y)


func _icon(i: int, c: Vector2) -> void:
	var half := ICON * 0.5
	var rect := Rect2(c - Vector2.ONE * half, Vector2.ONE * ICON)
	var s: Dictionary = Data.SKILLS[i]
	var cd: float = shown.cooldowns[i]
	draw_rect(rect, Color("1B2A4A"))
	Icon.symbol(self, i, c, half * 0.92, 1.0 if shown.ready[i] or cd > 0.0 else 0.35)
	if cd > 0.0:
		Icon.cooldown_shade(self, c, half, cd / s.cooldown, true)
	draw_rect(rect, (Icon.GOLD if s.needs_gauge else Color.WHITE) if shown.ready[i] else Color("6B7488"), false, 3.0)
	UiText.draw(self, shown.cooldown_texts[i], Vector2(rect.position.x, c.y + 12.0), ICON, 34, Color.WHITE)
	UiText.draw(self, s.key, rect.position + Vector2(-6.0, 12.0), 24.0, 24, Icon.GOLD)
