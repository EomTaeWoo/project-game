extends RefCounted
## 그림 조각 표. tools/art/build_sprites.py가 만든다. 직접 고치지 않는다.
## 시트 → 조각 → [시트 안의 칸, 관절(원점)에서 칸 왼쪽 위까지]. 단위는 SVG 픽셀.

const SHEETS := {
	"player": {
		"body": [Rect2(12, 12, 106, 126), Vector2(-52, -92)],
		"head": [Rect2(130, 12, 132, 126), Vector2(-66, -120)],
		"head_hurt": [Rect2(274, 12, 132, 126), Vector2(-66, -120)],
		"head_attack": [Rect2(12, 150, 132, 126), Vector2(-66, -120)],
		"tail": [Rect2(156, 150, 88, 116), Vector2(-66, -20)],
		"leg": [Rect2(256, 150, 66, 96), Vector2(-26, -14)],
		"cannon": [Rect2(12, 288, 220, 92), Vector2(-106, -46)],
		"arm": [Rect2(244, 288, 82, 60), Vector2(-24, -18)],
		"scarf": [Rect2(338, 288, 98, 54), Vector2(-84, -20)],
		"collar": [Rect2(12, 392, 74, 36), Vector2(-36, -18)],
	},
	"melee": {
		"body": [Rect2(12, 12, 172, 166), Vector2(-98, -148)],
		"arm": [Rect2(196, 12, 168, 108), Vector2(-22, -34)],
		"leg": [Rect2(376, 12, 58, 70), Vector2(-24, -14)],
	},
	"ranged": {
		"staff": [Rect2(12, 12, 86, 174), Vector2(-24, -108)],
		"hood": [Rect2(110, 12, 120, 126), Vector2(-66, -110)],
		"robe": [Rect2(242, 12, 122, 122), Vector2(-60, -108)],
		"arm": [Rect2(376, 12, 72, 46), Vector2(-18, -16)],
	},
	"heavy": {
		"torso": [Rect2(12, 12, 246, 206), Vector2(-122, -188)],
		"cracks": [Rect2(270, 12, 110, 140), Vector2(-50, -130)],
		"fist": [Rect2(392, 12, 110, 102), Vector2(-52, -50)],
		"leg": [Rect2(514, 12, 88, 100), Vector2(-42, -16)],
		"head": [Rect2(12, 230, 104, 88), Vector2(-46, -74)],
		"arm": [Rect2(128, 230, 150, 72), Vector2(-34, -34)],
	},
	"warden": {
		"cape": [Rect2(12, 12, 144, 184), Vector2(-104, -16)],
		"torso": [Rect2(168, 12, 184, 156), Vector2(-92, -130)],
		"head": [Rect2(364, 12, 132, 136), Vector2(-60, -122)],
		"leg": [Rect2(508, 12, 74, 108), Vector2(-30, -14)],
		"shoulder": [Rect2(12, 208, 114, 100), Vector2(-70, -66)],
		"spear": [Rect2(138, 208, 404, 92), Vector2(-104, -46)],
		"arm": [Rect2(554, 208, 108, 50), Vector2(-24, -22)],
	},
	"regent": {
		"cape": [Rect2(12, 12, 220, 282), Vector2(-150, -20)],
		"robe": [Rect2(244, 12, 188, 282), Vector2(-92, -18)],
		"trim": [Rect2(444, 12, 184, 260), Vector2(-90, -10)],
		"head": [Rect2(12, 306, 164, 164), Vector2(-78, -152)],
		"staff": [Rect2(188, 306, 390, 124), Vector2(-164, -62)],
		"shoulder": [Rect2(12, 482, 228, 90), Vector2(-112, -52)],
		"arm": [Rect2(252, 482, 128, 66), Vector2(-28, -26)],
	},
	"bg_mid": {
		"gate_post": [Rect2(12, 12, 168, 582), Vector2(-84, -536)],
		"boss_gate": [Rect2(192, 12, 400, 534), Vector2(-200, -526)],
		"arch": [Rect2(604, 12, 448, 508), Vector2(-224, -500)],
		"tree": [Rect2(12, 606, 540, 478), Vector2(-270, -470)],
		"pillar": [Rect2(564, 606, 132, 452), Vector2(-66, -444)],
		"statue": [Rect2(708, 606, 196, 338), Vector2(-126, -330)],
		"fountain": [Rect2(916, 606, 428, 308), Vector2(-214, -300)],
		"lamp": [Rect2(1356, 606, 120, 292), Vector2(-60, -284)],
		"pillar_broken": [Rect2(12, 1096, 132, 282), Vector2(-66, -274)],
		"bush": [Rect2(156, 1096, 300, 158), Vector2(-150, -150)],
		"fence": [Rect2(468, 1096, 308, 154), Vector2(-154, -146)],
		"bush_jade": [Rect2(788, 1096, 260, 138), Vector2(-130, -130)],
	},
	"bg_garden": {
		"front": [Rect2(12, 12, 1200, 102), Vector2(0, -96)],
		"flowers": [Rect2(12, 126, 1200, 70), Vector2(0, -64)],
	},
}
