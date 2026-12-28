extends RefCounted
## HUD와 메뉴가 함께 쓰는 글자 도우미: 검은 외곽선 글자, 시간 표기.

const DARK := Color("14121c")


## at은 글자 기준선의 왼쪽 끝. w 안에서 align으로 맞춘다.
static func draw(ci: CanvasItem, text: String, at: Vector2, w: float, font_size: int, color: Color,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.fallback_font
	ci.draw_string_outline(font, at, text, align, w, font_size, maxi(6, font_size / 7), Color(DARK, color.a))
	ci.draw_string(font, at, text, align, w, font_size, color)


## 초 → "분:초"
static func clock(seconds: float) -> String:
	var s := int(seconds)
	return "%02d:%02d" % [s / 60, s % 60]
