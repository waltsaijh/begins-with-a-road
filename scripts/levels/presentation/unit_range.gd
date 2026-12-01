extends MeshInstance3D
## Only the selected unit owns visible geometry. Cell coverage is combat's cache.
const Appearance = preload("res://scripts/towers/range_appearance.gd")
const FILL := Appearance.FILL
const EDGE := Appearance.EDGE
const MARK := Color(0.73,0.58,0.30,0.75)
var fill_ink := FILL
var edge_ink := EDGE
var _preview_roads := {}
var _preview_blocked := {}
var _preview_towers: Node
var cells: Array[Vector2i] = []
var circular := false
var center := Vector3.ZERO
var radius := 0.0
var gun_segments: Array = []
var rebuilds := 0
var _signature: Array = []
var _planes: Array[Plane] = []
var _vertices := 0

func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = preload("res://assets/materials/tower_range.tres")
	hide()

func clear() -> void:
	mesh = null
	_signature.clear()
	cells.clear()
	gun_segments.clear()
	hide()

func update_tower(t: DefenseTower, map: GridMap) -> void:
	global_transform = map.global_transform
	var attack := t.attack
	var has_guns: bool = attack is VolleyAttack and attack.gun_lines and t.has_gun_lines()
	var is_circle: bool = attack is VolleyAttack and attack.circular_range and t.deployment == null and not has_guns
	var segments: Array = []
	if has_guns:
		segments = _gun_segments(t,map,attack,t.range_multiplier)
	var origin := map.to_local(t.combat_origin())
	var anchor := t.grid_cell
	if t.has_relic(&"departure"): anchor = Vector2i(map.local_to_map(map.to_local(t.patrol_visual().global_position)).x,map.local_to_map(map.to_local(t.patrol_visual().global_position)).z)
	var coverage: Array[Vector2i] = []
	if not is_circle and not has_guns and t.deployment == null and attack != null:
		for offset in t.attack_offsets(): coverage.append(anchor+offset)
	var home := t.garrison_cell()
	var soldier_state: Array = []
	if t.deployment != null:
		soldier_state = [t.deployment.local_radius,t.deployment.engage_radius,t.deployment.count,t.get_parent().controller.revision]
		for unit: Node3D in t.get_parent().combat.barracks.units:
			if unit.tower == t: soldier_state.append([unit.home_position,unit.global_position if t.has_relic(&"sharpshooter") and not unit.dead else Vector3.ZERO])
	var signature: Array = [t.get_instance_id(),is_circle,origin if is_circle else Vector3.ZERO,t.attack_radius,t.range_multiplier,coverage,t.occupied_cells.duplicate(),home,soldier_state,t.has_relic(&"crew_concentration"),t.combat_origin() if t.has_relic(&"crew_concentration") else Vector3.ZERO,t.rotation_steps]
	signature.append(segments)
	if signature == _signature: return
	_signature = signature
	rebuilds += 1
	circular = is_circle
	center = origin
	center.y = map.map_to_local(Vector3i.ZERO).y+0.13
	radius = t.attack_radius*t.range_multiplier
	cells = coverage
	gun_segments = segments
	var result := ImmediateMesh.new()
	result.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_vertices = 0
	_planes.clear()
	if t.has_relic(&"crew_concentration"):
		var normal := map.global_basis.inverse()*t.patrol_visual().global_basis.x
		_planes.append(Plane(normal.normalized(),origin))
	if has_guns: _guns(result,map,segments)
	elif circular: _circle(result,center,radius*map.cell_size.x,radius*map.cell_size.z,FILL,EDGE)
	elif t.deployment == null: _tiles(result,map,coverage,FILL,EDGE,_facing(t.definition,t.rotation_steps))
	else:
		_garrison(result,t,map)
	_planes.clear()
	_tiles(result,map,t.occupied_cells,Color.TRANSPARENT,MARK)
	# An obstacle without an attack still gets a base mark.
	if _vertices == 0:
		mesh = null
		hide()
		return
	result.surface_end()
	mesh = result
	show()

