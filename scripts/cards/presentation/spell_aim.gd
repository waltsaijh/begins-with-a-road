extends Node3D
## Shared meshes and retained markers avoid rebuilding geometry while aiming.
var markers: Array[MeshInstance3D] = []
var ring: MeshInstance3D
var center: MeshInstance3D
var invalid: MeshInstance3D
var material := targeting_material()
var marker_mesh: TorusMesh

static func targeting_material() -> StandardMaterial3D:
	var indicator := SolidMaterials.transparent(Color(1, 0.75, 0.3, 0.85))
	# A legal ground target can sit behind the castle from the current camera angle.
	indicator.no_depth_test = true
	return indicator

func _ready() -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.97
	mesh.outer_radius = 1.0
	mesh.rings = 48
	mesh.ring_segments = 6
	ring = _part(mesh)
	var dot := CylinderMesh.new()
	dot.top_radius = 0.08
	dot.bottom_radius = 0.08
	dot.height = 0.02
	center = _part(dot)
	var cross := BoxMesh.new()
	cross.size = Vector3(0.35, 0.025, 0.045)
	invalid = _part(cross)
	invalid.rotation.y = PI / 4
	var other := _part(cross)
	remove_child(other)
	invalid.add_child(other)
	other.rotation.y = PI / 2
	marker_mesh = TorusMesh.new()
	marker_mesh.inner_radius = 0.16
	marker_mesh.outer_radius = 0.19
	marker_mesh.rings = 16
	marker_mesh.ring_segments = 4

func _part(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func aim(spell: CommanderSpell, combat: Node, cell: Vector3i, legal: bool) -> void:
	var map: GridMap = combat.map
	global_transform = map.global_transform
	ring.position = map.map_to_local(cell) + Vector3.UP * 0.16
	ring.scale = map.cell_size * Vector3(spell.radius, 1, spell.radius)
	center.position = ring.position
	invalid.position = ring.position
	invalid.visible = not legal
	center.visible = legal
	material.albedo_color = Color(spell.accent_color, 0.85) if legal else Color(1, 0.16, 0.13, 0.9)
	# Typed fallback: an untyped [] cannot be assigned to Array[Node3D] (off-road reinforcements).
	var targets: Array[Node3D] = []
	if legal: targets = spell.targets_in(combat, cell)
	while markers.size() < targets.size():
		markers.append(_part(marker_mesh))
	for i in markers.size():
		markers[i].visible = i < targets.size()
		if i < targets.size():
			markers[i].position = map.to_local(spell.aim_position(combat,targets[i]))
			markers[i].position.y += 0.08
			markers[i].scale = map.cell_size
