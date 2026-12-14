extends Node3D
## Art Slice G endpoint art (castle goal / enemy camp). Turns its front (+Y in Blender,
## -Z here) toward the road leaving the endpoint cell, and at dusk / night lights a
## flame and a warm light at every "...Lamp" node. Works both inside a terrain
## GridMap (map previews) and on a LevelSession (marker beside "TileMap").
const LAMP_COLOR := Color(1.0, 0.62, 0.3)
## Castle only (the base): two warm lanterns like every tower's (imported_tower_visual.gd).
const LANTERN_COLOR := Color(1.0, 0.74, 0.46)
const STEPS := [Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0)]
const BodyVisual = preload("res://scripts/towers/body_visual.gd")
## Castle sides that can open a second gate, by their model-local outward direction
## (Blender +X / -X / -Y = Godot +X / -X / +Z). The front (-Z) always has the gate.
const SIDES := {"R": Vector3.RIGHT, "L": Vector3.LEFT, "B": Vector3.BACK}
static var _flame: SphereMesh
static var _halo: SphereMesh
var base_level := 1

func _ready() -> void:
	set_base_level(base_level)
	_open_gates([])
	face_road.call_deferred()
	if TimeOfDayPreset.lights_on and not Engine.is_editor_hint(): _light.call_deferred()

static func road_direction(map: GridMap, cell: Vector3i) -> Vector3i:
	for step: Vector3i in STEPS:
		if map.get_cell_item(cell+step) > 0: return step
	return Vector3i.ZERO

func face_road() -> void:
	var marker := get_parent() as Node3D
	if marker == null or not is_inside_tree(): return
	var map: GridMap = marker.grid_map() if marker.has_method("grid_map") else null
	if map == null: map = marker.get_parent().get_node_or_null("TileMap") as GridMap
	if map == null: return
	var cell := map.local_to_map(map.to_local(marker.global_position)); cell.y = 0
	var d := road_direction(map, cell)
	if d == Vector3i.ZERO: return
	var world := (map.global_transform.basis*Vector3(d)).normalized()
	global_rotation.y = atan2(-world.x, -world.z)
	# Every other road into the castle gets its own gate (the Bridge base has two).
	var extra: Array[Vector3] = []
	for step: Vector3i in STEPS:
		if step == d or map.get_cell_item(cell+step) <= 0: continue
		extra.append(global_basis.inverse()*(map.global_transform.basis*Vector3(step)).normalized())
	_open_gates(extra)

## Shows a gate on each castle side facing one of `directions` (model-local), walls elsewhere.
func _open_gates(directions: Array[Vector3]) -> void:
	for key: String in SIDES:
		var wall := find_child("Side%sWall" % key, true, false) as Node3D
		var gate := find_child("Side%sGate" % key, true, false) as Node3D
		if wall == null or gate == null: continue
		var open := directions.any(func(v: Vector3): return v.dot(SIDES[key]) > 0.7)
		gate.visible = open
		wall.visible = not open

## Castle upgrade look: Level<N> / Below<N> dressing (the same rule as the towers), and
## groups recoloured in place (tools/assets/blender/art_slice_g/endpoints.py keeps one
## copy of those parts instead of one per level): the corner towers turn dark grey at
## level 2 and near-black with a gold cornice at level 3, like an upgraded tower, and the
## roofs turn crimson at level 4. Walls and keep stay light, like the early towers.
const SOURCE_COLORS := {"stone_light": Color("CBCAC2"), "stone_mid": Color("B3B2AA"), "stone_dark": Color("878883"), "grout": Color("8E8E87"),
	"roof": Color("A4573C"), "roof_dark": Color("7A3F2C")}
const FORT := {"stone_light": Color("6E727A"), "stone_mid": Color("5D6169"), "stone_dark": Color("3F4247"), "grout": Color("474A50")}
const ROYAL := {"stone_light": Color("3E4046"), "stone_mid": Color("34363B"), "stone_dark": Color("28292D"), "grout": Color("2E3034")}
const GOLD := {"stone_light": Color("D1A53C"), "stone_mid": Color("D1A53C"), "stone_dark": Color("D1A53C"), "grout": Color("D1A53C")}
## Colour swaps per group kind, for base levels 1..4.
const RECOLOR := {
	"Stone": [{}, FORT, ROYAL, ROYAL],
	"Gild": [{}, {}, GOLD, GOLD],
	"Roof": [{}, {}, {}, {"roof": Color("8A2430"), "roof_dark": Color("5E1820")}],
}
static var _recolored := {}
var _original_meshes := {}

func set_base_level(level: int) -> void:
	base_level = level
	BodyVisual.set_level(self, level)
	var look := clampi(level, 1, 4) - 1
	for kind: String in RECOLOR:
		for group: Node in find_children(kind + "*", "Node3D", true, false):
			for piece: MeshInstance3D in group.find_children("*", "MeshInstance3D", true, false):
				if not _original_meshes.has(piece): _original_meshes[piece] = piece.mesh
				piece.mesh = _recolor(_original_meshes[piece], RECOLOR[kind][look])

