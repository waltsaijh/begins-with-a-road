extends SubViewportContainer
## A display instance in its own world; never spawns a gameplay enemy or tower.
## A nonzero spin turns the model around its own center.
@export var spin_degrees_per_second := 0.0
var model: Node3D
var _pivot: Node3D
## Troops fill the frame by height; wide gear (shields, hammers, spears) may brush the edge while turning.
var _fit_height := false
var _turn_width := 0.0
var _minimum_height := 0.0

func _ready() -> void:
	resized.connect(_fit_turn)

func _fit_turn() -> void:
	if _turn_width > 0.0 and size.x > 0.0:
		# The intelligence panel can be much narrower than the codex.
		$Viewport/Camera.size = maxf(_minimum_height, _turn_width * size.y / size.x)

func display(profile: Troop) -> void:
	if profile == null or profile.model == null:
		display_node(null)
		return
	var source := profile.preview_scene()
	var instance: Node3D = source.instantiate()
	instance.scale = profile.model_scale
	instance.position = profile.model_offset
	instance.rotation_degrees = profile.model_rotation_degrees
	_fit_height = true
	display_node(instance, profile.troop_name in ["large_rats", "breaker"])
	_fit_height = false

func display_node(instance: Node3D, fit_full_turn := false) -> void:
	_turn_width = 0.0
	if _pivot != null:
		_pivot.free()
		_pivot = null
	model = instance
	if model == null:
		$Viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	model.process_mode = Node.PROCESS_MODE_DISABLED
	_pivot = Node3D.new()
	$Viewport.add_child(_pivot)
	_pivot.add_child(model)
	var bounds := AABB()
	var found := false
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh == null or not mesh.is_visible_in_tree(): continue
		var box := mesh.global_transform*mesh.get_aabb()
		bounds = bounds.merge(box) if found else box
		found = true
	if not found: bounds = AABB(Vector3(-0.5,0,-0.5),Vector3.ONE)
	var center := bounds.get_center()
	var extent := maxf(0.5,maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z)))
	if not is_zero_approx(spin_degrees_per_second):
		# Every turn must fit, so frame the footprint diagonal.
		var footprint := Vector2(bounds.size.x,bounds.size.z).length()
		if fit_full_turn: _turn_width = footprint * 1.08
		extent = maxf(0.3,maxf(bounds.size.y,footprint*0.62)) if _fit_height else maxf(extent,footprint)
		_pivot.position = Vector3(center.x,0.0,center.z)
		model.position -= _pivot.position
	var camera: Camera3D = $Viewport/Camera
	camera.size = extent*(1.2 if _fit_height else 1.65)
	_minimum_height = camera.size * 1.12
	_fit_turn()
	camera.position = center+Vector3(3,1.8,4).normalized()*extent*3.0
	camera.look_at(center)
	$Viewport.render_target_update_mode = SubViewport.UPDATE_ONCE if is_zero_approx(spin_degrees_per_second) else SubViewport.UPDATE_WHEN_VISIBLE

## Real seconds: in-game pause sets Engine.time_scale to 0 and 2x/4x speed the
## simulation, but a catalog model should turn at the same pace regardless.
var _last_ticks := -1

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var seconds := 0.0 if _last_ticks < 0 else minf(0.1, (now-_last_ticks)/1000000.0)
	_last_ticks = now
	if _pivot != null: _pivot.rotate_y(deg_to_rad(spin_degrees_per_second)*seconds)
