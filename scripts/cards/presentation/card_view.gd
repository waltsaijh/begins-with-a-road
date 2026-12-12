@tool
extends CardButton
## Scene-authored artwork, layout and tile recipe cells.
enum Presentation { HAND, SHOP }
const DeploymentBackground = preload("res://assets/sprites/cards/deployment_background.svg")
const DeploymentFrame = preload("res://assets/sprites/cards/deployment_frame.svg")
@export var presentation: Presentation = Presentation.HAND:
	set(value):
		presentation = value
		_refresh()
## -1 previews the resource price; the shop supplies its actual offer price.
@export_range(-1, 100, 1, "or_greater") var price_override := -1:
	set(value):
		if price_override == value: return
		price_override = value
		_refresh()
@export var can_afford := true:
	set(value):
		if can_afford == value: return
		can_afford = value
		if is_node_ready():
			var number := get_node_or_null("%Price/Number") as Label
			if number != null: _refresh_affordability(number)
@export var coin_texture: Texture2D:
	set(value):
		coin_texture = value
		_refresh()
@export var card: BuildCard:
	set(value):
		if card == value:
			return
		if is_instance_valid(card) and card.changed.is_connected(_refresh):
			card.changed.disconnect(_refresh)
		card = value
		if card != null:
			card.changed.connect(_refresh)
		_refresh()
@export_range(0, 3, 1) var turns := 0:
	set(value):
		# Unchanged values skip the full face refresh: the hand re-applies these
		# to every card on each state change (wave end ran it ~100 times).
		if turns == posmod(value, 4): return
		turns = posmod(value, 4)
		_refresh()
@export var selected := false:
	set(value):
		if selected == value: return
		selected = value
		_refresh()
@export_range(1, 9, 1) var key_number := 1:
	set(value):
		key_number = value
		_refresh()
@export_group("Default Artwork")
@export var default_background: Texture2D:
	set(value):
		default_background = value
		_refresh()
@export var default_frame: Texture2D:
	set(value):
		default_frame = value
		_refresh()
@export var default_icon: Texture2D:
	set(value):
		default_icon = value
		_refresh()
## Tint alpha-mask icons with a moderately dark shade of the tower accent.
@export_range(0.0, 1.0, 0.01) var icon_darkening := 0.45:
	set(value):
		icon_darkening = value
		_refresh()
var hovered := false
var hand_focus := false
var held_down := false
var following := false
var _pointer := Vector2.ZERO
var _grab := Vector2.ZERO
var _tilt := 0.0
var _zoom := 1.0
var _spell_feedback_remaining := 0.0
var _spell_rejected := false
var _return: Tween

func set_hand_focus(value: bool) -> void:
	if hand_focus == value: return
	hand_focus = value
	_refresh()

func spell_feedback(success: bool) -> void:
	_spell_feedback_remaining = 0.22
	_spell_rejected = not success
	_zoom = 1.16 if success else 0.95
	_sway_last_usec = Time.get_ticks_usec()
	set_process(true)

func press_at(point: Vector2) -> void:
	if _return != null: _return.kill()
	held_down = true
	_zoom = 0.95
	$Visuals.scale = Vector2.ONE*_zoom
	_pointer = point
	_grab = get_global_transform_with_canvas().affine_inverse() * point - $Visuals.position
	_refresh()

func drag_to(point: Vector2) -> void:
	# The spell preview follows the pointer in world space; keep its card in hand.
	if card != null and card.spell != null: return
	following = true
	_pointer = point
	set_process(true)

func release_press() -> void:
	held_down = false
	following = false
	if _return != null: _return.kill()
	_return = create_tween().set_ignore_time_scale(true)
	_return.tween_property($Visuals,"position",Vector2.ZERO,0.46).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_refresh()
var phase_enabled := true:
	set(value):
		if phase_enabled == value: return
		phase_enabled = value
		_refresh()
@export var show_shortcut := true:
	set(value):
		show_shortcut = value
		_refresh()
var _tower: Resource
@export_group("Selection Motion")
@export_range(0.0, 2.0, 0.05) var selected_sway_degrees := 0.15
@export_range(1.0, 8.0, 0.1) var selected_sway_period := 3.6
@export_range(0.05, 0.6, 0.01) var selected_sway_blend_seconds := 0.22
var _sway_phase := 0.0
var _sway_amount := 0.0
var _sway_last_usec := 0
var _editor_refresh_queued := false
var _editor_refreshing := false
@export_group("Editor Preview")
@export var preview_tower: TowerDefinition

