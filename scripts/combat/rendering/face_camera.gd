extends MeshInstance3D
## Turns this mesh to the active camera's plane every frame, like a material
## billboard, so the mesh can keep a shared SolidMaterials flag set (a billboard
## flag would compile its own WebGL programs). Node scale is dropped, as billboards
## do. Runs while paused because the camera can still orbit then.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null: global_basis = camera.global_basis.orthonormalized()
