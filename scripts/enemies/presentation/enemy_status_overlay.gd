extends Control
## Editable appearance is sampled once; ordered quads use one 2D MultiMesh.
const Batch = preload("res://scripts/enemies/presentation/enemy_status_batch.gd")
const Atlas = preload("res://scripts/enemies/presentation/enemy_status_atlas.gd")
@export var icon_gap := 2.0
## Uninjured, unshielded enemies show no health bar, so a full wave does not bury the road
## under bars. Skill wind-ups and effect icons still show.
@export var hide_full_health := true
## Health / skill bars and icons are drawn semi-transparent.
@export_range(0.1, 1.0, 0.05) var opacity := 0.45:
	set(value):
		opacity = value
		if batch != null and batch.material is ShaderMaterial: (batch.material as ShaderMaterial).set_shader_parameter("opacity", opacity)
@export var icon_bob_pixels := 1.5
var _icon_phase := 0.0
var renderer: MultiMeshInstance3D
var batch: MultiMeshInstance2D
var _atlas: RefCounted
var _frames: Array[Rect2] = []
var _bounds: Array[Rect2] = []
var _flat: Array[bool] = []
var _update_queued := false
var _atlas_ready := false
var _bar_size: Vector2
var _skill_size: Vector2
var _skill_position: Vector2
var _icon_size: Vector2
var _icon_y: float
var _health_color: Color
var _shield_color: Color
var _skill_color: Color
@onready var appearance: Control = $Appearance

class FrameCanvas extends Control:
	var styles: Array[StyleBox] = []
	var rectangles: Array[Rect2] = []
	func _draw() -> void:
		for i in styles.size(): draw_style_box(styles[i], rectangles[i])

func _ready() -> void:
	process_priority = 110
	add_to_group(&"enemy_status_overlay")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	appearance.hide()
	batch = Batch.new()
	batch.name = "StatusBatch"
	add_child(batch)
	batch.clear()
	(batch.material as ShaderMaterial).set_shader_parameter("opacity", opacity)
	_atlas = Atlas.new()
	batch.texture = _atlas.texture
	set_process(false)
	_prepare_appearance()