func _ready() -> void:
	if Engine.is_editor_hint() and card == null and preview_tower != null:
		card = BuildCard.from_parts(preview_tower, preview_tower.first_tile_preset())
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	_refresh()

func _process(_delta: float) -> void:
	var visuals := get_node_or_null("Visuals") as Control
	if visuals == null:
		set_process(false)
		return
	var now := Time.get_ticks_usec()
	var real_delta := minf(0.08,(now-_sway_last_usec)/1000000.0)
	_spell_feedback_remaining = maxf(0, _spell_feedback_remaining - real_delta)
	_sway_last_usec = now
	_sway_amount = move_toward(_sway_amount, 1.0 if selected else 0.0, real_delta/maxf(0.01, selected_sway_blend_seconds))
	_sway_phase = fmod(_sway_phase+TAU*real_delta/maxf(0.1, selected_sway_period), TAU)
	# Artwork moves inside a stable button, independent of fan/lift tweens.
	visuals.pivot_offset = Vector2(size.x*0.5, size.y)
	var target_tilt := 0.0
	if following:
		var target := get_global_transform_with_canvas().affine_inverse()*_pointer - _grab
		target_tilt = clampf((target.x-visuals.position.x)*0.12,-13,13)
		visuals.position = visuals.position.lerp(target,1.0-exp(-23.0*real_delta))
	_tilt = lerpf(_tilt,target_tilt,1.0-exp(-18.0*real_delta))
	visuals.rotation_degrees = _tilt + sin(_sway_phase)*selected_sway_degrees*_sway_amount
	if _spell_rejected and _spell_feedback_remaining > 0:
		visuals.rotation_degrees += sin(_spell_feedback_remaining * 90) * 4 * (_spell_feedback_remaining / 0.22)
	var target_zoom := 1.08 if hand_focus else 1.0
	if held_down: target_zoom = 1.12 if following else 0.95
	_zoom = lerpf(_zoom,target_zoom,1.0-exp(-28.0*real_delta))
	visuals.scale = Vector2.ONE*(_zoom+0.014*_sway_amount*sin(_sway_phase*2))
	if _spell_feedback_remaining <= 0 and not selected and not held_down and is_zero_approx(_sway_amount) and absf(_tilt)<0.01 and absf(_zoom-target_zoom)<0.001:
		_zoom = target_zoom
		visuals.scale = Vector2.ONE*_zoom
		visuals.rotation = 0.0
		_sway_phase = 0.0
		set_process(false)

func _on_hover(value: bool) -> void:
	hovered = value
	_refresh()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED: _refresh()
	elif what == NOTIFICATION_UNPAUSED: _sway_last_usec = Time.get_ticks_usec()

func _queue_editor_refresh(_child: Node = null) -> void:
	if _editor_refresh_queued or not is_inside_tree(): return
	_editor_refresh_queued = true
	_refresh_after_editor_changes.call_deferred()

func _refresh_after_editor_changes() -> void:
	_editor_refresh_queued = false
	_editor_refreshing = true
	_refresh()
	_editor_refreshing = false

