extends RefCounted
## 방(던전 한 칸) 크기와 벨트 영역.
## 벨트 영역은 docs/03-art-and-graphics-guide.md 3절 기준: 화면 세로 55%~90%.

const VIEW_SIZE := Vector2(1920.0, 1080.0)
const DEFAULT_WIDTH := 3840.0
const FLOOR_TOP := 594.0      # 1080 * 0.55
const FLOOR_BOTTOM := 972.0   # 1080 * 0.90
const EDGE_MARGIN := 48.0     # 방 좌우 끝에서 캐릭터가 멈추는 여유

static var width := DEFAULT_WIDTH   # 지금 방의 폭. 바꿀 때는 main.gd의 set_room_width()를 쓴다


static func clamp_to_floor(pos: Vector2) -> Vector2:
	return pos.clamp(Vector2(EDGE_MARGIN, FLOOR_TOP), Vector2(width - EDGE_MARGIN, FLOOR_BOTTOM))