func _prepare_appearance() -> void:
	_bar_size = appearance.size
	var skill: ColorRect = appearance.get_node("Skill")
	var icon: Control = appearance.get_node("Icon")
	_skill_size = skill.size
	_skill_position = skill.position
	_icon_size = icon.size
	_icon_y = icon.position.y
	_health_color = appearance.get_node("Health").color
	_shield_color = appearance.get_node("Shield").color
	_skill_color = skill.color
	var frame: StyleBox = appearance.get_node("Background").get_theme_stylebox("panel")
	var styles: Array[StyleBox] = [frame, frame]
	var sizes: Array[Vector2] = [_bar_size, _skill_size]
	var canvas := FrameCanvas.new()
	canvas.styles = styles
	var extent := Vector2i.ZERO
	var backgrounds := PackedColorArray()
	var borders := PackedColorArray()
	var rectangles: Array[Vector4] = []
	var widths: Array[Vector4] = []
	for i in sizes.size():
		var bounds := Rect2(Vector2.ZERO, sizes[i])
		if styles[i] is StyleBoxFlat or styles[i] is StyleBoxTexture:
			bounds = bounds.grow_individual(styles[i].get_expand_margin(SIDE_LEFT), styles[i].get_expand_margin(SIDE_TOP), styles[i].get_expand_margin(SIDE_RIGHT), styles[i].get_expand_margin(SIDE_BOTTOM))
		if styles[i] is StyleBoxFlat and styles[i].shadow_size > 0:
			bounds = bounds.merge(Rect2(bounds.position+styles[i].shadow_offset, bounds.size).grow(styles[i].shadow_size))
		var content := bounds
		bounds = Rect2(bounds.position.floor()-Vector2.ONE, bounds.end.ceil()-bounds.position.floor()+Vector2.ONE*2)
		_bounds.append(bounds)
		var simple: bool = styles[i] is StyleBoxFlat and styles[i].shadow_size == 0 and styles[i].skew == Vector2.ZERO and not styles[i].border_blend and styles[i].corner_radius_top_left == 0 and styles[i].corner_radius_top_right == 0 and styles[i].corner_radius_bottom_left == 0 and styles[i].corner_radius_bottom_right == 0
		_flat.append(simple)
		backgrounds.append(styles[i].bg_color if simple and styles[i].draw_center else Color.TRANSPARENT)
		borders.append(styles[i].border_color if simple else Color.TRANSPARENT)
		rectangles.append(Vector4(content.position.x-bounds.position.x, content.position.y-bounds.position.y, content.end.x-bounds.position.x, content.end.y-bounds.position.y))
		widths.append(Vector4(styles[i].border_width_left, styles[i].border_width_top, styles[i].border_width_right, styles[i].border_width_bottom) if simple else Vector4.ZERO)
		canvas.rectangles.append(Rect2(Vector2(1, extent.y+1)-bounds.position, sizes[i]))
		extent.x = maxi(extent.x, ceili(bounds.size.x)+2)
		extent.y += ceili(bounds.size.y)+2
	var shader_material := batch.material as ShaderMaterial
	shader_material.set_shader_parameter("frame_backgrounds", backgrounds)
	shader_material.set_shader_parameter("frame_borders", borders)
	shader_material.set_shader_parameter("frame_rects", rectangles)
	shader_material.set_shader_parameter("frame_widths", widths)
	# Rectangular styles stay analytical, avoiding blur at fractional UI scales.
	if not false in _flat:
		canvas.free()
		_atlas.seal()
		_atlas.upload()
		_atlas_ready = true
		_process(0.0)
		return
	var picture: Image
	if DisplayServer.get_name() == "headless":
		# No pixels are inspected without a display; data-only checks stay usable.
		picture = Image.create_empty(maxi(1, extent.x), maxi(1, extent.y), false, Image.FORMAT_RGBA8)
		canvas.free()
	else:
		var viewport := SubViewport.new()
		viewport.size = extent
		viewport.transparent_bg = true
		viewport.disable_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(viewport)
		viewport.add_child(canvas)
		await RenderingServer.frame_post_draw
		if not is_inside_tree(): return
		picture = viewport.get_texture().get_image()
		viewport.queue_free()
		# Transparent render targets store premultiplied RGB; atlas samples use mix.
		for y in picture.get_height():
			for x in picture.get_width():
				var color := picture.get_pixel(x, y)
				if color.a > 0.0:
					picture.set_pixel(x, y, Color(color.r/color.a, color.g/color.a, color.b/color.a, color.a))
	picture.convert(Image.FORMAT_RGBA8)
	var top := 1
	for bounds in _bounds:
		_frames.append(_atlas.add_image(picture.get_region(Rect2i(Vector2i(1, top), Vector2i(bounds.size)))))
		top += int(bounds.size.y)+2
	_atlas.seal()
	_atlas.upload()
	_atlas_ready = true
	_process(0.0)

func clear() -> void:
	if batch != null: batch.clear()
	if _atlas != null: _atlas.clear_icons()

func request_update() -> void:
	if _update_queued: return
	_update_queued = true
	_flush_update.call_deferred()

func _flush_update() -> void:
	_update_queued = false
	if is_inside_tree(): _process(0.0)

static func is_uninjured(enemy: Node3D) -> bool:
	return enemy.health >= enemy.max_health and enemy.shield <= 0.0

static func health_fills(enemy: Node3D) -> Vector2:
	var capacity: float = maxf(0.0, enemy.max_health)+maxf(0.0, enemy.max_shield)
	if capacity <= 0.0: return Vector2.ZERO
	return Vector2(clampf(enemy.health, 0.0, enemy.max_health), clampf(enemy.shield, 0.0, enemy.max_shield))/capacity

func _process(delta: float) -> void:
	if not _atlas_ready: return
	if not get_tree().paused:
		_icon_phase = fmod(_icon_phase + delta * TAU / 1.6, TAU)
	batch.begin()
	var camera := get_viewport().get_camera_3d()
	var drew_friendly := false
	if camera != null:
		var viewport := get_viewport_rect().grow(64)
		if renderer != null and renderer.is_visible_in_tree(): _draw_enemies(camera, viewport)
		drew_friendly = _draw_friendlies(camera, viewport)
	_atlas.upload()
	batch.submit()
	# The enemy renderer starts this overlay; it idles once nothing is left to draw.
	if drew_friendly: set_process(true)
	elif renderer == null or renderer.units.is_empty(): set_process(false)

## Barracks soldiers (group "friendly_status") share the enemies' health bar:
## same frame, fill colour, opacity and "hidden at full health" rule.
func _draw_friendlies(camera: Camera3D, viewport: Rect2) -> bool:
	var drew := false
	for unit: Node3D in get_tree().get_nodes_in_group(&"friendly_status"):
		if unit.dead or not unit.is_visible_in_tree(): continue
		var ratio: float = unit.health_ratio()
		if hide_full_health and ratio >= 1.0: continue
		var head: Vector3 = unit.bar_anchor()
		if camera.is_position_behind(head): continue
		var center := camera.unproject_position(head)
		if not viewport.has_point(center): continue
		var origin := (center-_bar_size*Vector2(0.5, 1)).round()
		_frame(0, origin)
		batch.append(Rect2(origin, Vector2(_bar_size.x*ratio, _bar_size.y)), _atlas.white, _health_color)
		drew = true
	return drew

