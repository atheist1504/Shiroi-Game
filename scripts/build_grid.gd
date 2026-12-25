extends Node2D

# (2026-12-25) Lưới ô hiện khi ở chế độ xây (G): kẻ ô 16 px trong vùng xây được, tô đỏ chỗ đã có công trình
# hoặc tài nguyên, tô cam dải 1 ô quá sát công trình khác, tô xanh/đỏ các ô công trình đang cầm.
# Chỉ để nhìn; luật đặt vẫn ở BaseManager._get_placement_block_reason. base_plot.gd tạo node này.
const CELL: float = 16.0
const FREE_AREA: float = 160.0 # trạm không gắn khu nào: kẻ lưới quanh chỗ đang trỏ
const LINE_COLOR := Color(0.75, 1.0, 0.85, 0.2)
const TAKEN_COLOR := Color(1.0, 0.25, 0.2, 0.38)
const NEAR_COLOR := Color(1.0, 0.65, 0.2, 0.2)
const VALID_COLOR := Color(0.35, 1.0, 0.5, 0.35)
const INVALID_COLOR := Color(1.0, 0.2, 0.2, 0.45)

var _manager: Node

func _ready() -> void:
	top_level = true
	z_index = 2 # trên nền và công trình, dưới tán cây
	_manager = get_node("/root/BaseManager")

func _process(_delta: float) -> void:
	visible = _manager.is_build_mode
	if visible:
		queue_redraw()

func _draw() -> void:
	var held: Dictionary = _manager.get_held_placement()
	var area: Rect2 = held.get("zone", Rect2())
	var in_camp := not held.has("zone")
	if in_camp:
		var radius: float = _manager.get_camp_radius()
		area = Rect2(_manager.CAMP_CENTER - Vector2(radius, radius), Vector2(radius, radius) * 2.0)
	elif area.size == Vector2.ZERO:
		area = Rect2(held["bounds"].get_center() - Vector2(FREE_AREA, FREE_AREA), Vector2(FREE_AREA, FREE_AREA) * 2.0)
	# Công trình lẻ ô lệch nửa ô so với lưới chẵn: dời lưới theo để ô luôn khớp với công trình đang cầm.
	var origin: Vector2 = held["bounds"].position if held.has("bounds") else Vector2.ZERO
	_draw_lines(area, origin, in_camp)

	var barrier: bool = held.get("barrier", false)
	for building in get_tree().get_nodes_in_group("placed_buildings"):
		if building == held.get("moving"):
			continue
		var bounds := Rect2(building.global_position - building.get_footprint() * 0.5, building.get_footprint())
		if held.has("bounds") and not (barrier and building.building_type_id in BaseBuilding.BARRIER_TYPES):
			draw_rect(bounds.grow(CELL), NEAR_COLOR)
		draw_rect(bounds, TAKEN_COLOR)
	for node in get_tree().get_nodes_in_group("resource_nodes"):
		if not node.is_harvested and area.has_point(node.global_position):
			draw_circle(node.global_position, (node.get_node("CollisionShape2D").shape as CircleShape2D).radius, TAKEN_COLOR)
	for station in get_tree().get_nodes_in_group("crafting_stations"):
		draw_rect(_manager.crafting_station_rect(station), TAKEN_COLOR)

	if held.has("bounds"):
		var bounds: Rect2 = held["bounds"]
		draw_rect(bounds, VALID_COLOR if held["valid"] else INVALID_COLOR)
		for x in range(int(bounds.position.x), int(bounds.end.x) + 1, int(CELL)):
			draw_line(Vector2(x, bounds.position.y), Vector2(x, bounds.end.y), Color(1, 1, 1, 0.7), 1.0)
		for y in range(int(bounds.position.y), int(bounds.end.y) + 1, int(CELL)):
			draw_line(Vector2(bounds.position.x, y), Vector2(bounds.end.x, y), Color(1, 1, 1, 0.7), 1.0)

func _draw_lines(area: Rect2, origin: Vector2, in_camp: bool) -> void:
	var center := area.get_center()
	var x := area.position.x + fposmod(origin.x - area.position.x, CELL)
	while x <= area.end.x:
		var half := _half_length(x - center.x, area.size.x * 0.5) if in_camp else area.size.y * 0.5
		draw_line(Vector2(x, center.y - half), Vector2(x, center.y + half), LINE_COLOR, 1.0)
		x += CELL
	var y := area.position.y + fposmod(origin.y - area.position.y, CELL)
	while y <= area.end.y:
		var half := _half_length(y - center.y, area.size.x * 0.5) if in_camp else area.size.x * 0.5
		draw_line(Vector2(center.x - half, y), Vector2(center.x + half, y), LINE_COLOR, 1.0)
		y += CELL

# Vùng xây của Trại là hình tròn nên nét kẻ dừng ở mép tròn.
func _half_length(offset: float, radius: float) -> float:
	return sqrt(maxf(0.0, radius * radius - offset * offset))
