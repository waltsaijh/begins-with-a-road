extends SceneTree
## Bake the editable pillar support source (prototype terrain_mass rings). The
## in-game road surface (RoadSurface) instances it under pillar tiles. The old
## wood bridge source and tile library builder were removed; the editor-only
## assets/models/mesh_library.tres is now a fixed asset.

const DESTINATION := "res://assets/models/tiles/variants/"
const PILLAR = preload("res://assets/materials/pillar_stone.tres")

func _initialize() -> void:
	quit(0 if _save(_pillar(), "pillar_support.tscn") else 1)

func _pillar() -> Node3D:
	var root := Node3D.new()
	root.name = "PillarSupport"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(PILLAR)
	# Chamfered cross-section; uneven rock bands echo the prototype terrain mass.
	var ring: Array[Vector2] = [Vector2(-0.5, -0.35), Vector2(-0.35, -0.5), Vector2(0.35, -0.5), Vector2(0.5, -0.35), Vector2(0.5, 0.35), Vector2(0.35, 0.5), Vector2(-0.35, 0.5), Vector2(-0.5, 0.35)]
	var heights := [-0.37, -0.68, -1.32, -2.35, -4.0]
	var widths := [0.995, 1.14, 0.94, 1.01, 0.82]
	for band in 4:
		for i in ring.size():
			var next := (i + 1) % ring.size()
			var a := _ring_point(ring[i], i, band, heights, widths)
			var b := _ring_point(ring[next], next, band, heights, widths)
			var c := _ring_point(ring[next], next, band + 1, heights, widths)
			var d := _ring_point(ring[i], i, band + 1, heights, widths)
			var outward := Vector3(ring[i].x + ring[next].x, 0, ring[i].y + ring[next].y)
			var value := (1.0 - band * 0.08) * (0.94 + 0.06 * cos(i * 1.7))
			_quad(st, a, b, c, d, Color(value, value, value, 1), outward)
	for i in range(1, ring.size() - 1):
		_triangle(st, _ring_point(ring[0], 0, 4, heights, widths), _ring_point(ring[i], i, 4, heights, widths), _ring_point(ring[i + 1], i + 1, 4, heights, widths), Color(0.6, 0.6, 0.6), Vector3.DOWN)
	var node := MeshInstance3D.new()
	node.name = "FacetedStone"
	node.mesh = st.commit()
	root.add_child(node)
	node.owner = root
	return root

func _ring_point(point: Vector2, index: int, band: int, heights: Array, widths: Array) -> Vector3:
	var y: float = heights[band]
	if band > 0 and band < 4:
		y += sin(index * 1.3 + band * 1.7) * 0.07
	return Vector3(point.x * widths[band], y, point.y * widths[band])

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, outward: Vector3) -> void:
	_triangle(st, a, b, c, color, outward)
	_triangle(st, a, c, d, color, outward)

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, outward: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	if normal.dot(outward) < 0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	for point in [a, b, c]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(point)

func _save(model: Node3D, filename: String) -> bool:
	var scene := PackedScene.new()
	var error := scene.pack(model)
	if error == OK:
		error = ResourceSaver.save(scene, DESTINATION + filename)
	model.free()
	if error != OK:
		push_error("Variant bake: " + error_string(error))
	return error == OK
