extends Resource

@export var character_id: StringName
@export var display_name: String
@export var portrait: Texture2D
## 20×32 pixels per cell. Columns: rest, breathe, blink. Rows: down, up, right, left.
@export var appearance: Texture2D
@export var walk_sheet: Texture2D
@export var combat_sheet: Texture2D
## Seats on each side are numbered from window to door.
@export_enum("L1","L2","L3","R1","R2","R3") var seat_id: String = "R1"
@export_range(16, 96, 1) var interaction_distance: float = 38.0
## Ground contact only. Strike range is independent of this width.
@export_range(8, 12, 1) var foot_width: int = 10
