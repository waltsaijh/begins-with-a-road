extends Node3D
## Trails share one mesh; pooled scene-authored bursts handle AOE impacts.
var projectiles: Array[Dictionary] = []
var beams: Array[Dictionary] = []
var spell_rings: Array[Dictionary] = []
var spell_arrows: Array[Dictionary] = []
var lightning_bolts: Array[Dictionary] = []
var cannon_blasts: Array[Dictionary] = []
const SPELL_SHOOTING = preload("res://assets/audio/spells/shooting.wav")
const SPELL_THUNDER = preload("res://assets/audio/spells/thunderbolt.wav")
const SPELL_CANNON = preload("res://assets/audio/spells/cannon.wav")
const SPELL_SOUNDS := {
	&"support":preload("res://assets/audio/spells/support.wav"),
	&"volley":preload("res://assets/audio/spells/volley.wav"),
	&"snipe":preload("res://assets/audio/spells/snipe.wav"),
	&"double":preload("res://assets/audio/spells/double.wav"),
	&"delayed":preload("res://assets/audio/spells/delayed.wav"),
	&"bind":preload("res://assets/audio/spells/bind.wav"),
	&"fortify":preload("res://assets/audio/spells/fortify.wav"),
	&"rally":preload("res://assets/audio/spells/rally.wav"),
	&"reinforce":preload("res://assets/audio/spells/reinforce.wav"),
	&"last":preload("res://assets/audio/spells/last.wav"),
	&"charge":preload("res://assets/audio/spells/charge.wav"),
}
var spell_patterns := preload("res://scripts/combat/rendering/spell_patterns.gd").new()
const BOLT_SHAPE: Array[Vector2] = [
	Vector2(-0.35,3.3), Vector2(0.42,3.3), Vector2(0.04,2.05),
	Vector2(0.39,2.05), Vector2(-0.02,1.02), Vector2(0.17,1.02),
	Vector2(0,0), Vector2(-0.28,1.47), Vector2(-0.52,1.47),
	Vector2(-0.15,2.53), Vector2(-0.5,2.53),
]
var _bolt_triangles := Geometry2D.triangulate_polygon(PackedVector2Array(BOLT_SHAPE))
var _spell_players: Array[AudioStreamPlayer] = []
var _spell_voice := 0
var impacts: Array[Node3D]:
	get: return $ImpactEffects.active
@onready var _instance: MeshInstance3D = $Geometry
var _visible_last_frame := false
var _geometry := ImmediateMesh.new()
var restored_bursts: Node3D
var streams: MultiMeshInstance3D
var _shot_players: Array[AudioStreamPlayer] = []
var _last_shot := {}

func _ready() -> void:
	process_priority = 100
	_instance.global_transform = Transform3D.IDENTITY
	_instance.mesh = _geometry
	_instance.hide()
	restored_bursts = preload("res://scripts/combat/rendering/restored_bursts.gd").new()
	add_child(restored_bursts)
	streams = preload("res://scripts/combat/rendering/crossfire_streams.gd").new()
	add_child(streams)
	add_child(preload("res://scripts/combat/rendering/hit_sparks.gd").new())
	# Prototype's shared six-voice / 25 ms-per-kind budget, real-time cosmetic only.
	for i in 6:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Combat"
		voice.volume_db = -20
		add_child(voice)
		_shot_players.append(voice)
	for i in 4:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Combat"
		voice.volume_db = -8.0
		add_child(voice)
		_spell_players.append(voice)

func play_restored_shot(kind: int,stream: AudioStream) -> void:
	if stream == null: return
	var now := Time.get_ticks_usec()
	if now-int(_last_shot.get(kind,-25000)) < 25000: return
	for voice in _shot_players:
		if not voice.playing:
			voice.stream = stream
			voice.play()
			_last_shot[kind] = now
			return

