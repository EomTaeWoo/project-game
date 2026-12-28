extends RefCounted
## 조각 그림(assets/sprites)을 관절마다 돌려 그리는 도우미. 조각 표는 data/sprite_parts.gd.
## begin()으로 몸 전체의 변환을 정하고 part()로 조각을 하나씩 그린다. 조각의 원점은 관절이다.

const Parts := preload("res://data/sprite_parts.gd")
const TEXTURES := {
	"player": preload("res://assets/sprites/player.svg"),
	"melee": preload("res://assets/sprites/melee.svg"),
	"ranged": preload("res://assets/sprites/ranged.svg"),
	"heavy": preload("res://assets/sprites/heavy.svg"),
	"warden": preload("res://assets/sprites/warden.svg"),
	"regent": preload("res://assets/sprites/regent.svg"),
	"bg_mid": preload("res://assets/sprites/bg_mid.svg"),
	"bg_garden": preload("res://assets/sprites/bg_garden.svg"),
}
const CHARACTERS := ["player", "melee", "ranged", "heavy", "warden", "regent"]
const CHARACTER_SCALE := 2.0          # 캐릭터 시트는 2배로 불러온다(.import의 svg/scale). 컷인에서 확대해도 선명하게
const REFLECT_SQUASH := 0.55          # 물에 비친 모습의 세로 비율
const REFLECT_ALPHA := 0.26

static var reflection := 0.0          # 0 = 돌바닥, 1 = 물(보스 2단계). moon_sea.gd가 바꾼다
static var mirrored := false          # 지금 물그림자를 그리는 중인가(빛·글자는 건너뛴다)

static var _base := Transform2D.IDENTITY
static var tint := Color.WHITE
static var _flash: ShaderMaterial


static func begin(base: Transform2D, color := Color.WHITE) -> void:
	_base = base
	tint = color


static func at(pos: Vector2, angle := 0.0, scale := Vector2.ONE) -> Transform2D:
	return Transform2D(angle, scale, 0.0, pos)


static func part(ci: CanvasItem, sheet: String, name: String, local: Transform2D, shade := Color.WHITE) -> void:
	var cell: Array = Parts.SHEETS[sheet][name]
	var src: Rect2 = cell[0]
	var k := CHARACTER_SCALE if sheet in CHARACTERS else 1.0
	ci.draw_set_transform_matrix(_base * local)
	ci.draw_texture_rect_region(TEXTURES[sheet], Rect2(cell[1], src.size), Rect2(src.position * k, src.size * k), tint * shade)


## 어깨(from)에서 손(to)까지 팔을 뻗는다. length는 조각에 그려진 팔 길이.
static func limb(ci: CanvasItem, sheet: String, name: String, from: Vector2, to: Vector2, length: float,
		shade := Color.WHITE) -> void:
	var way := to - from
	part(ci, sheet, name, at(from, way.angle(), Vector2(way.length() / length, 1.0)), shade)


## 원래 그림에 이어 물그림자를 그린다. pose는 그림을 그리는 함수(인자: 몸 전체 변환).
static func draw_with_reflection(base: Transform2D, pose: Callable) -> void:
	if reflection > 0.0:
		mirrored = true
		tint = Color(0.6, 0.9, 1.0, REFLECT_ALPHA * reflection)
		pose.call(Transform2D(0.0, Vector2(1.0, -REFLECT_SQUASH), 0.0, Vector2.ZERO) * base)
		mirrored = false
	tint = Color.WHITE
	pose.call(base)


## 피격 플래시: 그림 전체를 희게. 다단히트로 계속 번쩍여도 형태가 남을 만큼만
static func flash_material() -> ShaderMaterial:
	if _flash == null:
		var shader := Shader.new()
		shader.code = "shader_type canvas_item;\nvoid fragment() { COLOR.rgb = mix(COLOR.rgb, vec3(1.0), 0.62); }"
		_flash = ShaderMaterial.new()
		_flash.shader = shader
	return _flash
