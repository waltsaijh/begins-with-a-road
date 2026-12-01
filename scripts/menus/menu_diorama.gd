extends Node3D
## Main-menu backdrop in the Art Slice G look: a small sky island where a winding
## road runs from the enemy camp to the castle, lined with towers. On first show the
## tiles rise out of the clouds from the castle outward, the towers drop onto their
## tiles and the camp is pitched. Marching enemies are optional (show_march). Display
## only: no LevelSession, combat or navigation.

const Surface = preload("res://scripts/map/tile/appearance/road_surface.gd")
const Decor = preload("res://scripts/menus/menu_decor.gd")
const BodyVisual = preload("res://scripts/towers/body_visual.gd")
const ROAD_ITEM := 6
const STONE_ITEM := 0
const RISE_DEPTH := 2.2
const TILE_SECONDS := 0.55
const ENEMY_Y := 0.025
## Road corners from the camp to the castle gate (cell coordinates).
const ROUTE: Array[Vector2i] = [Vector2i(0, 0), Vector2i(4, 0), Vector2i(4, 3), Vector2i(1, 3), Vector2i(1, 6),
	Vector2i(6, 6), Vector2i(6, 9), Vector2i(3, 9), Vector2i(3, 13)]
## [tower, anchor cell, body cells relative to the anchor, level]
const TOWERS := [
	["sentry", Vector2i(2, 1), [Vector2i(0, 0)], 3],
	["ballista", Vector2i(2, 4), [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], 2],
	["crossfire", Vector2i(4, 7), [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], 3],
	["mortar", Vector2i(-1, 4), [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], 1],
	["broadside", Vector2i(7, 8), [Vector2i(0, 0), Vector2i(0, 1)], 2],
]
## Marchers in order; speed in cells per second.
## Marchers in order (one shared walking pace keeps the column orderly).
const MARCH := ["soldier", "soldier", "quickfeet", "heavy", "rook", "bomber", "soldier", "scout",
	"quickfeet", "heavy", "soldier", "rook", "bomber", "ravager"]
const MARCH_SPEED := 0.85
const MARCH_GAP := 1.9
@export var play_opening := true
## Enemies marching from the camp to the castle (off: the island stays quiet).
@export var show_march := false
## Backdrop time of day: a whole day, dawn -> morning -> sunny noon -> dusk -> night, holding each, blending between.
@export var cycle_time := true
## Scenery around the island (menu_decor.gd): islands, birds/fireflies, airship, waterfall, petals.
@export var show_decor := true
var decor: Node3D
const CYCLE := [["dawn", 7.0], ["morning", 7.0], ["noon", 7.0], ["dusk", 7.0], ["night", 7.0]]
const BLEND_SECONDS := 4.0
const NIGHT_TEXT := Color(0.93, 0.95, 0.97)
var _presets: Array[TimeOfDayPreset] = []
var _cycle_clock := 0.0
var _lamps: Array[Node3D] = []
var _sky_owned := false
var _held_sky := -1
var _text_defaults := {}

var map: GridMap
var path: Array[Vector2i] = []
var _tiles := {}            # cell -> MeshInstance3D
var _settled_meshes: Dictionary[MeshInstance3D, Mesh] = {}
var _delays := {}           # cell -> seconds
var _age := -0.2
var _opening_done := false
var _last_tile_landing := 0.0
var _rising: Array[Node3D] = []
var _marchers: Array[Dictionary] = []
var _march_clock := 0.0
var _next := 0
var _points := PackedVector3Array()
var _length := 0.0

func _ready() -> void:
	# Turn the island so the castle sits at the back and the march comes toward the camera.
	rotation.y = PI
	_build_route()
	_build_map()
	_build_tiles()
	_build_endpoints()
	_build_towers()
	_build_decor()
	_compute_delays()
	_fit_camera.call_deferred()
	for spec: Array in CYCLE: _presets.append(load("res://assets/data/rendering/time_of_day/%s.tres" % spec[0]))
	_light_lamps.call_deferred()
	if not play_opening:
		_age = 99.0
	else:
		var camp := get_node_or_null("Start/Visual")
		if camp != null and camp.has_method("pitch_up"): camp.pitch_up(float(_delays.get(path[0], 0.0))+TILE_SECONDS-_age)
	_pose_opening()