func _gun_segments(source: Node3D, map: GridMap, attack: VolleyAttack, factor: float) -> Array:
	var segments := []
	var tile := map.cell_size.x*map.global_basis.x.length()
	for gun in source.gun_count():
		var start: Vector3 = source.gun_position(gun)
		var end: Vector3 = start+source.gun_direction(gun)*attack.gun_reach*factor*tile
		segments.append([map.to_local(start)/map.cell_size,map.to_local(end)/map.cell_size,attack.gun_half_width])
	return segments

func show_placement(map: GridMap, card: BuildCard, at: Vector2i, turns: int, coverage: Array[Vector2i], ghost: Node3D, effects: Dictionary, custom_cells: bool, ground: Array[Vector2i]) -> void:
	var result := ImmediateMesh.new()
	result.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_vertices = 0
	_planes.clear()
	var tower := card.tower
	_preview_towers = map.get_node_or_null("../TowerMap")
	for road in ground: _preview_roads[road] = true
	for occupied in card.tower_cells(at,turns): _preview_blocked[occupied] = true
	var facing := card.tower_facing(turns)
	var direction := Vector2i.ZERO
	center = map.map_to_local(Vector3i.ZERO)+Vector3.UP*0.13
	if tower != null:
		direction = _facing(tower,facing)
		var anchor := card.tower_anchor(at,turns)
		var origin := TowerBodyGeometry.origin(tower,TowerBodyGeometry.local_cells(card.tile_preset))
		center = map.map_to_local(Vector3i(anchor.x,0,anchor.y))+Vector3.UP*0.13+Vector3(origin.x,0,origin.y).rotated(Vector3.UP,-facing*PI/2)
	var factor := float(effects.get(&"support_attack",{}).get("range_multiplier",1.0))
	if tower != null and tower.deployment != null and map.has_node("../TowerMap"):
		var home := card.home_cell(at,turns)
		var manager: Node = map.get_node("../TowerMap").combat.barracks
		var roads := _reachable(manager,home,tower.deployment.local_radius,card.tower_cells(at,turns))
		var post := map.map_to_local(Vector3i(home.x,0,home.y))+Vector3.UP*0.13
		for slot in tower.deployment.count:
			var offset := preload("res://scripts/combat/friendly_soldier.gd").post_offset(slot,facing)
			var stand := post+Vector3(offset.x,0,offset.y)*map.cell_size
			_guard_area(result,map,roads,stand,tower.deployment.engage_radius)
		_circle(result,post,map.cell_size.x*0.20,map.cell_size.z*0.20,Color.TRANSPARENT,MARK)
	elif tower != null and tower.attack is VolleyAttack and tower.attack.gun_lines and ghost != null and ghost.has_method("gun_count") and ghost.gun_count() > 0 and not effects.has(&"departure"):
		if effects.has(&"crew_concentration"): _planes.append(Plane(Vector3.RIGHT.rotated(Vector3.UP,-facing*PI/2),center))
		_guns(result,map,_gun_segments(ghost,map,tower.attack,factor),true)
	elif tower != null and tower.attack is VolleyAttack and tower.attack.circular_range and tower.attack_area == null and not custom_cells and not effects.has(&"departure"):
		if effects.has(&"crew_concentration"): _planes.append(Plane(Vector3.RIGHT.rotated(Vector3.UP,-facing*PI/2),center))
		var radii := Vector2(map.cell_size.x,map.cell_size.z)*tower.attack_radius*factor
		_circle(result,center,radii.x,radii.y,fill_ink,edge_ink)
		var disk := PackedVector2Array()
		for i in 80: disk.append(Vector2(center.x,center.z)+Vector2.from_angle(TAU*i/80.0)*radii)
		_highlight_roads(result,map,disk)
	else:
		_tiles(result,map,coverage,fill_ink,edge_ink,direction,tower != null)
	_preview_roads.clear()
	_preview_blocked.clear()
	_preview_towers = null
	_planes.clear()
	if _vertices == 0:
		clear()
		return
	result.surface_end()
	mesh = result
	show()