func add_beam(start: Vector3, end: Vector3, color: Color, width: float, duration: float) -> void:
	beams.append({"start": start, "end": end, "color": color, "width": width, "duration": duration, "age": 0.0})

func add_impact(center: Vector3, radius: float, _color: Color, map: GridMap) -> void:
	var basis := map.global_basis*Basis.from_scale(map.cell_size)
	$ImpactEffects.emit_at(center, basis, radius)

func spell_feedback(center: Vector3, radius: float, kind: StringName, color: Color, map: GridMap) -> void:
	if kind in [&"cannon",&"double",&"delayed"]:
		if cannon_blasts.size() >= 8: cannon_blasts.pop_front()
		var flight := 0.0 if kind == &"delayed" else 0.12
		if kind == &"delayed": spell_patterns.finish_charge(center)
		cannon_blasts.append({"center":center,"basis":map.global_basis * Basis.from_scale(map.cell_size),"right":_screen_right()*(-1.0 if kind == &"double" else 1.0),"scale":map.cell_size.x,"radius":radius,"age":0.0,"duration":flight+0.46,"flight":flight,"landed":false,"sound":SPELL_CANNON if kind == &"cannon" else SPELL_SOUNDS[kind]})
		return
	if kind in [&"reinforce",&"bind",&"fortify",&"rally",&"last"]:
		spell_patterns.add(kind,center,radius,map,_screen_right())
		_play_spell(SPELL_SOUNDS[kind])
		return
	if spell_rings.size() >= 16: spell_rings.pop_front()
	spell_rings.append({"center":center, "basis":map.global_basis * Basis.from_scale(map.cell_size), "radius":0.22 if kind == &"snipe" else radius, "color":color, "age":0.0, "duration":0.3})
	if kind == &"lightning":
		if lightning_bolts.size() >= 8: lightning_bolts.pop_front()
		lightning_bolts.append({"center":center,"right":_screen_right(),"scale":map.cell_size.x,"age":0.0,"duration":0.28})
		_play_spell(SPELL_THUNDER)
	elif kind == &"shot":
		_arrow_volley(center, radius, color, map)
		_play_spell(SPELL_SHOOTING)
	elif kind in [&"support",&"volley",&"snipe"]:
		var count: int = {&"support":3,&"volley":12,&"snipe":1}[kind]
		_arrow_volley(center,radius,color,map,count)
		if kind == &"snipe": spell_patterns.add(kind,center,radius,map,_screen_right())
		_play_spell(SPELL_SOUNDS[kind])
	else:
		add_beam(center + Vector3.UP * 1.6, center, color.lightened(0.4), 0.07, 0.09)
		play_restored_shot(-1, preload("res://assets/audio/towers/sentry_shot.wav"))
	add_impact(center, 0.18 if kind == &"snipe" else radius, color, map)

func spell_charge(center: Vector3, radius: float, map: GridMap) -> void:
	spell_patterns.add(&"charge",center,radius,map,_screen_right())
	_play_spell(SPELL_SOUNDS[&"charge"])

func _play_spell(stream: AudioStream) -> void:
	var voice := _spell_players[_spell_voice]
	_spell_voice = (_spell_voice + 1) % _spell_players.size()
	voice.stop()
	voice.stream = stream
	voice.play()

func _screen_right() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_basis.x.normalized() if camera != null else Vector3.RIGHT

