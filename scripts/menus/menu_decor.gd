extends Node3D
## Optional scenery around the main-menu sky island (menu_diorama.gd builds it):
## distant floating islands (two with waterfalls), a flock of birds by day /
## drifting fireflies by night, a small airship circling the island, and petals
## blowing past. Each piece has its own switch. Display only.
const DistantIslands = preload("res://scripts/environment/distant_islands.gd")
const BodyVisual = preload("res://scripts/towers/body_visual.gd")
@export var islands := true
@export var birds := true
@export var airship := true
@export var waterfall := true
@export var petals := true

## Island footprint in this node's local space (set by the diorama before add_child).
var area := AABB()
## 0 by day, 1 at night: birds give way to fireflies, the airship lights its lamp.
var night := 0.0

var _clock := 0.0
var _islands: Node3D
var _flock: Array[Node3D] = []
var _flock_clock := 3.0
var _flock_from := Vector3.ZERO
var _flock_to := Vector3.ZERO
var _fireflies: Array[MeshInstance3D] = []
var _firefly_material: StandardMaterial3D
var _ship: Node3D
var _ship_lamp: MeshInstance3D
var _petals: Array[MeshInstance3D] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 2207
	# After the diorama frames its camera (also deferred), so islands can avoid the menu column.
	if islands: get_tree().create_timer(0.05).timeout.connect(_build_islands)
	if birds: _build_flock()
	if birds: _build_fireflies()
	if airship: _build_airship()
	if petals: _build_petals()

# ------------------------------------------------------------------ islands
## Distant islands (the level's meshes) in a loose ring, kept to the right of the
## menu column and inside the frame; the two nearest carry waterfalls.
func _build_islands() -> void:
	var camera := get_viewport().get_camera_3d()
	_islands = Node3D.new()
	_islands.name = "Islands"
	add_child(_islands)
	var size := get_viewport().get_visible_rect().size
	var centre := area.get_center()
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < 8 and tries < 800:
		tries += 1
		var angle := _rng.randf()*TAU
		var reach := _rng.randf_range(0.55, 1.25)*area.size.length()*0.5+_rng.randf_range(2.5, 9.0)
		var at := centre+Vector3(cos(angle)*reach, _rng.randf_range(-2.6, -0.6), sin(angle)*reach)
		if placed.any(func(q: Vector3): return Vector2(q.x, q.z).distance_to(Vector2(at.x, at.z)) < 3.2): continue
		if camera != null:
			var world := global_transform*at
			if camera.is_position_behind(world): continue
			var screen := camera.unproject_position(world)
			if screen.x < size.x*0.46 or screen.x > size.x*0.98 or screen.y < size.y*0.12 or screen.y > size.y*0.9: continue
		placed.append(at)
	placed.sort_custom(func(a: Vector3, b: Vector3): return a.y > b.y)
	for k in placed.size():
		var island := MeshInstance3D.new()
		island.mesh = DistantIslands.MESHES[k % DistantIslands.MESHES.size()]
		island.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var scale := _rng.randf_range(0.7, 1.15)*lerpf(1.0, 1.35, inverse_lerp(-0.6, -2.6, placed[k].y))
		island.transform = Transform3D(Basis(Vector3.UP, _rng.randf()*TAU).scaled(Vector3.ONE*scale), placed[k])
		island.set_meta("rest", island.position)
		island.set_meta("phase", _rng.randf()*TAU)
		_islands.add_child(island)
		if waterfall and k < 2: _add_waterfall(island)

# ------------------------------------------------------------------ birds / fireflies
func _bird() -> Node3D:
	var bird := Node3D.new()
	var ink := SolidMaterials.opaque(Color(0.2, 0.24, 0.3))
	for side in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.32, 0.015, 0.09)
		wing.mesh = mesh
		wing.material_override = ink
		wing.position = Vector3(0.16*side, 0, 0)
		wing.name = "WingL" if side < 0 else "WingR"
		var pivot := Node3D.new()
		pivot.name = wing.name+"Pivot"
		pivot.add_child(wing)
		bird.add_child(pivot)
	var body := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(0.06, 0.05, 0.2)
	body.mesh = shape
	body.material_override = ink
	bird.add_child(body)
	return bird

func _build_flock() -> void:
	for i in 6:
		var bird := _bird()
		bird.visible = false
		bird.scale = Vector3.ONE*0.55
		bird.set_meta("offset", Vector3(-0.55*(i % 3)+_rng.randf_range(-.1, .1), _rng.randf_range(-.15, .15), 0.5*(i/3)+0.45*(i % 3)))
		bird.set_meta("phase", _rng.randf()*TAU)
		add_child(bird)
		_flock.append(bird)