func update_enemy(at: Vector3, map: GridMap) -> void:
	gun_segments.clear()
	global_transform = map.global_transform
	var local := map.to_local(at)
	local.y = map.map_to_local(Vector3i.ZERO).y+0.14
	global_transform = map.global_transform*Transform3D(Basis.IDENTITY,Vector3(local.x,0,local.z))
	if _signature == ["enemy"]: return
	_signature = ["enemy"]
	cells.clear()
	circular = false
	var result := ImmediateMesh.new()
	result.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_planes.clear()
	_circle(result,Vector3(0,local.y,0),map.cell_size.x*0.30,map.cell_size.z*0.30,Color.TRANSPARENT,MARK)
	result.surface_end()
	mesh = result
	show()

## Match targets_along_segment's capsule in map-cell coordinates, including
## the rounded ends. Merge overlapping guns so their shared area is not darker.
func _guns(result: ImmediateMesh, map: GridMap, segments: Array, preview := false) -> void:
	for polygon in _gun_contours(segments):
		_draw_gun_contour(result,map,polygon,preview)

## Opposing rounded muzzle caps can meet inside the hull and form holes.
## Union the lanes of each broadside independently so only its perimeter is stroked.
func _gun_contours(segments: Array) -> Array[PackedVector2Array]:
	var contours: Array[PackedVector2Array] = []
	var banks: Array = [[], []]
	if segments.is_empty(): return contours
	var first_direction: Vector3 = segments[0][1]-segments[0][0]
	for segment in segments:
		var direction: Vector3 = segment[1]-segment[0]
		banks[0 if direction.dot(first_direction) >= 0 else 1].append(segment)
	for bank in banks:
		contours.append_array(_merge_gun_bank(bank))
	return contours

func _merge_gun_bank(segments: Array) -> Array[PackedVector2Array]:
	var polygons: Array[PackedVector2Array] = []
	for segment in segments:
		var a := Vector2(segment[0].x,segment[0].z)
		var b := Vector2(segment[1].x,segment[1].z)
		var angle := (b-a).angle()
		var polygon := PackedVector2Array()
		for i in 13: polygon.append(b+Vector2.from_angle(angle-PI*0.5+PI*i/12.0)*float(segment[2]))
		for i in 13: polygon.append(a+Vector2.from_angle(angle+PI*0.5+PI*i/12.0)*float(segment[2]))
		var index := 0
		while index < polygons.size():
			var merged := Geometry2D.merge_polygons(polygon,polygons[index])
			if merged.size() == 1:
				polygon = merged[0]
				polygons.remove_at(index)
				index = 0
			else: index += 1
		polygons.append(polygon)
	return polygons

func _draw_gun_contour(result: ImmediateMesh, map: GridMap, polygon: PackedVector2Array, preview: bool) -> void:
	var points: Array[Vector3] = []
	for p in polygon: points.append(Vector3(p.x*map.cell_size.x,center.y,p.y*map.cell_size.z))
	var triangles := Geometry2D.triangulate_polygon(polygon)
	for i in range(0,triangles.size(),3):
		_polygon(result,[points[triangles[i]],points[triangles[i+1]],points[triangles[i+2]]],fill_ink)
	if preview:
		var outline := PackedVector2Array()
		for p in points: outline.append(Vector2(p.x,p.z))
		_highlight_roads(result,map,outline)
	for i in points.size():
		var a := points[i]
		var b := points[(i+1)%points.size()]
		var inward := (b-a).cross(Vector3.UP).normalized()
		if Geometry2D.is_polygon_clockwise(polygon): inward = -inward
		_strip(result,a,b,a+inward*Appearance.STROKE_BAND,b+inward*Appearance.STROKE_BAND,edge_ink)

func _is_preview_road(map: GridMap, at: Vector2i) -> bool:
	if _preview_blocked.has(at) or (_preview_towers != null and _preview_towers.occupied.has(at)): return false
	return _preview_roads.has(at) or map.get_cell_item(Vector3i(at.x,0,at.y)) > 0