# ------------------------------------------------------------------ layout
func _build_route() -> void:
	path.clear()
	for i in ROUTE.size()-1:
		var a: Vector2i = ROUTE[i]
		var b: Vector2i = ROUTE[i+1]
		var step := Vector2i(signi(b.x-a.x), signi(b.y-a.y))
		var at := a
		while at != b:
			if path.is_empty() or path[-1] != at: path.append(at)
			at += step
	path.append(ROUTE[-1])
	_points.clear()
	for cell in path: _points.append(_world(cell)+Vector3.UP*ENEMY_Y)
	_length = float(_points.size()-1)

func _build_map() -> void:
	# Logical grid (hidden): lets the camp and castle face the road like in a level.
	map = GridMap.new()
	map.name = "TileMap"
	map.mesh_library = load("res://assets/models/mesh_library.tres")
	map.cell_size = Vector3.ONE
	map.cell_center_y = false
	map.visible = false
	map.collision_layer = 0
	map.collision_mask = 0
	add_child(map)
	for cell in path: map.set_cell_item(Vector3i(cell.x, 0, cell.y), ROAD_ITEM)
	for tower: Array in TOWERS:
		for offset: Vector2i in tower[2]:
			var at: Vector2i = tower[1]+offset
			map.set_cell_item(Vector3i(at.x, 0, at.y), STONE_ITEM)

func _build_tiles() -> void:
	var surface := Surface.new()
	var terminals: Array[Vector2i] = [path[-1], path[0]]
	surface.prepare(map, {}, terminals)
	for cell in map.get_used_cells():
		var id: int = surface.item(map, cell, map.get_cell_item(cell))
		var mesh := surface.library.get_item_mesh(id) if id >= 0 else null
		if mesh == null: continue
		var tile := MeshInstance3D.new()
		tile.mesh = mesh
		if play_opening:
			_settled_meshes[tile] = mesh
			var enclosed := surface.item(map, cell, map.get_cell_item(cell), true)
			tile.mesh = surface.library.get_item_mesh(enclosed)
		tile.position = _world(Vector2i(cell.x, cell.z))
		add_child(tile)
		_tiles[Vector2i(cell.x, cell.z)] = tile

func _build_endpoints() -> void:
	for spec in [["Start", "res://scenes/maps/components/start_point.tscn", path[0]], ["Goal", "res://scenes/maps/components/goal_point.tscn", path[-1]]]:
		var marker := (load(spec[1]) as PackedScene).instantiate() as Node3D
		_strip_scripts(marker)
		marker.name = spec[0]
		marker.position = _world(spec[2])+Vector3.UP*0.0305
		add_child(marker)
		_attach(marker, spec[2])

func _build_towers() -> void:
	for spec: Array in TOWERS:
		var definition: TowerDefinition = load("res://assets/data/towers/%s.tres" % spec[0])
		var body: Array[Vector2i] = []
		for offset: Vector2i in spec[2]: body.append(offset)
		var visual := BodyVisual.create(definition, body)
		BodyVisual.set_level(visual, int(spec[3]))
		visual.position = _world(spec[1])+Vector3.UP*0.025
		add_child(visual)
		if visual.has_method("set_wave_motion"): visual.set_wave_motion.call_deferred(true)
		_attach(visual, spec[1], 0.12)

func _build_decor() -> void:
	if not show_decor: return
	var bounds := AABB(_world(path[0]), Vector3.ZERO)
	for cell: Vector2i in _tiles: bounds = bounds.expand(_world(cell))
	decor = Decor.new()
	decor.name = "Decor"
	decor.area = bounds.grow(0.5)
	add_child(decor)

# ------------------------------------------------------------------ opening
func _compute_delays() -> void:
	# Breadth-first from the castle over every placed cell, like the level opening.
	var goal := path[-1]
	var distance := {goal: 0}
	var queue: Array[Vector2i] = [goal]
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at+step
			if _tiles.has(next) and not distance.has(next):
				distance[next] = int(distance[at])+1
				queue.append(next)
	var farthest := 1
	for cell: Vector2i in _tiles:
		if not distance.has(cell): distance[cell] = absi(cell.x-goal.x)+absi(cell.y-goal.y)
		farthest = maxi(farthest, int(distance[cell]))
	var step_seconds := minf(0.08, 1.7/farthest)
	_last_tile_landing = farthest*step_seconds+TILE_SECONDS
	for cell: Vector2i in _tiles: _delays[cell] = float(distance[cell])*step_seconds

