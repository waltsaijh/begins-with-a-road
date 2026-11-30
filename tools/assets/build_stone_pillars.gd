extends SceneTree
## 3×3 cloud-sea stone pillars (terrain obstacles): three variants of one stacked
## form. Irregular 4–7 sided stone blocks stack with yaw/drift, each smaller than
## the one below (base ~2.0, top ~1.0), buttress columns rise from the clouds into
## the stack, and every top is tilted or folded. Variants differ in:
##   tall:  highest summit (~3.6), few sharp corner cuts, loose boulders on top.
##   grove: lower summit (~2.7), heavy corner chamfers, a blocky tree on top.
##   ruin:  mid summit (~3.1), irregular corner cuts, a bare folded stone top.
## Every summit's top face is moss green.
## No cones: every piece is a prism whose top is smaller than its base; nothing
## floats (decorations sit on the summit plane, buttresses start below clouds).
## Sides are broken into irregular strata bands (ring scale/offset jitter and
## per-facet tones). Flat shading, vertex colour only, the sky-island palette and
## pillar_stone.tres (cel light + the existing cloud fade below local y -2..-4);
## no new material or shader. Origin = centre cell surface; gameplay footprint is
## 3×3 but the rock stays within ±1.0 (~0.5 margin). Towers are ≤1.62 tall.
## Also writes the three meshes into assets/models/mesh_library.tres as items
## 14–16 (TileConstants.MOUNTAIN_SCENES) so they can be painted on terrain GridMaps.
## Run: godot --headless --path . --script res://tools/assets/build_stone_pillars.gd
const MATERIAL := preload("res://assets/materials/pillar_stone.tres")
const OUT := "res://assets/models/environment/stone_pillar_%s.res"
const LIBRARY := "res://assets/models/mesh_library.tres"
const STONE := [Color("c2c8c1"), Color("b0b7b1"), Color("ccd1ca"), Color("a8afa9"), Color("b8beb7")]
const LIGHT := [Color("d4d8d2"), Color("c9cec7")]
const MOSS := [Color("8db653"), Color("7fa64a")]
const UNDER := Color("8f968f")
const WOOD := [Color("6f3e2a"), Color("7d4a32")]
const LEAF := [Color("7fa64a"), Color("6c9a42"), Color("8db653")]
const BOUND := 1.0
const BOTTOM := -4.8
const CLOUD_SPLIT := -2.0
var st: SurfaceTool
var rng := RandomNumberGenerator.new()
var triangles := 0

func _initialize() -> void: call_deferred("build")

## Flat face; winding follows the outward normal (Godot culls clockwise-back).
func face(points: Array, color: Color, centre: Vector3) -> void:
	var n: Vector3 = (points[2]-points[0]).cross(points[1]-points[0]).normalized()
	var mid := Vector3.ZERO
	for p in points: mid += p
	if n.dot(mid/points.size()-centre) < 0.0:
		n = -n
		points = points.duplicate()
		points.reverse()
	for i in range(1, points.size()-1):
		triangles += 1
		for v in [points[0], points[i], points[i+1]]:
			st.set_color(color); st.set_normal(n); st.add_vertex(v)

func polygon(sides: int, hx: float, hz: float, yaw_degrees: float) -> PackedVector2Array:
	var poly := PackedVector2Array()
	var yaw := deg_to_rad(yaw_degrees)
	for i in sides:
		var a := TAU*(i+0.5)/sides
		var k := rng.randf_range(0.93, 1.05)
		poly.append(Vector2(cos(a)*hx*k, sin(a)*hz*k).rotated(yaw))
	return poly

## Corner cuts: each corner, with probability `chance`, is replaced by two points
## a fraction of the way along its neighbouring edges.
func chamfer(poly: PackedVector2Array, chance: float, cut_min: float, cut_max: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	var n := poly.size()
	for i in n:
		var v := poly[i]
		if rng.randf() >= chance:
			result.append(v)
			continue
		var cut := rng.randf_range(cut_min, cut_max)
		result.append(v.lerp(poly[(i+n-1) % n], cut))
		result.append(v.lerp(poly[(i+1) % n], cut))
	return result

func _clamp(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -BOUND, BOUND), p.y, clampf(p.z, -BOUND, BOUND))

