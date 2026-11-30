@tool
extends CanvasLayer
## Four offers and the original reroll card share one compact fan.
signal open_requested
signal close_requested
signal purchase_requested(index: int)
signal reroll_requested
const ShopIcon = preload("res://assets/sprites/cards/shop_icon.png")
const RerollIcon = preload("res://assets/sprites/cards/reroll_icon.png")
@export_group("Layout")
@export var vertical_offset := 2.5
@export_range(0,4) var fan_angle := 1.5
@export var edge_margin := 8.0
@export_group("Artwork")
## Shared by every card price. Original image colors are kept.
@export var coin_texture: Texture2D:
	set(value):
		coin_texture = value
		_refresh_artwork()
## Shared by all seven backs; edit card_back.tscn to adjust nine-patch margins.
@export var card_back_texture: Texture2D:
	set(value):
		card_back_texture = value
		_refresh_artwork()
var opened := false
var base_click_handler: Callable
var available := false
var slots: Array[Control] = []
var _motion: Tween
var _reroll_motion: Tween
var rerolling := false
var _animating := false
var _sold := PackedByteArray()
var _coins := 0
var _reroll_price := 0
var _hovered := -1
var _fresh := {}
var _entering := {}
var _purchase_policy := PackedByteArray()
var _reroll_allowed := true
var _deal_goal: WeakRef

func set_policy(purchases: PackedByteArray, reroll_allowed: bool) -> void:
	_purchase_policy = purchases
	_reroll_allowed = reroll_allowed
	if is_node_ready() and not slots.is_empty(): _update_purchase_controls()

func _ready() -> void:
	_refresh_artwork()
	if Engine.is_editor_hint(): return
	layer = 4
	for i in $Root/Slots.get_child_count():
		var slot: Control = $Root/Slots.get_child(i)
		slots.append(slot)
		slot.get_node("Face/Back").pressed.connect(_back_pressed.bind(i))
		slot.get_node("Face/Card").pressed.connect(_card_pressed.bind(i-1))
	get_viewport().size_changed.connect(_layout.bind(false, false))
	get_viewport().mouse_exited.connect(_set_hover.bind(-1))
	$Root.hide()

func set_entry_locked(value: bool) -> void:
	if value and opened: close_requested.emit()

func set_deal_source(goal: Node3D) -> void:
	_deal_goal = weakref(goal) if goal != null else null

func deal_origin() -> Vector2:
	var goal: Node3D = _deal_goal.get_ref() if _deal_goal != null else null
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(goal) and camera != null and not camera.is_position_behind(goal.global_position):
		return camera.unproject_position(goal.to_global(Vector3(0,1.4,0)))
	return get_viewport().get_visible_rect().size*0.5

func _refresh_artwork() -> void:
	if not is_node_ready(): return
	for slot: Control in $Root/Slots.get_children():
		slot.get_node("Face/Card").coin_texture = coin_texture
		slot.get_node("Face/Back/Price/Gold").texture = coin_texture
		slot.get_node("Face/Back/Artwork").texture = card_back_texture

func price_view(index: int) -> HBoxContainer:
	var slot: Control = $Root/Slots.get_child(index)
	return slot.get_node("Face/Back/Price") if index == 0 else slot.get_node("Face/Card").get_node("%Price")

func _input(event: InputEvent) -> void:
	if opened and not $BaseUpgrades.focused and not _animating and event is InputEventMouseMotion:
		_set_hover(CardFanLayout.pick(slots, event.position, 0, _hovered))

func _set_hover(index: int) -> void:
	if not opened or _animating or index == _hovered: return
	_hovered = index
	if index >= 0:
		var face: BaseButton = slots[index].get_node("Face/Back" if index == 0 else "Face/Card")
		if not face.disabled: GameAudio.play_effect(&"card_hover")
	_layout(true, false, false)

func _unhandled_input(event: InputEvent) -> void:
	if opened and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if event.button_index == MOUSE_BUTTON_LEFT and base_click_handler.is_valid() and base_click_handler.call(get_viewport().get_camera_3d(),event.position):
			get_viewport().set_input_as_handled()
			return
		# No full-screen Control or overlay: GUI cards handle their own clicks.
		# Consume only the closing click, so it cannot also place a world tile.
		get_viewport().set_input_as_handled()
		close_requested.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if opened and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_requested.emit()
		get_viewport().set_input_as_handled()

func _back_pressed(index: int) -> void:
	if _animating: return
	if not opened: open_requested.emit()
	elif index == 0: reroll_requested.emit()

func _card_pressed(index: int) -> void:
	if opened and not _animating: purchase_requested.emit(index)

func show_offers(offers: Array[BuildCard], prices: PackedInt32Array, sold: PackedByteArray, coins: int, reroll_price: int, insert_offers := false) -> void:
	_hovered = -1
	_sold = sold.duplicate()
	_coins = coins
	_reroll_price = reroll_price
	for i in slots.size():
		var slot := slots[i]
		var price := reroll_price if i == 0 else (prices[i-1] if i-1 < prices.size() else 0)
		if i == 0:
			price_view(i).get_node("Number").text = str(price)
		else:
			var card: Button = slot.get_node("Face/Card")
			card.price_override = price
			card.card = offers[i-1] if i-1 < offers.size() else null
			_update_offer_affordability(i)
		_show_face(i, opened)
		if insert_offers and i > 0 and _in_stock(i):
			_fresh[i] = true
			_entering[i] = true
	if opened and available:
		_layout(true, false, false)
		# A second click must not buy/reroll a card moving into the sold slot.
		_animating = true