## Things standing on a tile rise with it (and drop in a beat after it lands).
func _attach(node: Node3D, cell: Vector2i, lag := 0.0) -> void:
	node.set_meta("menu_cell", cell)
	node.set_meta("menu_lag", lag)
	node.set_meta("menu_rest", node.position)
	_rising.append(node)

func _pose_opening() -> void:
	for cell: Vector2i in _tiles:
		var tile: MeshInstance3D = _tiles[cell]
		var t := clampf((_age-float(_delays[cell]))/TILE_SECONDS, 0.0, 1.0)
		tile.visible = t > 0.0
		tile.position.y = -RISE_DEPTH*pow(1.0-t, 3.0)
	for node in _rising:
		var cell: Vector2i = node.get_meta("menu_cell")
		var lag: float = node.get_meta("menu_lag")
		var rest: Vector3 = node.get_meta("menu_rest")
		var start := float(_delays.get(cell, 0.0))+lag
		var t := clampf((_age-start)/TILE_SECONDS, 0.0, 1.0)
		node.visible = t > 0.0
		# Towers and guards drop in from above; markers rise with their tile.
		node.position = rest+(Vector3.UP*0.9*pow(1.0-t, 2.0) if lag > 0.0 else Vector3.DOWN*RISE_DEPTH*pow(1.0-t, 3.0))
	if not _opening_done and _age > _last_tile_landing:
		# A settled tile can still expose a side while its neighbour is moving.
		for tile: MeshInstance3D in _settled_meshes:
			tile.mesh = _settled_meshes[tile]
		_settled_meshes.clear()
		_opening_done = true

func _notification(what: int) -> void:
	# Hand the sky back the moment the island is hidden (map selection sets its own).
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree(): _release_sky()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if cycle_time: _advance_sky(delta)
	_age += delta
	if _age < _last_tile_landing+1.0 or not _opening_done: _pose_opening()
	if _opening_done and show_march: _march(delta)

# ------------------------------------------------------------------ march
func _march(delta: float) -> void:
	_march_clock -= delta
	if _march_clock <= 0.0:
		var troop_name: String = MARCH[_next % MARCH.size()]
		_next += 1
		_spawn(troop_name, MARCH_SPEED)
		_march_clock = MARCH_GAP/MARCH_SPEED*(1.8 if troop_name == "ravager" else 1.0)
	# Keep the column in file: nobody walks through the one ahead (big ones need more room).
	var ahead := INF
	var ahead_room := 0.0
	for m: Dictionary in _marchers:
		var room := maxf(float(m.room), ahead_room)
		m.distance = minf(float(m.distance)+float(m.speed)*delta, ahead-room)
		ahead = float(m.distance)
		ahead_room = float(m.room)
	for i in range(_marchers.size()-1, -1, -1):
		var m: Dictionary = _marchers[i]
		var node: Node3D = m.node
		if m.distance >= _length:
			# Into the castle gate: shrink away.
			var fade := clampf((m.distance-_length)/0.5, 0.0, 1.0)
			node.scale = Vector3.ONE*float(m.scale)*(1.0-fade)
			if fade >= 1.0:
				node.queue_free()
				_marchers.remove_at(i)
			continue
		if float(m.distance) < 0.0:
			node.visible = false
			continue
		node.visible = true
		var index := floori(m.distance)
		var a := _points[index]
		var b := _points[mini(index+1, _points.size()-1)]
		var at := a.lerp(b, m.distance-index)
		node.position = at
		if b.distance_squared_to(a) > 0.0001:
			var yaw := atan2(-(b.x-a.x), -(b.z-a.z))
			node.rotation.y = lerp_angle(node.rotation.y, yaw, 1.0-exp(-10.0*delta))
		node.scale = Vector3.ONE*float(m.scale)*minf(1.0, m.distance*2.0+0.05)
		if node.has_method("advance_motion"): node.advance_motion(delta, 1.0)