## Clip the extra wash to the firing shape, including the ends of each gun lane.
func _highlight_roads(result: ImmediateMesh, map: GridMap, outline: PackedVector2Array) -> void:
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for point in outline: bounds = bounds.expand(point)
	var first := map.local_to_map(Vector3(bounds.position.x,center.y,bounds.position.y))
	var last := map.local_to_map(Vector3(bounds.end.x,center.y,bounds.end.y))
	var half := Vector2(map.cell_size.x,map.cell_size.z)*0.5
	for z in range(first.z,last.z+1):
		for x in range(first.x,last.x+1):
			if not _is_preview_road(map,Vector2i(x,z)): continue
			var p := map.map_to_local(Vector3i(x,0,z))
			var corner := Vector2(p.x,p.z)-half
			var tile := PackedVector2Array([corner,corner+Vector2(2*half.x,0),corner+2*half,corner+Vector2(0,2*half.y)])
			for patch in Geometry2D.intersect_polygons(outline,tile):
				var indices := Geometry2D.triangulate_polygon(patch)
				for i in range(0,indices.size(),3):
					var triangle: Array[Vector3] = []
					for j in 3:
						var v := patch[indices[i+j]]
						triangle.append(Vector3(v.x,center.y,v.y))
					_polygon(result,triangle,Color(fill_ink,0.08))

func _facing(definition: TowerDefinition, turns: int) -> Vector2i:
	return BuildCard.rotate_cell(Vector2i.UP,turns) if definition.name_key == "tower.ballista.name" else Vector2i.ZERO

func _tiles(result: ImmediateMesh, map: GridMap, covered: Array[Vector2i], fill: Color, edge: Color, facing := Vector2i.ZERO, preview := false) -> void:
	var lookup := {}
	var furthest := -2147483648
	for at in covered:
		lookup[at] = true
		furthest = maxi(furthest,at.x*facing.x+at.y*facing.y)
	var x := map.cell_size.x*0.5
	var z := map.cell_size.z*0.5
	var width := minf(x,z)*2.0*Appearance.BORDER_WIDTH
	for at in covered:
		var c := map.map_to_local(Vector3i(at.x,0,at.y))+Vector3.UP*0.13
		if fill.a > 0:
			var road := preview and _is_preview_road(map,at)
			_quad(result,c,-x,-z,x,z,Appearance.ROAD_FILL if road else fill)
		if edge == edge_ink:
			for normal in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				if lookup.has(at+normal): continue
				var n := Vector3(normal.x,0,normal.y)
				var middle := c+n*Vector3(x,0,z)
				var side := n.cross(Vector3.UP)*Vector3(x,0,z)
				var depth := minf(Appearance.STROKE_BAND,minf(x,z))
				_strip(result,middle-side,middle+side,middle-side-n*depth,middle+side-n*depth,edge)
				if facing != Vector2i.ZERO and normal == facing and at.x*facing.x+at.y*facing.y == furthest:
					side *= 0.55
					_strip(result,middle-side,middle+side,middle-side-n*depth,middle+side-n*depth,Appearance.TIP)
			continue
		if not lookup.has(at+Vector2i.UP): _quad(result,c,-x,-z,x,-z+width,edge)
		if not lookup.has(at+Vector2i.DOWN): _quad(result,c,-x,z-width,x,z,edge)
		if not lookup.has(at+Vector2i.LEFT): _quad(result,c,-x,-z,-x+width,z,edge)
		if not lookup.has(at+Vector2i.RIGHT): _quad(result,c,x-width,-z,x,z,edge)

func _circle(result: ImmediateMesh, c: Vector3, x: float, z: float, fill: Color, edge: Color) -> void:
	var width := minf(Appearance.STROKE_BAND,minf(x,z)) if edge == edge_ink else Appearance.BORDER_WIDTH
	for i in 80:
		var a := Vector3(cos(TAU*i/80.0),0,sin(TAU*i/80.0))
		var b := Vector3(cos(TAU*(i+1)/80.0),0,sin(TAU*(i+1)/80.0))
		var aa := c+Vector3(a.x*x,0,a.z*z)
		var bb := c+Vector3(b.x*x,0,b.z*z)
		if fill.a > 0: _polygon(result,[c,aa,bb],fill)
		var inner_a := c+Vector3(a.x*(x-width),0,a.z*(z-width))
		var inner_b := c+Vector3(b.x*(x-width),0,b.z*(z-width))
		if edge == edge_ink: _strip(result,aa,bb,inner_a,inner_b,edge)
		else: _polygon(result,[aa,bb,inner_b,inner_a],edge)