func _refresh() -> void:
	if not is_inside_tree() or not is_node_ready(): return
	if Engine.is_editor_hint():
		if not child_entered_tree.is_connected(_queue_editor_refresh):
			child_entered_tree.connect(_queue_editor_refresh)
		# Resources can emit changed while the editor is rebuilding an instance.
		if not _editor_refreshing:
			_queue_editor_refresh()
			return
	var visuals := get_node_or_null("Visuals") as Control
	var artwork: Node = visuals if visuals != null else self
	if Engine.is_editor_hint() and visuals != null and not visuals.child_entered_tree.is_connected(_queue_editor_refresh):
		visuals.child_entered_tree.connect(_queue_editor_refresh)
	# A scene already open before Visuals was introduced retains root artwork
	# until Godot replaces the instance. Resolve both layouts without modifying it.
	var background := artwork.get_node_or_null("Background") as NinePatchRect
	var frame := artwork.get_node_or_null("Accent") as NinePatchRect
	var selection := artwork.get_node_or_null("Selection") as NinePatchRect
	var icon := get_node_or_null("%TowerIcon") as TextureRect
	var divider := get_node_or_null("%Divider") as ColorRect
	var shortcut := get_node_or_null("%Shortcut") as Label
	var title := get_node_or_null("%CardTitle") as Control
	var price := get_node_or_null("%Price") as HBoxContainer
	var diagram := get_node_or_null("%TileDiagram") as Control
	if background == null or frame == null or selection == null or icon == null or divider == null or shortcut == null or title == null or price == null or diagram == null:
		set_process(false)
		return
	var gold := price.get_node_or_null("Gold") as TextureRect
	var number := price.get_node_or_null("Number") as Label
	if gold == null or number == null: return
	var animate := not Engine.is_editor_hint() and visuals != null and (_spell_feedback_remaining > 0 or selected or _sway_amount > 0.0 or held_down or hand_focus or absf(_zoom-1.0)>0.0001 or absf(_tilt)>0.001)
	if animate and not is_processing(): _sway_last_usec = Time.get_ticks_usec()
	set_process(animate)
	var definition := card.visual_definition() if card != null else null
	if _tower != definition:
		if is_instance_valid(_tower) and _tower.changed.is_connected(_refresh):
			_tower.changed.disconnect(_refresh)
		_tower = definition
		if _tower != null:
			_tower.changed.connect(_refresh)
	var accent: Color = _tower.accent_color if _tower != null else Color.WHITE
	var shop := presentation == Presentation.SHOP
	background.texture = card.background_texture if card != null and card.background_texture != null else (default_background if shop else DeploymentBackground)
	frame.texture = card.frame_texture if card != null and card.frame_texture != null else (default_frame if shop else DeploymentFrame)
	var outline := accent if shop else accent.lerp(Color("8e9b95"),0.55)
	var highlighted := hovered if shop else hand_focus
	frame.self_modulate = outline.lightened(0.22) if highlighted else outline
	if not shop: frame.self_modulate.a = 1.0 if highlighted else 0.48
	selection.texture = frame.texture
	selection.self_modulate = accent.lightened(0.3)
	selection.visible = selected
	icon.texture = _tower.icon if _tower != null and _tower.icon != null else default_icon
	icon.self_modulate = accent.darkened(icon_darkening)
	divider.color = accent if shop else Color(accent.lerp(Color("aeb8b2"),0.65),0.45)
	shortcut.text = str(key_number)
	var stack := not shop and card != null and card.spell != null
	var count: Label = $Visuals/Content/Layout/Header/StackCount
	count.visible = stack
	if stack: count.text = "×%d" % card.quantity
	$Visuals/SpellShortcut.visible = stack and show_shortcut
	$Visuals/SpellShortcut.text = str(key_number)
	shortcut.visible = not shop and show_shortcut and not stack
	var prefix := card.localized_prefix() if card != null and not shop else ""
	var tower_name: String = _tower.localized_name() if _tower != null else tr("card.unassigned")
	title.show_name_parts(prefix, tower_name, TranslationServer.get_locale().get_slice("_", 0) == "en", shop)
	price.visible = shop and card != null
	gold.texture = coin_texture
	number.text = str(price_override if price_override >= 0 else (card.price if card != null else 0))
	_refresh_affordability(number)
	tooltip_text = tr("event.card.%s.description" % card.special.id) if card != null and card.special != null else ""
	diagram.show_recipe(card, turns, accent)
	if card != null and card.spell != null:
		match card.spell.kind:
			&"fortify": tooltip_text = tr("spell.target_barracks")
			&"rally": tooltip_text = tr("spell.target_defense")
			&"double": tooltip_text = tr("spell.target_pair")
			_: tooltip_text = tr("spell.combat_only")
	if not shop and visuals != null:
		visuals.modulate = Color.WHITE if phase_enabled else Color(0.72, 0.72, 0.72, 0.65)

func _refresh_affordability(number: Label) -> void:
	number.add_theme_color_override("font_color", Color("244c52") if can_afford else Color("c44738"))
	disabled = card == null or not phase_enabled or (presentation == Presentation.SHOP and not can_afford)