## A rock body from y0 to y1 tapering to top_scale, split into `bands` strata:
## each ring gets its own small scale and drift, and each band facet its own tone,
## so the side reads as stacked, slightly uneven layers.
## Returns the top plane {y, offset, direction, slope} so decorations can sit on it.
func body(poly: PackedVector2Array, y0: float, y1: float, top_scale: float, offset: Vector2, top: Color, bands: int, jitter := 0.05, cap_bottom := false, sides: Array = STONE, tilt := true, fold := true) -> Dictionary:
	# Below the cloud fade (local y < -2) one plain span is enough; strata only
	# where they can be seen.
	var heights: Array[float] = [y0]
	var visible_from := y0
	if y0 < CLOUD_SPLIT and y1 > CLOUD_SPLIT + 0.3:
		heights.append(CLOUD_SPLIT)
		visible_from = CLOUD_SPLIT
	for b in range(1, bands+1): heights.append(lerpf(visible_from, y1, float(b)/bands))
	var rings: Array = []
	for b in heights.size():
		var t := inverse_lerp(y0, y1, heights[b])
		var last := b == heights.size()-1
		var scale := lerpf(1.0, top_scale, t)*(1.0 if b == 0 or last else rng.randf_range(1.0-jitter, 1.0+jitter))
		var drift := Vector2.ZERO if b == 0 else Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter))*0.6
		var ring: Array = []
		for p in poly:
			ring.append(_clamp(Vector3(offset.x+drift.x+p.x*scale, heights[b], offset.y+drift.y+p.y*scale)))
		rings.append(ring)
	bands = rings.size()-1
	var centre := Vector3(offset.x, (y0+y1)*0.5, offset.y)
	var plane := {"y": y1, "offset": offset, "direction": Vector2.RIGHT, "slope": 0.0}
	if tilt: plane = _tilt(rings[bands], offset, y1)
	top_cap(rings[bands], top, centre, fold)
	if cap_bottom: face(rings[0], UNDER, centre)
	for b in bands:
		for i in poly.size():
			var j := (i+1) % poly.size()
			face([rings[b][i], rings[b][j], rings[b+1][j], rings[b+1][i]], sides[rng.randi() % sides.size()], centre)
	return plane

## Height of a top plane returned by body() at horizontal point q.
func plane_y(plane: Dictionary, q: Vector2) -> float:
	return plane.y+(q-plane.offset).dot(plane.direction)*plane.slope

## Uneven top: the whole top ring leans along a random direction (y offset
## proportional to the horizontal distance from the piece centre), so heads and
## ledges are not all level. Heights stay within ~±0.15.
func _tilt(ring: Array, offset: Vector2, y: float) -> Dictionary:
	var direction := Vector2.RIGHT.rotated(rng.randf()*TAU)
	var slope := rng.randf_range(0.12, 0.32)
	for i in ring.size():
		var p: Vector3 = ring[i]
		ring[i] = p+Vector3(0, (Vector2(p.x, p.z)-offset).dot(direction)*slope, 0)
	return {"y": y, "offset": offset, "direction": direction, "slope": slope}