func _arrow_volley(center: Vector3, radius: float, color: Color, map: GridMap, count := 6) -> void:
	# Cosmetic flight only: spell damage still resolves immediately, once per cast.
	var approach := (Vector3.UP * 2.8 - _screen_right() * 1.0) * map.cell_size.x
	var spots := [Vector2(-0.48,-0.28),Vector2(0.05,-0.52),Vector2(0.47,-0.12),Vector2(-0.32,0.33),Vector2(0.28,0.38),Vector2.ZERO]
	for i in count:
		if spell_arrows.size() >= 96: spell_arrows.pop_front()
		var at: Vector2 = spots[i % spots.size()] * radius
		if count != 6:
			at = Vector2(cos(TAU*i/count),sin(TAU*i/count)) * radius * (0.3 if i%2 == 0 else 0.65)
		if count == 1: at = Vector2.ZERO
		var end := center + map.global_basis * Vector3(at.x*map.cell_size.x,0,at.y*map.cell_size.z)
		spell_arrows.append({"start":end+approach,"end":end,"position":end+approach,"direction":-approach.normalized(),"age":0.0,"duration":0.3,"flight":0.11+i*0.009,"length":0.65*map.cell_size.x,"width":0.035*map.cell_size.x,"trail_length":0.45*map.cell_size.x,"trail_width":0.025*map.cell_size.x,"travelled":0.0,"color":color.lightened(0.3)})
		if count == 1:
			spell_arrows.back().length *= 1.8
			spell_arrows.back().width *= 1.7
			spell_arrows.back().flight = 0.07

func _lightning(mesh: ImmediateMesh, bolt: Dictionary) -> void:
	var alpha: float = 1.0 - smoothstep(0.12, bolt.duration, bolt.age)
	# A solid silhouette with a narrower bright core, fixed to the casting camera.
	for layer in 2:
		var width := 1.0 if layer == 0 else 0.52
		var tint := Color(0.35,0.64,1.0,alpha*0.9) if layer == 0 else Color(0.94,0.98,1,alpha)
		var normal: Vector3 = bolt.right.cross(Vector3.UP).normalized()
		for index in range(0,_bolt_triangles.size(),3):
			var points: Array[Vector3] = []
			for j in 3:
				var point := BOLT_SHAPE[_bolt_triangles[index+j]]
				points.append(bolt.center + (bolt.right * point.x * width + Vector3.UP * point.y) * bolt.scale + normal * layer * 0.005)
			_triangle(mesh,points[0],points[1],points[2],tint)

func _process(delta: float) -> void:
	delta *= CombatClock.speed(self)
	$ImpactEffects.advance(delta)
	spell_patterns.advance(delta)
	for entries: Array in [beams, spell_rings, spell_arrows, lightning_bolts, cannon_blasts]:
		for i in range(entries.size()-1, -1, -1):
			entries[i].age += maxf(0.0, delta)
			if entries[i].age >= entries[i].duration:
				entries.remove_at(i)
	for blast in cannon_blasts:
		if not blast.landed and blast.age >= blast.flight:
			blast.landed = true
			_play_spell(blast.sound)
	if beams.is_empty() and projectiles.is_empty() and spell_rings.is_empty() and spell_arrows.is_empty() and lightning_bolts.is_empty() and cannon_blasts.is_empty() and spell_patterns.active.is_empty() and spell_patterns.anchor.is_empty():
		if _visible_last_frame:
			_instance.hide()
			_geometry.clear_surfaces()
			_visible_last_frame = false
		return
	var mesh := _geometry
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	spell_patterns.draw(self,mesh)
	for blast in cannon_blasts: _cannon(mesh,blast)
	for bolt in lightning_bolts: _lightning(mesh,bolt)
	for arrow in spell_arrows:
		var fraction: float = minf(1.0,arrow.age/arrow.flight)
		arrow.position = arrow.start.lerp(arrow.end,fraction)
		arrow.travelled = arrow.start.distance_to(arrow.position)
		var drawn: Dictionary = arrow.duplicate()
		drawn.color.a *= 1.0 - smoothstep(arrow.flight,arrow.duration,arrow.age)
		_arrow(mesh,drawn)
	for ring in spell_rings:
		var fraction: float = ring.age / ring.duration
		var radius: float = ring.radius * lerpf(0.65, 1.0, fraction)
		var tint: Color = ring.color
		tint.a *= 1.0 - fraction
		for i in 32:
			var a := Vector3(cos(TAU*i/32),0,sin(TAU*i/32)) * radius
			var b := Vector3(cos(TAU*(i+1)/32),0,sin(TAU*(i+1)/32)) * radius
			_ribbon(mesh,ring.center + ring.basis*a,ring.center + ring.basis*b,0.035,tint)
	for beam in beams:
		var color: Color = beam.color
		color.a *= 1.0-beam.age/beam.duration
		_ribbon(mesh, beam.start, beam.end, beam.width, color)
	for shot in projectiles:
		if shot.get("arrow", false):
			_arrow(mesh, shot)
			continue
		var fraction: float = clampf(shot.age/shot.duration, 0.0, 1.0)
		if shot.get("mortar",false):
			_mortar_shell(mesh, shot, fraction)
			continue
		var position: Vector3 = shot.start.lerp(shot.end, fraction)+Vector3.UP*sin(fraction*PI)*shot.arc
		var x: Vector3 = Vector3.RIGHT*shot.visual_size
		var z: Vector3 = Vector3.BACK*shot.visual_size
		var y: Vector3 = Vector3.UP*shot.visual_size
		for edge: Array in [[x, z], [z, -x], [-x, -z], [-z, x]]:
			_triangle(mesh, position+y, position+edge[0], position+edge[1], shot.color)
			_triangle(mesh, position-y, position+edge[1], position+edge[0], shot.color)
	mesh.surface_end()
	_instance.show()
	_visible_last_frame = true