func _start_flight() -> void:
	var centre := area.get_center()
	var reach := area.size.length()*0.75+4.0
	var angle := _rng.randf_range(-0.6, 0.6)+PI*0.25
	var dir := Vector3(cos(angle), 0, sin(angle))
	_flock_from = centre-dir*reach+Vector3.UP*_rng.randf_range(3.5, 4.5)
	_flock_to = centre+dir*reach+Vector3.UP*_rng.randf_range(4.0, 5.0)

func _build_fireflies() -> void:
	_firefly_material = SolidMaterials.transparent(Color(1.0, 0.88, 0.5, 0.0))
	_firefly_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_firefly_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.09, 0.09)
	for i in 22:
		var fly := MeshInstance3D.new()
		fly.mesh = mesh
		fly.material_override = _firefly_material
		fly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var home := Vector3(_rng.randf_range(area.position.x-1, area.end.x+1), _rng.randf_range(0.2, 1.6), _rng.randf_range(area.position.z-1, area.end.z+1))
		fly.set_meta("home", home)
		fly.set_meta("phase", _rng.randf()*TAU)
		fly.position = home
		fly.visible = false
		add_child(fly)
		_fireflies.append(fly)

# ------------------------------------------------------------------ airship
## The broadside tower's own airship (Lv.3 hull), lifted off its dock to patrol.
func _build_airship() -> void:
	_ship = Node3D.new()
	_ship.name = "Airship"
	var definition: TowerDefinition = load("res://assets/data/towers/broadside.tres")
	var body: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1)]
	var tower := BodyVisual.create(definition, body)
	BodyVisual.set_level(tower, 3)
	var hull := tower.find_child("BWAR_G_broadside__Airship", true, false) as Node3D
	if hull != null:
		hull.get_parent().remove_child(hull)
		hull.owner = null
		hull.transform = Transform3D.IDENTITY
		_ship.add_child(hull)
	tower.free()
	_ship_lamp = MeshInstance3D.new()
	var bulb := SphereMesh.new()
	bulb.radius = 0.06
	bulb.height = 0.12
	_ship_lamp.mesh = bulb
	_ship_lamp.position = Vector3(0, -0.32, 0.75)
	var glow := SolidMaterials.opaque(Color(1.0, 0.85, 0.5))
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.75, 0.35)
	_ship_lamp.material_override = glow
	_ship.add_child(_ship_lamp)
	_ship.scale = Vector3.ONE*1.1
	add_child(_ship)

