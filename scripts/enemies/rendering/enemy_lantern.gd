extends RefCounted
## Dusk / night readability: every enemy reads as if it carried a lantern. Enemy
## meshes use a copy of their shared material with `lantern` = 1 (the warm fill in
## solid_color_body.gdshaderinc, scaled by the lantern_light global, which is 0 by
## day), and enemy_multimesh.gd draws a warm pool of light on the road under each one.
## One copy per source material, so the enemy batches add no new shader programs.
const SolidShader = preload("res://assets/shaders/solid_color.gdshader")
const RigidShader = preload("res://assets/shaders/enemy_rigid_clip.gdshader")
const PoolShader = preload("res://assets/shaders/lantern_pool.gdshader")
static var _variants := {}
static var _pool_mesh: QuadMesh

static func material(source: Material) -> Material:
	if not source is ShaderMaterial: return source
	var shader := (source as ShaderMaterial).shader
	if shader != SolidShader and shader != RigidShader: return source
	var current: Variant = (source as ShaderMaterial).get_shader_parameter(&"lantern")
	if current != null and float(current) > 0.0: return source
	if not _variants.has(source):
		var lit := source.duplicate() as ShaderMaterial
		lit.set_shader_parameter(&"lantern", 1.0)
		_variants[source] = lit
	return _variants[source]

## Scene-built enemies (elites, bosses): swap every solid-colour surface for its lit copy.
static func dress(root: Node) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null: continue
		if part.material_override != null:
			part.material_override = material(part.material_override)
			continue
		for surface in part.mesh.get_surface_count():
			var source := part.get_active_material(surface)
			var lit := material(source)
			if lit != source: part.set_surface_override_material(surface, lit)

## A flat quad facing up, one unit wide, drawn additively by lantern_pool.gdshader.
static func pool_mesh() -> QuadMesh:
	if _pool_mesh == null:
		_pool_mesh = QuadMesh.new()
		_pool_mesh.orientation = PlaneMesh.FACE_Y
		var shading := ShaderMaterial.new()
		shading.shader = PoolShader
		_pool_mesh.material = shading
	return _pool_mesh