func update_balance(coins: int, reroll_price: int) -> void:
	_coins = coins
	_reroll_price = reroll_price
	if opened:
		_update_purchase_controls()

func _update_purchase_controls() -> void:
	for i in range(1, slots.size()):
		_update_offer_affordability(i)
	price_view(0).get_node("Number").text = str(_reroll_price)
	_update_reroll_state(slots[0].get_node("Face/Back"), true)

func _update_offer_affordability(index: int) -> void:
	var card: Button = slots[index].get_node("Face/Card")
	card.can_afford = _coins >= card.price_override
	card.disabled = not _in_stock(index) or not card.can_afford or (index-1 < _purchase_policy.size() and _purchase_policy[index-1] == 0)
	card.phase_enabled = index-1 >= _purchase_policy.size() or _purchase_policy[index-1] != 0
	card.modulate = Color(1, 1, 1, 1.0 if card.can_afford else 0.6)

func animate_reroll() -> void:
	_stop_reroll_animation()
	rerolling = true
	var icon: Control = slots[0].get_node("Face/Back/Icon")
	icon.pivot_offset = icon.size*0.5
	_reroll_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_reroll_motion.tween_property(icon, "rotation", TAU, 0.5)
	_reroll_motion.finished.connect(func():
		icon.rotation = 0.0
		rerolling = false
		_show_face(0, opened))
	_show_face(0, opened)

func _stop_reroll_animation() -> void:
	if _reroll_motion != null: _reroll_motion.kill()
	rerolling = false
	if not slots.is_empty(): slots[0].get_node("Face/Back/Icon").rotation = 0.0

func set_open(value: bool) -> void:
	if not value: $BaseUpgrades.dismiss()
	if value == opened or (value and not available): return
	opened = value
	_hovered = -1
	if opened: _update_purchase_controls()
	else: _stop_reroll_animation()
	_layout(true, value)

func set_available(value: bool) -> void:
	if available == value: return
	available = value
	$BaseUpgrades.dismiss()
	opened = false
	_hovered = -1
	_fresh.clear()
	_entering.clear()
	_stop_reroll_animation()
	if _motion != null: _motion.kill()
	_close_presentation(not value)

func _show_face(index: int, face_up: bool) -> void:
	var slot := slots[index]
	for face in ["Face/Card","Face/Back"]: slot.get_node(face).mouse_filter = Control.MOUSE_FILTER_STOP if opened else Control.MOUSE_FILTER_IGNORE
	slot.visible = not face_up or _in_stock(index)
	price_view(index).visible = face_up and _in_stock(index)
	slot.get_node("Face/Card").visible = face_up and index > 0
	slot.get_node("Face/Back").visible = not face_up or index == 0
	var back: Button = slot.get_node("Face/Back")
	back.get_node("Icon").visible = index == 0
	back.get_node("Icon").texture = RerollIcon if face_up else ShopIcon
	if index == 0: _update_reroll_state(back, face_up)

func _update_reroll_state(back: Button, face_up: bool) -> void:
	var unaffordable := face_up and _coins < _reroll_price
	back.disabled = face_up and (unaffordable or rerolling or not _reroll_allowed)
	back.modulate = Color(1, 1, 1, 0.6 if unaffordable or not _reroll_allowed else 1.0)

func _in_stock(index: int) -> bool:
	return index == 0 or (slots[index].get_node("Face/Card").card != null and index-1 < _sold.size() and _sold[index-1] == 0)

func active_indices() -> PackedInt32Array:
	var result := PackedInt32Array()
	for i in slots.size():
		if not opened or _in_stock(i): result.append(i)
	return result

func row_indices(upper: bool) -> PackedInt32Array:
	var result := PackedInt32Array()
	if not upper: return result
	for candidate in active_indices():
		result.append(candidate)
	if result.has(0):
		result.remove_at(result.find(0))
		result.append(0)
	return result