func _spawn(troop_name: String, speed: float) -> void:
	var troop: Troop = load("res://assets/data/troops/%s.tres" % troop_name)
	if troop == null or troop.model == null: return
	var node := troop.model.instantiate() as Node3D
	var scale := troop.model_scale.x if troop.model_scale != Vector3.ZERO else 1.0
	node.position = _points[0]
	add_child(node)
	_marchers.append({"node": node, "distance": 0.0, "speed": speed, "scale": scale, "room": 1.6 if troop.body_size == "large" and troop_name == "ravager" else 0.75})

# ------------------------------------------------------------------ time of day
## Light every torch, lamp and beacon once; the cycle shows them only after dark.
func _light_lamps() -> void:
	var before := {}
	for node in find_children("*", "", true, false): before[node] = true
	for node in get_children():
		if node.has_method("_light_lamps"): node._light_lamps()
	var camp := get_node_or_null("Start/Visual")
	var castle := get_node_or_null("Goal/Visual")
	for visual in [camp, castle]:
		if visual != null and visual.has_method("_light"): visual._light()
	for node in find_children("*", "Node3D", true, false):
		if not before.has(node) and (node is OmniLight3D or node is MeshInstance3D): _lamps.append(node)
	_show_lamps(false)

func _show_lamps(on: bool) -> void:
	for lamp in _lamps:
		if is_instance_valid(lamp): lamp.visible = on

func _advance_sky(delta: float) -> void:
	var total := 0.0
	for spec: Array in CYCLE: total += float(spec[1])+BLEND_SECONDS
	_cycle_clock = fposmod(_cycle_clock+delta, total)
	# Which preset we are on, and how far into the blend toward the next one.
	var at := 0.0
	var index := 0
	var blend := 0.0
	for i in CYCLE.size():
		var hold := float(CYCLE[i][1])
		if _cycle_clock < at+hold:
			index = i; blend = 0.0; break
		if _cycle_clock < at+hold+BLEND_SECONDS:
			index = i; blend = smoothstep(0.0, 1.0, (_cycle_clock-at-hold)/BLEND_SECONDS); break
		at += hold+BLEND_SECONDS
	# Reapply on return from map selection, and on every actual blend step.
	if _sky_owned and blend == 0.0 and index == _held_sky: return
	_held_sky = index if blend == 0.0 else -1
	var a := _presets[index]
	var b := _presets[(index+1) % _presets.size()]
	var night := _weight("night", index, blend)
	# Dusk counts as dark too: dark-teal text vanishes on the orange-pink clouds.
	var dark := night+_weight("dusk", index, blend)
	if decor != null: decor.night = night
	var stage := get_parent()
	var sun := stage.get_node_or_null("Sun") as DirectionalLight3D
	var world := stage.get_node_or_null("Environment") as WorldEnvironment
	if sun != null:
		sun.light_color = a.sun_color.lerp(b.sun_color, blend)
		sun.light_energy = lerpf(a.sun_energy, b.sun_energy, blend)
		var ra := a.sun_rotation_degrees*PI/180.0
		var rb := b.sun_rotation_degrees*PI/180.0
		sun.rotation = Vector3(lerp_angle(ra.x, rb.x, blend), lerp_angle(ra.y, rb.y, blend), lerp_angle(ra.z, rb.z, blend))
	if world != null and world.environment != null:
		if not _sky_owned: world.environment = world.environment.duplicate()
		world.environment.background_color = a.background_color.lerp(b.background_color, blend)
		world.environment.ambient_light_color = a.ambient_color.lerp(b.ambient_color, blend)
		world.environment.ambient_light_energy = lerpf(a.ambient_energy, b.ambient_energy, blend)
	_sky_owned = true
	TimeOfDayPreset.set_clouds(a.cloud_low.lerp(b.cloud_low, blend), a.cloud_high.lerp(b.cloud_high, blend))
	RenderingServer.global_shader_parameter_set(&"night_sky", night)
	RenderingServer.global_shader_parameter_set(&"sun_glow", lerpf(a.sun_glow, b.sun_glow, blend))
	_show_lamps(dark > 0.5)
	_tint_menu_text(dark)