func _strip(result: ImmediateMesh, a: Vector3, b: Vector3, inner_a: Vector3, inner_b: Vector3, ink: Color) -> void:
	var axis := (b-a).cross(Vector3.UP).normalized()
	_polygon(result,[a,b,inner_b,inner_a],ink,axis,a)

func _quad(result: ImmediateMesh, c: Vector3, left: float, top: float, right: float, bottom: float, color: Color) -> void:
	_polygon(result,[c+Vector3(left,0,top),c+Vector3(right,0,top),c+Vector3(right,0,bottom),c+Vector3(left,0,bottom)],color)

func _polygon(result: ImmediateMesh, points: Array[Vector3], color: Color, axis := Vector3.ZERO, origin := Vector3.ZERO) -> void:
	for plane in _planes:
		var clipped: Array[Vector3] = []
		for i in points.size():
			var a := points[i]
			var b := points[(i+1)%points.size()]
			var da := plane.distance_to(a)
			var db := plane.distance_to(b)
			if da >= 0: clipped.append(a)
			if (da >= 0) != (db >= 0): clipped.append(a.lerp(b,da/(da-db)))
		points = clipped
	result.surface_set_color(color)
	for i in range(1,points.size()-1):
		for point in [points[0],points[i],points[i+1]]:
			result.surface_set_uv(Vector2(axis.dot(point-origin),2.0 if color == Appearance.TIP else 1.0) if axis != Vector3.ZERO else Vector2.ZERO)
			result.surface_add_vertex(point)
			_vertices += 1

func _garrison(result: ImmediateMesh, t: DefenseTower, map: GridMap) -> void:
	var manager: Node3D = t.get_parent().combat.barracks
	var home := t.garrison_cell()
	var reachable := _reachable(manager,home,t.deployment.local_radius,[])
	cells = reachable
	_circle(result,map.map_to_local(Vector3i(home.x,0,home.y))+Vector3.UP*0.14,map.cell_size.x*0.20,map.cell_size.z*0.20,Color.TRANSPARENT,MARK)
	for unit: Node3D in manager.units:
		if unit.tower != t: continue
		var center_local := map.to_local(unit.home_position)
		center_local.y = map.map_to_local(Vector3i.ZERO).y+0.13
		_guard_area(result,map,reachable,center_local,t.deployment.engage_radius)
		if t.has_relic(&"sharpshooter") and not unit.dead:
			var p := map.to_local(unit.global_position)
			p.y = center_local.y
			var reach := t.relic_value(&"sharpshooter",&"range")
			_circle(result,p,reach*map.cell_size.x,reach*map.cell_size.z,Color.TRANSPARENT,Color(0.53,0.60,0.63,0.25))

func _reachable(manager: Node, home: Vector2i, radius_limit: float, blocked: Array) -> Array[Vector2i]:
	var roads: Array[Vector2i] = [home]
	var seen := {home:true}
	var cursor := 0
	while cursor < roads.size():
		var at := roads[cursor]
		cursor += 1
		for step in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next: Vector2i = at+step
			if seen.has(next) or next in blocked or Vector2(next-home).length() > radius_limit or not manager.road(next): continue
			seen[next] = true
			roads.append(next)
	return roads

func _guard_area(result: ImmediateMesh, map: GridMap, roads: Array[Vector2i], stand: Vector3, reach: float) -> void:
	for at in roads:
		var c := map.map_to_local(Vector3i(at.x,0,at.y))
		_planes.assign([Plane(Vector3.RIGHT,c-Vector3(map.cell_size.x*0.5,0,0)),Plane(Vector3.LEFT,c+Vector3(map.cell_size.x*0.5,0,0)),Plane(Vector3.BACK,c-Vector3(0,0,map.cell_size.z*0.5)),Plane(Vector3.FORWARD,c+Vector3(0,0,map.cell_size.z*0.5))])
		_circle(result,stand,reach*map.cell_size.x,reach*map.cell_size.z,fill_ink,edge_ink)
	_planes.clear()