const SHELL_IRON := Color("33383d")
const SHELL_SHINE := Color("6b737a")
const SHELL_BAND := Color("b08a4a")
const FUSE_HOT := Color("ffe27a")
const FUSE_GLOW := Color(1.0, 0.55, 0.18, 0.75)
const SHELL_SMOKE := Color(0.45, 0.43, 0.4, 0.7)
const MARKER := Color(0.92, 0.32, 0.18)

static func _arc(shot: Dictionary, fraction: float) -> Vector3:
	return shot.start.lerp(shot.end, fraction)+Vector3.UP*4.0*fraction*(1.0-fraction)*shot.arc

## A round iron shell with a brass band and a sputtering fuse, a fading smoke
## trail behind it, and a landing marker that tightens on the target as it falls.
func _mortar_shell(mesh: ImmediateMesh, shot: Dictionary, fraction: float) -> void:
	var size: float = shot.visual_size*1.35
	var position := _arc(shot, fraction)
	var ahead := _arc(shot, minf(1.0, fraction+0.02))-position
	var spin: float = shot.age*9.0
	# Ball: an 8-sided bipyramid with a middle band (reads round at game zoom).
	var ring: Array[Vector3] = []
	for i in 8:
		var a := spin+i*TAU/8.0
		ring.append(Vector3(cos(a), 0, sin(a))*size)
	var top := position+Vector3.UP*size
	var bottom := position-Vector3.UP*size
	var band := Vector3.UP*size*0.22
	for i in 8:
		var a := ring[i]
		var b := ring[(i+1)%8]
		var shade := SHELL_SHINE if i < 3 else SHELL_IRON
		_triangle(mesh, top, position+band+b*0.86, position+band+a*0.86, shade)
		_triangle(mesh, bottom, position-band+a*0.86, position-band+b*0.86, SHELL_IRON.darkened(0.25))
		_triangle(mesh, position+band+a*0.86, position+band+b*0.86, position-band+b*0.86, SHELL_BAND if i % 2 == 0 else SHELL_BAND.darkened(0.2))
		_triangle(mesh, position+band+a*0.86, position-band+b*0.86, position-band+a*0.86, SHELL_BAND if i % 2 == 0 else SHELL_BAND.darkened(0.2))
	# Fuse: a flickering spark on the trailing side of the shell.
	var back := -ahead.normalized() if ahead.length_squared() > 0.000001 else Vector3.UP
	var fuse := position+(back*0.7+Vector3.UP*0.7).normalized()*size*1.15
	var flicker := 0.75+0.25*sin(shot.age*47.0)
	_diamond(mesh, fuse, size*0.75*flicker, FUSE_GLOW)
	_diamond(mesh, fuse, size*0.38*flicker, FUSE_HOT)
	# Smoke trail: puffs at earlier points on the arc, older ones larger and fainter.
	for k in range(1, 7):
		var f := fraction-k*0.035
		if f <= 0.0: break
		var puff := SHELL_SMOKE
		puff.a *= 1.0-k/7.0
		_diamond(mesh, _arc(shot, f)+back*size*0.6, size*(0.45+k*0.12), puff)
	# Landing marker: a ring on the ground that closes in and darkens.
	var radius: float = shot.get("ground_radius", 0.0)
	if radius > 0.0:
		var ground: Vector3 = shot.end+Vector3.UP*0.12   # just above the road top
		var marker := MARKER if not shot.get("special", false) else Color("f18655")
		marker.a = 0.18+0.5*fraction*fraction
		_ground_ring(mesh, ground, radius*(1.25-0.25*fraction), radius*0.06+0.01, marker)
		var fill := marker
		fill.a *= 0.22
		_ground_disc(mesh, ground, radius*fraction, fill)