func _weight(id: String, index: int, blend: float) -> float:
	var w := 0.0
	if CYCLE[index][0] == id: w += 1.0-blend
	if CYCLE[(index+1) % CYCLE.size()][0] == id: w += blend
	return w

## The menu's dark-teal text turns light as the sky darkens, and a soft dark
## shade fades in behind the left-hand column, so the text stays readable over
## the bright dusk clouds and the busy night sky.
const SHADE_ALPHA := 0.8
var _last_tint := -1.0
var _shade: TextureRect
func _tint_menu_text(dark: float) -> void:
	if is_equal_approx(dark, _last_tint): return
	_last_tint = dark
	var home := get_node_or_null("../../Interface/Home") as Control
	if home == null: return
	if _shade == null and dark > 0.0: _shade = _make_shade(home)
	if _shade != null:
		_shade.modulate.a = SHADE_ALPHA*dark
		_shade.visible = dark > 0.0
	for control in home.find_children("*", "Control", true, false):
		if not (control is Label or control is Button): continue
		for key in (["font_color"] if control is Label else ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]):
			var id := "%s/%s" % [control.get_instance_id(), key]
			if not _text_defaults.has(id): _text_defaults[id] = control.get_theme_color(key)
			var base: Color = _text_defaults[id]
			# Back to the captured colour (not remove: scenes may author their own overrides).
			control.add_theme_color_override(key, base.lerp(Color(NIGHT_TEXT, base.a), dark))
		control.add_theme_color_override("font_outline_color", Color(HudTextPalette.OUTLINE, HudTextPalette.OUTLINE.a*dark))
		control.add_theme_constant_override("outline_size", HudTextPalette.OUTLINE_SIZE if dark > 0.0 else 0)

func _make_shade(home: Control) -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.06, 0.08, 0.14, 1.0))
	gradient.set_color(1, Color(0.06, 0.08, 0.14, 0.0))
	gradient.add_point(0.55, Color(0.06, 0.08, 0.14, 0.75))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	var shade := TextureRect.new()
	shade.name = "DuskShade"
	shade.texture = texture
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.anchor_bottom = 1.0
	shade.anchor_right = 0.45
	home.add_child(shade)
	home.move_child(shade, 0)
	return shade

## Hand the globals back (map selection and levels set their own).
func _release_sky() -> void:
	if not _sky_owned: return
	_sky_owned = false
	TimeOfDayPreset.reset_clouds()
	RenderingServer.global_shader_parameter_set(&"night_sky", 0.0)
	RenderingServer.global_shader_parameter_set(&"sun_glow", 0.0)
	_tint_menu_text(0.0)

func _exit_tree() -> void:
	_release_sky()

# ------------------------------------------------------------------ helpers
func _world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x+0.5, 0.0, cell.y+0.5)

func _strip_scripts(node: Node) -> void:
	# Endpoint markers carry gameplay scripts; only their Visual (camp/castle) stays live.
	if node.name != "Visual" and node.get_script() != null and not node.get_script().resource_path.ends_with("endpoint_visual.gd"):
		node.set_script(null)
	for child in node.get_children():
		if child.name != "Visual": _strip_scripts(child)

## Keep the original framing (island on the right, menu on the left) for this island.
func _fit_camera() -> void:
	var camera := get_parent().get_node_or_null("Camera3D") as Camera3D
	if camera == null: return
	var bounds := AABB(_world(path[0]), Vector3.ZERO)
	for cell: Vector2i in _tiles: bounds = bounds.expand(global_transform*_world(cell))
	bounds = bounds.grow(1.5)
	var center := bounds.get_center()
	var radius := bounds.size.length()*0.5
	var distance := radius/tan(deg_to_rad(camera.fov*0.5))*0.72
	camera.global_position = center+camera.global_basis.z*distance
	var aspect := 16.0/9.0
	var viewport := get_viewport()
	if viewport != null:
		var size := viewport.get_visible_rect().size
		if size.y > 0.0: aspect = size.x/size.y
	camera.h_offset = -distance*tan(deg_to_rad(camera.fov*0.5))*aspect*0.32
	camera.v_offset = 0.0
