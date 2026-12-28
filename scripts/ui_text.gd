extends RefCounted
## HUD와 메뉴가 함께 쓰는 글자 도우미: 검은 외곽선 글자, 글꼴, 시간 표기.
## 제목·HUD·숫자는 Galmuri11 Bold(프로젝트 기본 글꼴), 긴 안내문은 Pretendard. 라이선스는 assets/fonts/.

const DARK := Color("14121c")
const BODY := preload("res://assets/fonts/Pretendard-SemiBold.otf")
const PIXEL_STEP := 12        # Galmuri11의 기준 크기. 정수배일 때 획이 가장 또렷하다


## at은 글자 기준선의 왼쪽 끝. w 안에서 align으로 맞춘다. 크기는 12의 배수로 맞춰진다.
static func draw(ci: CanvasItem, text: String, at: Vector2, w: float, font_size: int, color: Color,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	_draw(ci, ThemeDB.fallback_font, text, at, w, snap(font_size), color, align)


## 긴 안내문용(Pretendard). 크기를 그대로 쓴다.
static func body(ci: CanvasItem, text: String, at: Vector2, w: float, font_size: int, color: Color,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_draw(ci, BODY, text, at, w, font_size, color, align)


static func _draw(ci: CanvasItem, font: Font, text: String, at: Vector2, w: float, font_size: int, color: Color,
		align: HorizontalAlignment) -> void:
	ci.draw_string_outline(font, at, text, align, w, font_size, maxi(6, font_size / 7), Color(DARK, color.a))
	ci.draw_string(font, at, text, align, w, font_size, color)


static func snap(font_size: int) -> int:
	return maxi(2, roundi(float(font_size) / PIXEL_STEP)) * PIXEL_STEP


## 초 → "분:초"
static func clock(seconds: float) -> String:
	var s := int(seconds)
	return "%02d:%02d" % [s / 60, s % 60]
