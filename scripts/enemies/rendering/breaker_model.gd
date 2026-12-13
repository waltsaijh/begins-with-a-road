@tool
extends "res://scripts/enemies/rendering/miniature_enemy.gd"

## Raise the axe through the melee windup and bring it down at contact.
func update_melee_pose(progress: float, _call_progress := -1.0) -> void:
	var arm := get_node("Rig/Arm-1") as Node3D
	if progress <= 0.0: return
	var windup := smoothstep(0.08,0.78,progress)
	var strike := smoothstep(0.78,1.0,progress)
	arm.rotation.x = 0.95 * windup - 2.15 * strike
	arm.rotation.y = 0.32 * strike
