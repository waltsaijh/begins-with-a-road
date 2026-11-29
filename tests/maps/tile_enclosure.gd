extends RefCounted
## Front-facing ray coverage tests the actual triangles, including winding.
static func sealed(mesh: Mesh) -> bool:
	var vertices := mesh.get_faces()
	for direction in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var tangent: Vector3 = direction.cross(Vector3.UP)
		for across in [-0.43,-0.2,0.0,0.2,0.43]:
			for height in [-0.34,-0.1,0.0]:
				if not hit(vertices,direction*2+tangent*across+Vector3.UP*height,-direction): return false
	for x in [-0.43,0.0,0.43]:
		for z in [-0.43,0.0,0.43]:
			if not hit(vertices,Vector3(x,2,z),Vector3.DOWN): return false
			if not hit(vertices,Vector3(x,-2,z),Vector3.UP): return false
	return true

static func hit(vertices: PackedVector3Array, origin: Vector3, direction: Vector3) -> bool:
	for i in range(0,vertices.size(),3):
		var normal := (vertices[i+2]-vertices[i]).cross(vertices[i+1]-vertices[i])
		if normal.dot(direction) >= -0.00001: continue
		if Geometry3D.ray_intersects_triangle(origin,direction,vertices[i],vertices[i+1],vertices[i+2]) != null: return true
	return false