func _layout(animate: bool, entering: bool, flip := true) -> void:
	if not available or not is_inside_tree(): return
	if _motion != null: _motion.kill()
	if not opened:
		_close_presentation(animate)
		return
	$Root.visible = not $BaseUpgrades.focused
	$Root/ShopArea.mouse_filter = Control.MOUSE_FILTER_STOP
	if not animate:
		_fresh.clear()
		_entering.clear()
	var viewport := get_viewport().get_visible_rect().size
	var card := ShopConstants.CARD_SIZE
	var active := active_indices()
	var step := card.x-CardFanLayout.OVERLAP
	var width := CardFanLayout.width_for(card.x, slots.size(), step)
	var scale_factor := minf(CardFanLayout.CARD_SCALE, (viewport.x-edge_margin*2)/width) if opened else CardFanLayout.CARD_SCALE
	var base := Vector2(viewport.x-edge_margin-(width if opened else card.x)*scale_factor, viewport.y-8-card.y*scale_factor+vertical_offset)
	# The shop scene offsets this CanvasLayer; keep margins in viewport space.
	base -= offset
	if opened: base.y -= CardFanLayout.drop_for(slots.size(), step, fan_angle)*scale_factor
	$Root/ShopArea.position = base-Vector2(16, 60)
	$Root/ShopArea.size = Vector2((width if opened else card.x)*scale_factor+32, card.y*scale_factor+68)
	_animating = animate and (flip or not _entering.is_empty())
	var duration := 0.38 if entering else (CardFanLayout.INSERT_TIME if not _entering.is_empty() else (ShopConstants.ANIMATION_TIME if flip else CardFanLayout.SHIFT_TIME))
	if animate:
		_motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if entering:
			$Root.modulate.a = 0.0
			_motion.tween_property($Root,"modulate:a",1.0,0.18)
	else: $Root.modulate.a = 1.0
	for i in slots.size():
		var slot := slots[i]
		var rank := active.find(i)
		if opened and rank < 0:
			# The closed deck restores all seven backs. Sold slots must be
			# hidden again before skipping their layout on reopening.
			_show_face(i, true)
			continue
		var face: Control = slot.get_node("Face")
		face.scale = Vector2.ONE
		# Scale around the bottom centre; compensate so the fan stays anchored.
		slot.pivot_offset = Vector2(card.x*0.5, card.y)
		var compensation := slot.pivot_offset*(scale_factor-1)
		var target := base+CardFanLayout.offset(rank, active.size(), step, 1, card, fan_angle)*scale_factor+compensation if opened else base+ShopConstants.STACK_OFFSET*i*scale_factor+compensation
		var angle := 0.0
		if opened:
			var row := row_indices(true)
			var row_rank := row.find(i)
			var row_width := CardFanLayout.width_for(card.x,row.size(),step)
			var row_base := base+Vector2((width-row_width)*scale_factor, 0.0)
			target = row_base+CardFanLayout.offset(row_rank,row.size(),step,1,card,fan_angle)*scale_factor+compensation
			angle = CardFanLayout.angle(row_rank,row.size(),1,fan_angle)
		var lift := CardFanLayout.HOVER_LIFT if i == _hovered else 0.0
		if lift > 0: target += Vector2.UP.rotated(angle)*lift*scale_factor
		slot.get_node("Face/Card").hover_lift = lift
		slot.get_node("Face/Back").hover_lift = lift
		slot.z_index = (7 if i == 0 else i) if opened else slots.size()-i
		var delay := row_indices(true).find(i)*0.045 if entering else 0.0
		if entering:
			var origin: Vector2 = slot.get_parent().get_global_transform_with_canvas().affine_inverse()*deal_origin()
			slot.scale = Vector2.ONE*scale_factor*0.18
			slot.rotation = 0.0
			slot.position = origin-slot.pivot_offset-(card*0.5-slot.pivot_offset)*slot.scale
			slot.modulate.a = 0.0
		elif _fresh.erase(i):
			slot.position = Vector2(target.x, viewport.y+32+i*4)
			slot.scale = Vector2.ONE*scale_factor
			slot.rotation = 0.0
		if animate:
			_motion.tween_property(slot, "position", target, duration).set_delay(delay)
			_motion.tween_property(slot, "scale", Vector2.ONE*scale_factor, duration).set_delay(delay)
			_motion.tween_property(slot, "rotation", angle, duration).set_delay(delay)
			_motion.tween_property(slot, "modulate:a", 1.0, 0.16).set_delay(delay)
			if flip and not entering and i > 0:
				_motion.tween_property(face, "scale:x", 0.0, 0.1)
				_motion.tween_callback(_show_face.bind(i, opened)).set_delay(0.1)
				_motion.tween_property(face, "scale:x", 1.0, 0.12).set_delay(0.1)
			else: _show_face(i, opened)
		else:
			slot.modulate.a = 1.0
			slot.position = target
			slot.scale = Vector2.ONE*scale_factor
			slot.rotation = angle
			_show_face(i, opened)
	if animate:
		_motion.finished.connect(func():
			_animating = false
			_entering.clear())

## Useful for scene previews and deterministic UI checks; normal play uses Tweens.
func finish_animation() -> void:
	$BaseUpgrades.finish_animation()
	if _motion != null: _motion.kill()
	_animating = false
	_fresh.clear()
	_entering.clear()
	if available: _layout(false, false)
	else: $Root.hide()

func _close_presentation(animate: bool) -> void:
	$Root/ShopArea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for slot in slots:
		for face in ["Face/Card","Face/Back"]: slot.get_node(face).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not animate or not $Root.visible:
		$Root.hide()
		_animating = false
		return
	_animating = true
	_motion = create_tween().set_ignore_time_scale(true)
	_motion.tween_property($Root,"modulate:a",0.0,0.14)
	_motion.tween_callback(func():
		if not opened:
			$Root.hide()
			_animating = false)