## Called by soldiers when they take damage, so bars show between enemy updates.
func wake() -> void:
	if _atlas_ready and not is_processing(): set_process(true)

func _draw_enemies(camera: Camera3D, viewport: Rect2) -> void:
	for i in renderer.units.size():
		var enemy: Node3D = renderer.units[i]
		if not enemy.can_be_targeted(): continue
		var healing: float = clampf(enemy.heal_flash, 0.0, 1.0)
		var show_health := not hide_full_health or not is_uninjured(enemy) or healing > 0.0
		var show_skill: bool = is_finite(enemy.skill_progress) and enemy.skill_progress >= 0.0
		if not show_health and not show_skill and enemy.effect_icons.is_empty(): continue
		var head: Vector3 = renderer.head_positions[i]
		if camera.is_position_behind(head): continue
		var center := camera.unproject_position(head)
		if not viewport.has_point(center): continue
		var origin := (center-_bar_size*Vector2(0.5, 1)).round()
		if show_health:
			var fills := health_fills(enemy)
			_frame(0, origin)
			batch.append(Rect2(origin, Vector2(_bar_size.x*fills.x, _bar_size.y)), _atlas.white, _health_color.lerp(HEAL_COLOR, healing*0.8))
			batch.append(Rect2(origin+Vector2(_bar_size.x*fills.x, 0), Vector2(_bar_size.x*fills.y, _bar_size.y)), _atlas.white, _shield_color)
		if show_skill:
			var skill_origin := origin+_skill_position
			_frame(1, skill_origin)
			batch.append(Rect2(skill_origin, Vector2(_skill_size.x*clampf(enemy.skill_progress, 0, 1), _skill_size.y)), _atlas.white, _skill_color)
		if healing > 0.0: _heal_plus(Vector2(center.x+_bar_size.x*0.5+5.0, origin.y), healing)
		var count: int = enemy.effect_icons.size()
		if count == 0: continue
		var width: float = count*_icon_size.x+maxi(0, count-1)*icon_gap
		var bob := roundf(icon_bob_pixels * sin(_icon_phase + enemy.enemy_id * 2.4))
		var icon_origin := Vector2(roundf(center.x-width*0.5), origin.y+_icon_y+bob)
		for id: StringName in enemy.effect_icons:
			var region: Rect2 = _atlas.icon(enemy.effect_icons[id])
			batch.append(Rect2(icon_origin, _icon_size), region)
			icon_origin.x += _icon_size.x+icon_gap

const HEAL_COLOR := Color("5fd08a")
const PLUS_SIZE := 13.0
const PLUS_STROKE := 4.0
const PLUS_RISE := 20.0

## A green "+" that rises and fades beside the health bar after a heal.
func _heal_plus(anchor: Vector2, healing: float) -> void:
	var t := 1.0-healing
	var alpha := minf(1.0, healing*2.0)
	var size := PLUS_SIZE*(0.8+0.35*sin(minf(1.0, t*4.0)*PI*0.5))
	var c := (anchor+Vector2(0, -PLUS_RISE*t)).round()
	var solid := Rect2(-1.0-_atlas.white.position.x, _atlas.white.position.y, _atlas.white.size.x, _atlas.white.size.y)
	var edge := Color(0.08, 0.22, 0.12, alpha*0.85)
	var fill := Color(HEAL_COLOR, alpha)
	for grow in [1.0, 0.0]:
		var tint: Color = edge if grow > 0.0 else fill
		batch.append(Rect2(c-Vector2(size*0.5+grow, PLUS_STROKE*0.5+grow), Vector2(size+grow*2, PLUS_STROKE+grow*2)), solid, tint)
		batch.append(Rect2(c-Vector2(PLUS_STROKE*0.5+grow, size*0.5+grow), Vector2(PLUS_STROKE+grow*2, size+grow*2)), solid, tint)

func _frame(index: int, origin: Vector2) -> void:
	var bounds := _bounds[index]
	var region := Rect2(index, bounds.size.x, bounds.size.y, -1) if _flat[index] else _frames[index]
	batch.append(Rect2(origin+bounds.position, bounds.size), region)
