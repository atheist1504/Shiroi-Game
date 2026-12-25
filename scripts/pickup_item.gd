extends Area2D
class_name PickupItem

# PickupItem - Vật phẩm rơi trên mặt đất cần nhấn F để nhặt (Bước 17)
@export var pickup_id: StringName = &""
@export var item_id: StringName = &"slime_gel"
@export var amount: int = 1

@onready var prompt_label: Label = $PromptLabel
@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var player_inside: bool = false
var is_being_picked: bool = false
var _initial_pos_y: float = 0.0
var _anim_time: float = 0.0
const DROP_WORLD_SIZE: float = 12.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player layer
	add_to_group("pickup_items")

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if pickup_id == StringName():
		pickup_id = StringName("pickup_%d_%d" % [Time.get_ticks_msec(), randi() % 10000])

	_initial_pos_y = position.y
	_anim_time = randf() * 6.28 # ngẫu nhiên pha nhấp nhô

	_update_appearance()

func _process(delta: float) -> void:
	_anim_time += delta * 3.5
	# Hiệu ứng nảy nhẹ nhấp nhô trên mặt đất
	if sprite_2d:
		sprite_2d.position.y = sin(_anim_time) * 2.5
	# Mỗi khung hình chỉ một vật xếp nhãn cho cả đống.
	var frame := Engine.get_process_frames()
	if frame != _layout_frame:
		_layout_frame = frame
		_layout_labels(get_tree())

func _update_appearance() -> void:
	var color := Color(0.92, 0.92, 0.92)
	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if inv_mgr:
		var def = inv_mgr.get_item_def(item_id)
		if def and sprite_2d:
			sprite_2d.texture = def.icon
			# Đồ rơi luôn rộng ~12px dù icon cỡ nào (2026-12-19).
			var icon_w: float = maxf(1.0, def.icon.get_width()) if def.icon else 24.0
			var s := DROP_WORLD_SIZE / icon_w
			sprite_2d.scale = Vector2(s, s)
		if def:
			color = def.get_type_color()

	if prompt_label:
		prompt_label.visible = false
		prompt_label.text = _get_prompt_text()
		prompt_label.add_theme_color_override("font_color", color)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.03, 0.04, 0.06, 0.82)
		box.content_margin_left = 2
		box.content_margin_right = 2
		box.border_width_left = 1
		box.border_color = color
		prompt_label.add_theme_stylebox_override("normal", box)

# (2026-12-08) Nhãn đồ rơi kiểu Diablo: mọi vật trong vùng nhặt F hiện tên tô màu theo loại,
# xếp chồng thành danh sách không đè nhau; nhãn sát người chơi nhất có "[F]".
# Món cùng loại gộp chung một nhãn.
static var _layout_frame: int = -1
const LABEL_GAP: float = 1.0

static func _layout_labels(tree: SceneTree) -> void:
	var player := tree.get_first_node_in_group("player") as Node2D
	var shown: Array[PickupItem] = []
	for node in tree.get_nodes_in_group("pickup_items"):
		var pickup := node as PickupItem
		if not pickup or not pickup.prompt_label:
			continue
		var near := player != null and not pickup.is_being_picked \
			and pickup.global_position.distance_to(player.global_position) <= GATHER_RADIUS
		if near:
			shown.append(pickup)
		else:
			pickup.prompt_label.visible = false
	if shown.is_empty():
		return
	# Vật gần người chơi nhất được nhãn sát nó nhất và mang gợi ý [F].
	shown.sort_custom(func(a: PickupItem, b: PickupItem) -> bool:
		return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	var any_inside := false
	for pickup in shown:
		any_inside = any_inside or pickup.player_inside
	# Món cùng loại gộp một nhãn (tổng số lượng), đặt ở món gần người chơi nhất của loại đó.
	var groups: Dictionary = {} # item_id -> [đại diện, tổng]
	var order: Array[StringName] = []
	for pickup in shown:
		if groups.has(pickup.item_id):
			groups[pickup.item_id][1] += pickup.amount
			pickup.prompt_label.visible = false
		else:
			groups[pickup.item_id] = [pickup, pickup.amount]
			order.append(pickup.item_id)
	# Chừa chỗ thân người chơi để nhãn không che nhân vật: lấy đúng khung hình đang vẽ (theo cỡ nhân vật
	# hiện tại), nới 4 px cho phần hình trễ hơn vị trí vật lý khi đang chạy.
	var body := Rect2(player.global_position + Vector2(-9, -22), Vector2(18, 26))
	var sprite := player.get_node_or_null("Sprite2D") as Sprite2D
	if sprite and sprite.texture:
		body = sprite.global_transform * sprite.get_rect()
	var placed: Array[Rect2] = [body.grow(4.0)]
	for i in order.size():
		var pickup: PickupItem = groups[order[i]][0]
		var label := pickup.prompt_label
		var text := pickup._get_prompt_text(int(groups[order[i]][1]))
		if i == 0 and any_inside:
			text = "[F] " + text
		if label.text != text:
			label.text = text
		# Đo chữ trực tiếp: kích thước tối thiểu của Label có thể chưa cập nhật ngay khung hình đổi chữ.
		var font := label.get_theme_font("font")
		var font_size := label.get_theme_font_size("font_size")
		var box := label.get_theme_stylebox("normal")
		var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size) + box.get_minimum_size()
		size.y = maxf(size.y, font.get_height(font_size) + box.get_minimum_size().y)
		label.size = size
		var home := Rect2(pickup.global_position + Vector2(-size.x * 0.5, -12.0 - size.y), size)
		var rect := _free_spot(home, placed)
		placed.append(rect)
		label.global_position = rect.position
		label.visible = true