func _diamond(mesh: ImmediateMesh, at: Vector3, size: float, color: Color) -> void:
	var x := Vector3.RIGHT*size
	var z := Vector3.BACK*size
	var y := Vector3.UP*size
	for edge: Array in [[x, z], [z, -x], [-x, -z], [-z, x]]:
		_triangle(mesh, at+y, at+edge[0], at+edge[1], color)
		_triangle(mesh, at-y, at+edge[1], at+edge[0], color)

func _ground_ring(mesh: ImmediateMesh, at: Vector3, radius: float, width: float, color: Color) -> void:
	for i in 24:
		var a := i*TAU/24.0
		var b := (i+1)*TAU/24.0
		var ia := at+Vector3(cos(a), 0, sin(a))*(radius-width)
		var oa := at+Vector3(cos(a), 0, sin(a))*radius
		var ib := at+Vector3(cos(b), 0, sin(b))*(radius-width)
		var ob := at+Vector3(cos(b), 0, sin(b))*radius
		_triangle(mesh, ia, oa, ob, color)
		_triangle(mesh, ia, ob, ib, color)

func _ground_disc(mesh: ImmediateMesh, at: Vector3, radius: float, color: Color) -> void:
	if radius <= 0.001: return
	for i in 16:
		var a := i*TAU/16.0
		var b := (i+1)*TAU/16.0
		_triangle(mesh, at, at+Vector3(cos(a), 0, sin(a))*radius, at+Vector3(cos(b), 0, sin(b))*radius, color)