## Top cap: either one tilted plane, or (for wider tops) a broken surface folded
## along a raised chord between two opposite corners, each triangle its own facet.
## Never a cone: no apex above the ring, the fold lies on the rim.
func top_cap(ring: Array, color: Color, centre: Vector3, fold := true) -> void:
	var n := ring.size()
	var radius := 0.0
	for p: Vector3 in ring: radius = maxf(radius, Vector2(p.x-ring[0].x, p.z-ring[0].z).length())
	if not fold or n < 5 or radius < 0.5 or rng.randf() < 0.4:
		face(ring, color, centre)
		return
	var a := rng.randi() % n
	var b := (a+n/2) % n
	var lift := rng.randf_range(0.06, 0.12)
	# Edit the shared ring in place so the side strata below follow the fold.
	var raised := ring
	raised[a] = ring[a]+Vector3(0, lift, 0)
	raised[b] = ring[b]+Vector3(0, lift, 0)
	var shade := [color, color.darkened(0.06)]
	for side in 2:
		var start := a if side == 0 else b
		var stop := b if side == 0 else a
		var k := (start+1) % n
		while k != stop:
			face([raised[start], raised[k], raised[(k+1) % n]], shade[side], centre)
			k = (k+1) % n

## The shared stacked form. Returns the summit plane for the decoration.
## cfg: height, chamfer [chance, min, max], buttresses [[offset, half, top_y]], decorated.
func stack(cfg: Dictionary) -> Dictionary:
	var height: float = cfg.height
	var cut: Array = cfg.chamfer
	var blocks: Array = [[BOTTOM, CLOUD_SPLIT, 0.98]]
	var count := maxi(4, int(round((height-CLOUD_SPLIT)/0.7)))
	for i in count:
		var t := float(i)/(count-1)
		blocks.append([lerpf(CLOUD_SPLIT, height, float(i)/count), lerpf(CLOUD_SPLIT, height, float(i+1)/count), lerpf(0.96, 0.57, t)])
	var drift := Vector2.ZERO
	var summit := {}
	for i in blocks.size():
		var spec: Array = blocks[i]
		var half: float = spec[2]
		var last := i == blocks.size()-1
		if i > 0: drift += Vector2(rng.randf_range(-0.03, 0.04), rng.randf_range(-0.04, 0.03))
		var top: Color = MOSS[i % 2] if spec[1] < 1.5 or last else LIGHT[i % 2]
		var outline := polygon([4, 5, 6, 7, 5, 6][rng.randi() % 6], half, half*rng.randf_range(0.82, 1.0), 45.0+rng.randf_range(-15, 30))
		outline = chamfer(outline, cut[0], cut[1], cut[2])
		# A decorated summit keeps one tilted plane (no fold) so props sit flush.
		summit = body(outline, spec[0], spec[1], 0.9, drift, top, 2, 0.04, i == 0, STONE, true, not (last and cfg.decorated))
	# Buttresses rise from below the clouds and lean into the stack: nothing floats.
	for item: Array in cfg.buttresses:
		var top_y: float = item[2]
		var outline := chamfer(polygon([4, 5, 6][rng.randi() % 3], item[1], item[1]*0.85, rng.randf_range(0, 60)), cut[0], cut[1], cut[2])
		body(outline, BOTTOM, top_y, 0.82, item[0], MOSS[rng.randi() % 2], maxi(2, int(ceil((top_y-CLOUD_SPLIT)/0.8))), 0.05)
	return summit

## Small prop standing on the summit plane: base sunk 0.03 below its lowest corner.
func prop(summit: Dictionary, at: Vector2, outline: PackedVector2Array, height: float, top_scale: float, top: Color, sides: Array, tilt := true) -> Dictionary:
	var base := INF
	for p in outline: base = minf(base, plane_y(summit, at+p))
	return body(outline, base-0.03, base+height, top_scale, at, top, 1, 0.02, false, sides, tilt, false)

func tall() -> void:
	var summit := stack({"height": 3.6, "chamfer": [0.25, 0.12, 0.22], "decorated": true,
		"buttresses": [[Vector2(-0.6, 0.44), 0.26, 0.5], [Vector2(0.52, 0.46), 0.22, 1.0], [Vector2(-0.34, -0.5), 0.2, 1.55]]})
	# Loose boulders on the summit.
	var centre: Vector2 = summit.offset
	for item in [[Vector2(0.18, 0.1), 0.13, 0.16], [Vector2(-0.16, 0.16), 0.1, 0.12], [Vector2(0.02, -0.2), 0.08, 0.09]]:
		var outline := chamfer(polygon(5, item[1], item[1]*0.85, rng.randf_range(0, 70)), 0.6, 0.2, 0.3)
		prop(summit, centre+item[0], outline, item[2], 0.75, LIGHT[rng.randi() % 2], STONE)