# Chỗ trống gần vị trí gốc nhất: thử từng hàng trên/dưới, rồi lệch sang trái/phải,
# để đống nhiều món tỏa thành vài cột thay vì một cột cao vượt màn hình.
static func _free_spot(home: Rect2, placed: Array[Rect2]) -> Rect2:
	var step_y := home.size.y + LABEL_GAP
	var best := home
	var best_cost := INF
	for col in [0, -1, 1, -2, 2]:
		for row in range(-6, 7):
			var rect := home
			rect.position += Vector2(col * 64.0, row * step_y)
			var cost := absf(row * step_y) + absf(col * 64.0) * 0.6
			if cost >= best_cost:
				continue
			var hit := false
			for other in placed:
				if rect.grow(LABEL_GAP).intersects(other):
					hit = true
					break
			if not hit:
				best = rect
				best_cost = cost
	return best

func _unhandled_input(event: InputEvent) -> void:
	if not player_inside or is_being_picked:
		return

	# Nhấn F để nhặt chiến lợi phẩm: một lần nhặt hết đồ rơi quanh người chơi.
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F):
		pickup_all_nearby()
		get_viewport().set_input_as_handled()

# (2026-12-01) Nhặt mọi vật rơi trong bán kính GATHER_RADIUS quanh người chơi (gồm cả vật này).
# Thông báo gộp theo loại; túi đầy thì nhặt phần vừa, báo một lần.
const GATHER_RADIUS: float = 96.0

func pickup_all_nearby() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var center: Vector2 = player.global_position if player else global_position
	var totals: Dictionary = {}
	var full := false
	for node in get_tree().get_nodes_in_group("pickup_items"):
		var pickup := node as PickupItem
		if not pickup or pickup.is_being_picked:
			continue
		if pickup != self and pickup.global_position.distance_to(center) > GATHER_RADIUS:
			continue
		if pickup._try_pickup(false):
			totals[pickup.item_id] = int(totals.get(pickup.item_id, 0)) + pickup.amount
		else:
			full = true
	var notif_mgr = get_node_or_null("/root/NotificationManager")
	if notif_mgr:
		# Mỗi loại một dòng riêng, nhảy lần lượt ở cột nhặt đồ.
		for picked_id in totals:
			notif_mgr.show_item_pickup(picked_id, int(totals[picked_id]))
		if full:
			notif_mgr.show_warning("Túi đồ đã đầy!")

func _try_pickup(notify: bool = true) -> bool:
	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if not inv_mgr:
		return false

	if not inv_mgr.can_add_item(item_id, amount):
		var notif_mgr = get_node_or_null("/root/NotificationManager")
		if notif_mgr and notify:
			notif_mgr.show_warning("Túi đồ đã đầy!")
		return false

	# Nhặt thành công
	is_being_picked = true
	if prompt_label:
		prompt_label.visible = false
	if collision_shape:
		collision_shape.set_deferred("disabled", true)

	inv_mgr.add_item(item_id, amount)

	var event_bus = get_node_or_null("/root/EventBus")
	if event_bus:
		event_bus.item_collected.emit(item_id, amount)
		if not has_meta("dropped"): # đồ người chơi tự vứt ra không tính lại
			event_bus.player_activity.emit(StringName("gather_" + str(item_id)), amount)

	var notif_mgr = get_node_or_null("/root/NotificationManager")
	if notif_mgr and notify:
		notif_mgr.show_item_pickup(item_id, amount)

	# Hiệu ứng bay lên và tan biến khi nhặt
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", position.y - 12.0, 0.2)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
	return true

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not is_being_picked:
		player_inside = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = false

func _get_prompt_text(total: int = -1) -> String:
	var item_name: String = str(item_id)
	var inv_mgr = get_node_or_null("/root/InventoryManager")
	if inv_mgr:
		var def = inv_mgr.get_item_def(item_id)
		if def:
			item_name = def.name
	return "%s x%d" % [item_name, amount if total < 0 else total]