# ------------------------------------------------------------------ waterfall / petals
var _water_material: ShaderMaterial
func _water() -> ShaderMaterial:
	if _water_material != null: return _water_material
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
void fragment() {
	float streak = fract(UV.y*2.5 - TIME*1.1 + sin(UV.x*17.0)*0.2);
	float lane = 0.65 + 0.35*sin(UV.x*29.0 + 1.3);
	float body = smoothstep(0.0, 0.4, streak) * lane;
	float edges = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
	float fade = smoothstep(1.0, 0.45, UV.y);
	ALBEDO = mix(vec3(0.66, 0.83, 0.95), vec3(1.0), body);
	ALPHA = (0.6 + 0.35*body) * edges * fade;
}
"""
	_water_material = ShaderMaterial.new()
	_water_material.shader = shader
	return _water_material

## A thin fall off the island's rim down into the clouds, with a puff of spray.
func _add_waterfall(island: MeshInstance3D) -> void:
	var box := island.mesh.get_aabb()
	var drop := 2.6
	var fall := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(box.size.x*0.16, drop)
	fall.mesh = quad
	fall.material_override = _water()
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Front rim (local +Z of the island), from just under the grass top.
	fall.position = Vector3(box.get_center().x, box.end.y-0.08-drop*0.5, box.end.z*0.92)
	island.add_child(fall)
	var mist := MeshInstance3D.new()
	var puff := SphereMesh.new()
	puff.radius = box.size.x*0.12
	puff.height = puff.radius*1.2
	mist.mesh = puff
	var mist_material := SolidMaterials.transparent(Color(1, 1, 1, 0.3))
	mist_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist.material_override = mist_material
	mist.position = Vector3(box.get_center().x, box.end.y-0.08-drop*0.92, box.end.z*0.92)
	mist.name = "Spray"
	island.add_child(mist)

func _build_petals() -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.16, 0.11)
	var colors := [Color(1.0, 0.78, 0.84), Color(1.0, 0.88, 0.9), Color(0.98, 0.72, 0.6)]
	for i in 26:
		var petal := MeshInstance3D.new()
		petal.mesh = mesh
		var material := SolidMaterials.opaque(colors[i % colors.size()])
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		petal.material_override = material
		petal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		petal.set_meta("phase", _rng.randf()*40.0)
		petal.set_meta("lane", Vector2(_rng.randf_range(-3, 3), _rng.randf_range(0.3, 2.4)))
		petal.set_meta("spin", Vector3(_rng.randf_range(1, 3), _rng.randf_range(1, 3), _rng.randf_range(1, 3)))
		add_child(petal)
		_petals.append(petal)

# ------------------------------------------------------------------ motion
func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	_clock += delta
	if _islands != null:
		for island in _islands.get_children():
			if not island.has_meta("rest"): continue
			var rest: Vector3 = island.get_meta("rest")
			island.position = rest+Vector3.UP*sin(_clock*0.35+float(island.get_meta("phase")))*0.12
	if not _flock.is_empty(): _fly(delta)
	if not _fireflies.is_empty(): _glow()
	if _ship != null: _sail()
	if not _petals.is_empty(): _drift()

func _fly(delta: float) -> void:
	var day := 1.0-night
	_flock_clock -= delta
	if _flock_clock <= 0.0 and day > 0.5:
		_start_flight()
		_flock_clock = 14.0
	var t := 1.0-clampf(_flock_clock/14.0, 0.0, 1.0)
	var flying := _flock_clock > 0.0 and _flock_from != _flock_to and t < 1.0
	var dir := (_flock_to-_flock_from).normalized()
	var yaw := atan2(dir.x, dir.z)
	for bird in _flock:
		bird.visible = flying and day > 0.2
		if not bird.visible: continue
		var offset: Vector3 = bird.get_meta("offset")
		var phase: float = bird.get_meta("phase")
		bird.position = _flock_from.lerp(_flock_to, t)+Basis(Vector3.UP, yaw)*offset+Vector3.UP*sin(_clock*1.3+phase)*0.08
		bird.rotation = Vector3(0, yaw, 0)
		var flap := sin(_clock*9.0+phase)*0.6
		bird.get_node("WingLPivot").rotation.z = -flap
		bird.get_node("WingRPivot").rotation.z = flap

func _glow() -> void:
	_firefly_material.albedo_color.a = night
	for fly in _fireflies:
		fly.visible = night > 0.05
		if not fly.visible: continue
		var home: Vector3 = fly.get_meta("home")
		var phase: float = fly.get_meta("phase")
		fly.position = home+Vector3(sin(_clock*0.5+phase)*0.4, sin(_clock*0.8+phase*1.7)*0.25, cos(_clock*0.45+phase)*0.4)
		var blink := 0.55+0.45*sin(_clock*2.2+phase*3.0)
		fly.scale = Vector3.ONE*(0.6+0.6*blink)

func _sail() -> void:
	var centre := area.get_center()
	var radius := area.size.length()*0.5+2.6
	var angle := _clock*0.06
	_ship.position = centre+Vector3(cos(angle)*radius, 2.8+sin(_clock*0.5)*0.15, sin(angle)*radius)
	# Heading along the circle (tangent).
	_ship.rotation = Vector3(0, atan2(-sin(angle), cos(angle)), sin(_clock*0.4)*0.04)
	_ship_lamp.visible = night > 0.3

func _drift() -> void:
	var centre := area.get_center()
	var span := area.size.length()*0.5+4.0
	# Petals blow across at dawn, morning and dusk; fewer at noon, none at night.
	var amount := clampf(1.0-night*1.6, 0.0, 1.0)
	for i in _petals.size():
		var petal := _petals[i]
		petal.visible = float(i)/_petals.size() < amount
		if not petal.visible: continue
		var phase: float = petal.get_meta("phase")
		var lane: Vector2 = petal.get_meta("lane")
		var spin: Vector3 = petal.get_meta("spin")
		var travel := fposmod(_clock*0.9+phase, span*2.0)-span
		var wind := Vector3(0.8, 0, 0.6).normalized()
		var side := Vector3(-wind.z, 0, wind.x)
		petal.position = centre+wind*travel+side*lane.x+Vector3.UP*(lane.y+sin(_clock*1.5+phase)*0.25)
		petal.rotation = spin*_clock