static func _recolor(source: Mesh, swap: Dictionary) -> Mesh:
	if swap.is_empty() or source == null: return source
	var key := [source.get_rid().get_id(), swap.hash()]
	if _recolored.has(key): return _recolored[key]
	var result := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		if colors != null:
			for i in colors.size():
				var c := colors[i]
				for name: String in swap:
					var from: Color = SOURCE_COLORS[name]
					if absf(c.r-from.r) + absf(c.g-from.g) + absf(c.b-from.b) < 0.03:
						colors[i] = Color(swap[name], c.a)
						break
			arrays[Mesh.ARRAY_COLOR] = colors
		var custom: int = source.surface_get_format(surface) & ((Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, custom)
		result.surface_set_material(surface, source.surface_get_material(surface))
	_recolored[key] = result
	return result

const HitSparks = preload("res://scripts/combat/rendering/hit_sparks.gd")
const PITCH_SECONDS := 0.95

## A newly placed camp is pitched: the tent rises from the ground with a little
## overshoot and wobble, and a ring of dust puffs out. Display only.
func pitch_up(delay := 0.35) -> void:
	var model := get_child(0) as Node3D if get_child_count() > 0 else null
	if model == null: return
	model.scale = Vector3(0.6, 0.02, 0.6)
	model.visible = false
	var motion := create_tween()
	motion.tween_interval(delay)
	motion.tween_callback(func():
		model.visible = true
		HitSparks.hit(global_position+Vector3.UP*0.05, global_position, "dust", self))
	motion.tween_method(func(t: float):
		var rise := 1.0+sin(clampf((t-0.4)/0.6, 0.0, 1.0)*PI*2.0)*(1.0-t)*0.3   # poles up, then a bounce
		model.scale = Vector3(lerpf(0.6, 1.0, ease(t, 0.3)), maxf(0.02, smoothstep(0.0, 0.65, t)*rise), lerpf(0.6, 1.0, ease(t, 0.3)))
		model.rotation.z = sin(t*PI*3.0)*(1.0-t)*0.08, 0.0, 1.0, PITCH_SECONDS)
	motion.tween_callback(func():
		model.scale = Vector3.ONE
		model.rotation.z = 0.0)

func _light() -> void:
	if not is_inside_tree(): return
	if _flame == null:
		_flame = SphereMesh.new(); _flame.radius = .045; _flame.height = .1; _flame.radial_segments = 6; _flame.rings = 3
		_flame.material = SolidMaterials.transparent(Color(1.0, 0.66, 0.25))
		_halo = SphereMesh.new(); _halo.radius = .12; _halo.height = .24; _halo.radial_segments = 8; _halo.rings = 4
		_halo.material = SolidMaterials.transparent(Color(1.0, 0.5, 0.15, 0.3))
	for node in find_children("*", "Node3D", true, false):
		if not String(node.name).ends_with("Lamp"): continue
		for mesh in [_flame, _halo]:
			var part := MeshInstance3D.new(); part.mesh = mesh
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(part)
		var light := OmniLight3D.new(); light.light_color = LAMP_COLOR
		light.light_energy = 1.1; light.omni_range = 1.2; light.position = Vector3.UP*.05
		node.add_child(light)
		var timing := RandomNumberGenerator.new()
		timing.seed = hash(light.global_position)
		var flicker := light.create_tween().set_loops()
		flicker.tween_property(light, "light_energy", 0.85, .2+timing.randf()*.1).set_trans(Tween.TRANS_SINE)
		flicker.tween_property(light, "light_energy", 1.25, .26+timing.randf()*.1).set_trans(Tween.TRANS_SINE)
	if scene_file_path.get_file() == "castle.tscn": _base_lanterns()

## Dusk / night: one lantern on the camera side lights the castle walls and one hangs
## above the keep so the roofs and towers read, sized to the castle as shown.
func _base_lanterns() -> void:
	var box := AABB()
	var first := true
	for node in find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null or not part.is_visible_in_tree(): continue
		var bounds := part.global_transform*part.get_aabb()
		box = bounds if first else box.merge(bounds)
		first = false
	if first: return
	var toward := Vector3(1, 0, 1)
	var camera := get_viewport().get_camera_3d()
	if camera != null: toward = Vector3(camera.global_basis.z.x, 0, camera.global_basis.z.z)
	if toward.length_squared() < 0.001: toward = Vector3(1, 0, 1)
	toward = toward.normalized()
	var centre := box.get_center()
	var half := maxf(box.size.x, box.size.z)*0.5
	_lantern(Vector3(centre.x, box.position.y, centre.z)+toward*(half+0.35)+Vector3.UP*box.size.y*0.6, 1.2, half+1.6)
	_lantern(Vector3(centre.x, box.end.y+0.8, centre.z)+toward*0.3, 0.9, half+1.4)

func _lantern(at: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.name = "BaseLantern"
	light.light_color = LANTERN_COLOR; light.light_energy = energy; light.omni_range = reach
	light.shadow_enabled = false
	add_child(light)
	light.global_position = at