func grove() -> void:
	var summit := stack({"height": 2.7, "chamfer": [0.9, 0.22, 0.34], "decorated": true,
		"buttresses": [[Vector2(-0.56, 0.4), 0.3, 0.75], [Vector2(0.5, -0.42), 0.27, 1.25]]})
	# A blocky tree: chamfered trunk and two stacked foliage blocks (no cones).
	var at: Vector2 = summit.offset+Vector2(0.06, -0.04)
	var trunk := prop(summit, at, chamfer(polygon(5, 0.06, 0.06, 0), 0.4, 0.2, 0.3), 0.32, 0.9, WOOD[0], WOOD, false)
	var foliage := body(chamfer(polygon(6, 0.32, 0.3, rng.randf_range(0, 60)), 0.8, 0.2, 0.3), trunk.y-0.04, trunk.y+0.3, 0.85, at, LEAF[2], 1, 0.02, false, LEAF, true, false)
	body(chamfer(polygon(6, 0.22, 0.21, rng.randf_range(0, 60)), 0.8, 0.2, 0.3), foliage.y-0.02, foliage.y+0.24, 0.8, at+Vector2(0.02, 0.01), LEAF[0], 1, 0.02, false, LEAF, true, false)
	# Moss tufts beside the tree.
	for item in [[Vector2(-0.24, 0.18), 0.1], [Vector2(0.22, 0.22), 0.08]]:
		prop(summit, summit.offset+item[0], chamfer(polygon(5, item[1], item[1]*0.8, 20), 0.6, 0.2, 0.3), 0.06, 0.8, MOSS[0], MOSS)

func ruin() -> void:
	stack({"height": 3.1, "chamfer": [0.5, 0.08, 0.36], "decorated": false,
		"buttresses": [[Vector2(-0.58, 0.42), 0.24, 0.35], [Vector2(0.54, 0.44), 0.22, 1.4], [Vector2(-0.3, -0.54), 0.24, 0.95]]})

func build() -> void:
	var seeds := {"tall": 7410, "grove": 7420, "ruin": 7430}
	for variant: String in seeds:
		rng.seed = seeds[variant]
		triangles = 0
		st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		call(variant)
		st.set_material(MATERIAL)
		var mesh := st.commit()
		assert(ResourceSaver.save(mesh, OUT % variant) == OK)
		print("STONE_PILLAR %s tris=%d aabb=%s" % [variant, triangles, mesh.get_aabb()])
	# Expose the pillars in the terrain GridMap palette (editor-only MeshLibrary).
	var library: MeshLibrary = load(LIBRARY)
	for item: int in TileConstants.MOUNTAIN_SCENES:
		var variant: String = TileConstants.MOUNTAIN_SCENES[item].get_file().get_basename().trim_prefix("stone_pillar_")
		if not library.get_item_list().has(item): library.create_item(item)
		library.set_item_name(item, "stone_pillar_%s" % variant)
		library.set_item_mesh(item, load(OUT % variant))
	# Keep the library's UID: every terrain scene references it by uid://.
	# Read it from the file header: the editor's UID cache may hold a stale one.
	var header := FileAccess.get_file_as_string(LIBRARY).get_slice("
", 0)
	var uid_text := header.get_slice("uid=\"", 1).get_slice("\"", 0)
	assert(ResourceSaver.save(library, LIBRARY) == OK)
	if uid_text.begins_with("uid://"): ResourceSaver.set_uid(LIBRARY, ResourceUID.text_to_id(uid_text))
	print("STONE_PILLARS_BUILT")
	quit()