func _cannon(mesh: ImmediateMesh, blast: Dictionary) -> void:
	# Presentation only: no additional hit, timer, particle emitter or gameplay projectile.
	var tile: float = blast.scale
	var center: Vector3 = blast.center
	if blast.age < blast.flight:
		var approach: Vector3 = (Vector3.UP * 3.2 - blast.right * 1.3) * tile
		var fraction: float = blast.age / blast.flight
		var at := center + approach * (1.0 - fraction * fraction)
		_ribbon(mesh,at,at + approach.normalized() * 0.85 * tile,0.17 * tile,Color(1,0.62,0.24,0.65))
		_octahedron(mesh,at,Vector3.ONE * 0.22 * tile,Color("4c4039"))
		_octahedron(mesh,at - approach.normalized() * 0.12 * tile,Vector3.ONE * 0.13 * tile,Color("ffe5ad"))
		return
	var t: float = (blast.age - blast.flight) / (blast.duration - blast.flight)
	var radius: float = blast.radius * (1.0 - pow(1.0-t,3.0))
	var tint := Color(1,0.60,0.22,(1.0-t)*0.85)
	for i in 32:
		var a := Vector3(cos(TAU*i/32),0,sin(TAU*i/32)) * radius
		var b := Vector3(cos(TAU*(i+1)/32),0,sin(TAU*(i+1)/32)) * radius
		_ribbon(mesh,center + blast.basis*a,center + blast.basis*b,0.13*tile*(1.0-t),tint)
	var core := maxf(0.0,1.0-t*3.0)
	if core > 0:
		_octahedron(mesh,center + Vector3.UP*0.2*tile,Vector3(0.6,0.42,0.6)*tile*core,Color(1,0.70,0.28,core))
		_octahedron(mesh,center + Vector3.UP*0.28*tile,Vector3.ONE*0.31*tile*core,Color(1,0.95,0.75,core))
	for i in 8:
		var angle: float = TAU*i/8.0 + 0.2
		var offset: Vector3 = Vector3(cos(angle),0,sin(angle)) * blast.radius * 0.85 * t
		offset.y = sin(PI*t) * (0.3 + 0.08 * (i%3))
		var size := (0.07 + 0.02 * (i%2)) * tile * (1.0-t)
		_octahedron(mesh,center + blast.basis*offset,Vector3.ONE*size,Color(0.57,0.42,0.28,1.0-t))

func _octahedron(mesh: ImmediateMesh, at: Vector3, size: Vector3, color: Color) -> void:
	var x := Vector3.RIGHT*size.x
	var z := Vector3.BACK*size.z
	var y := Vector3.UP*size.y
	for edge: Array in [[x,z],[z,-x],[-x,-z],[-z,x]]:
		_triangle(mesh,at+y,at+edge[0],at+edge[1],color)
		_triangle(mesh,at-y,at+edge[1],at+edge[0],color.darkened(0.15))

func _arrow(mesh: ImmediateMesh, shot: Dictionary) -> void:
	var forward: Vector3 = shot.direction
	var side := forward.cross(Vector3.UP).normalized()
	if side.length_squared() < 0.001:
		side = Vector3.RIGHT
	var up := side.cross(forward).normalized()
	var tip: Vector3 = shot.position
	var length: float = shot.length
	var tail := tip-forward*length
	var neck := tip-forward*minf(length*0.4, shot.width*4.0)
	# Crossed shaft/head planes remain visible from any camera angle.
	for axis: Vector3 in [side, up]:
		var half_width: Vector3 = axis*shot.width*0.5
		_triangle(mesh, tail-half_width, tail+half_width, neck+half_width, shot.color)
		_triangle(mesh, tail-half_width, neck+half_width, neck-half_width, shot.color)
		_triangle(mesh, tip, neck+axis*shot.width*2.0, neck-axis*shot.width*2.0, shot.color.lightened(0.25))
	var trail: float = minf(shot.trail_length, maxf(0.0, shot.travelled-length))
	if trail <= 0.000001:
		return
	var end := tail-forward*trail
	var half_width: Vector3 = side*shot.trail_width*0.5
	var color: Color = shot.color
	color.a *= 0.4
	# Taper both width and alpha to zero, with no particles or per-arrow nodes.
	for point: Vector3 in [tail-half_width, tail+half_width, end]:
		var tint := color
		if point == end:
			tint.a = 0.0
		mesh.surface_set_color(tint)
		mesh.surface_add_vertex(point)

func _ribbon(mesh: ImmediateMesh, start: Vector3, end: Vector3, width: float, color: Color) -> void:
	var side := (end-start).cross(Vector3.UP).normalized()
	if side.length_squared() < 0.001:
		side = Vector3.RIGHT
	side *= width/2.0
	_triangle(mesh, start-side, start+side, end+side, color)
	_triangle(mesh, start-side, end+side, end-side, color)

func _triangle(mesh: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	mesh.surface_set_color(color)
	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(b)
	mesh.surface_add_vertex(c)
