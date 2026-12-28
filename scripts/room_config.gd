extends RefCounted
## 방(던전 한 칸) 크기와 벨트 영역 상수.
## 벨트 영역은 docs/03-art-and-graphics-guide.md 3절 기준: 화면 세로 55%~90%.

const VIEW_SIZE := Vector2(1920.0, 1080.0)
const ROOM_WIDTH := 3840.0
const FLOOR_TOP := 594.0      # 1080 * 0.55
const FLOOR_BOTTOM := 972.0   # 1080 * 0.90
const EDGE_MARGIN := 48.0     # 방 좌우 끝에서 캐릭터가 멈추는 여유
