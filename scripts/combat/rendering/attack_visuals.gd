extends Node3D
## Trails share one mesh; pooled scene-authored bursts handle AOE impacts.
var projectiles: Array[Dictionary] = []
var beams: Array[Dictionary] = []
var spell_rings: Array[Dictionary] = []
var spell_arrows: Array[Dictionary] = []
var lightning_bolts: Array[Dictionary] = []
var cannon_blasts: Array[Dictionary] = []
## Commander cannon shells in flight, drawn like mortar shells.
var spell_shells: Array[Dictionary] = []
const ARROW_OUTLINE := Color(0.1, 0.07, 0.05)
var _rng := RandomNumberGenerator.new()
## The arrow sounds swell for ~0.2 s before their loud release; start at the release
## so it is heard the moment the arrows leave the castle.
const ARROW_SOUND_LEAD := {&"shot":0.18, &"support":0.13, &"volley":0.2, &"snipe":0.11}
## The cannon spell sounds are a firing crack followed by the blast: the crack plays as the
## shell leaves the castle and the blast (from this offset on) when it lands.
const CANNON_SPLIT := 0.125
var _voice_stop_at := {}
## Audio output lags the picture by a few frames; blasts start this much early so they land together.
const AUDIO_LEAD := 0.05
var _pending_sounds: Array[Dictionary] = []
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
		lightning_bolts.append(_make_bolt(center, map.cell_size.x))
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

## Launches an attack spell from the castle keep toward `center` and returns the
## flight time; the caller resolves the damage when that time has passed.
func spell_launch(origin: Vector3, center: Vector3, radius: float, kind: StringName, color: Color, map: GridMap, follow: Node3D = null) -> float:
	var tile := map.cell_size.x
	var distance := origin.distance_to(center) / tile
	if kind in [&"cannon",&"double"]:
		var flight := clampf(0.45 + distance * 0.035, 0.5, 1.1)
		if spell_shells.size() >= 8: spell_shells.pop_front()
		var boom: AudioStream = SPELL_CANNON if kind == &"cannon" else SPELL_SOUNDS[kind]
		_play_spell(boom, 0.0, CANNON_SPLIT)
		_pending_sounds.append({"stream":boom, "from":CANNON_SPLIT, "delay":maxf(0.0, flight - AUDIO_LEAD)})
		spell_shells.append({"start":origin,"end":center,"arc":clampf(distance * 0.3, 1.2, 5.0) * tile,"age":0.0,"duration":flight,"visual_size":0.17 * tile,"ground_radius":radius * tile,"special":false})
		return flight
	var flight := clampf(0.3 + distance * 0.028, 0.35, 0.95)
	if kind == &"snipe": flight *= 0.7
	var count: int = {&"shot":6,&"support":3,&"volley":12,&"snipe":1}.get(kind, 6)
	var spots := [Vector2(-0.48,-0.28),Vector2(0.05,-0.52),Vector2(0.47,-0.12),Vector2(-0.32,0.33),Vector2(0.28,0.38),Vector2.ZERO]
	var arc := clampf(distance * 0.18, 0.8, 3.5) * tile * (0.5 if kind == &"snipe" else 1.0)
	for i in count:
		if spell_arrows.size() >= 96: spell_arrows.pop_front()
		var at: Vector2 = spots[i % spots.size()] * radius
		if count != 6:
			at = Vector2(cos(TAU*i/count),sin(TAU*i/count)) * radius * (0.3 if i%2 == 0 else 0.65)
		if count == 1: at = Vector2.ZERO
		var end := center + map.global_basis * Vector3(at.x*map.cell_size.x,0,at.y*map.cell_size.z)
		# A small spread at the keep so the volley leaves as a bundle, not one line.
		var start := origin + map.global_basis * Vector3(at.x, 0, at.y) * 0.08 * tile
		var arrow := {"start":start,"end":end,"position":start,"direction":(end-start).normalized(),"arc":arc*(1.0+0.06*(i%3)),"follow":follow,"age":0.0,"duration":flight+0.12,"flight":flight-0.01*(i%4),"length":0.85*tile,"width":0.065*tile,"trail_length":0.7*tile,"trail_width":0.045*tile,"travelled":0.0,"color":color.lightened(0.35),"outline":0.016*tile}
		if count == 1:
			arrow.length *= 1.6
			arrow.width *= 1.4
		spell_arrows.append(arrow)
	_play_spell(SPELL_SHOOTING if kind == &"shot" else SPELL_SOUNDS[kind], float(ARROW_SOUND_LEAD.get(kind, 0.0)))
	return flight

## Impact of a launched attack spell. Cannon shells explode on their own when they land.
func spell_landed(center: Vector3, radius: float, kind: StringName, color: Color, map: GridMap) -> void:
	if kind in [&"cannon",&"double"]:
		restored_bursts.mortar_impact(center, radius * map.cell_size.x)
		return
	if spell_rings.size() >= 16: spell_rings.pop_front()
	spell_rings.append({"center":center, "basis":map.global_basis * Basis.from_scale(map.cell_size), "radius":0.22 if kind == &"snipe" else radius, "color":color, "age":0.0, "duration":0.3})
	if kind == &"snipe": spell_patterns.add(kind,center,radius,map,_screen_right())
	add_impact(center, 0.18 if kind == &"snipe" else radius, color, map)

static func _lob(start: Vector3, end: Vector3, height: float, fraction: float) -> Vector3:
	return start.lerp(end, fraction) + Vector3.UP * 4.0 * fraction * (1.0 - fraction) * height

func spell_charge(center: Vector3, radius: float, map: GridMap) -> void:
	spell_patterns.add(&"charge",center,radius,map,_screen_right())
	_play_spell(SPELL_SOUNDS[&"charge"])

func _play_spell(stream: AudioStream, from := 0.0, length := 0.0) -> void:
	var voice := _spell_players[_spell_voice]
	_spell_voice = (_spell_voice + 1) % _spell_players.size()
	voice.stop()
	voice.stream = stream
	voice.play(from)
	if length > 0.0: _voice_stop_at[voice] = Time.get_ticks_msec() + int(length * 1000.0)
	else: _voice_stop_at.erase(voice)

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

## A jagged channel from the sky with forked branches: a wide blue glow, a pale
## middle and a white-hot core, with the double flash of a return stroke.
func _make_bolt(center: Vector3, tile: float) -> Dictionary:
	var right := _screen_right()
	var camera := get_viewport().get_camera_3d()
	var view := camera.global_basis.z.normalized() if camera != null else Vector3.BACK
	var top := center + (Vector3.UP * 5.5 + right * _rng.randf_range(-1.2, 1.2)) * tile
	var main := _jagged(top, center, 0.55 * tile, right, 6)
	var branches: Array = []
	for b in _rng.randi_range(2, 4):
		var from: int = _rng.randi_range(int(main.size() * 0.15), int(main.size() * 0.7))
		var start: Vector3 = main[from]
		var length := start.distance_to(center) * _rng.randf_range(0.25, 0.45)
		var side := right * (1.0 if _rng.randf() < 0.5 else -1.0)
		var end := start + (Vector3.DOWN * 0.8 + side * _rng.randf_range(0.5, 1.0)).normalized() * length
		branches.append(_jagged(start, end, 0.3 * tile, right, 4))
	return {"center":center,"main":main,"branches":branches,"view":view,"scale":tile,"age":0.0,"duration":0.42}

func _jagged(from: Vector3, to: Vector3, spread: float, right: Vector3, depth: int) -> PackedVector3Array:
	var points := PackedVector3Array([from, to])
	var amount := spread
	for level in depth:
		var next := PackedVector3Array()
		for i in points.size() - 1:
			next.append(points[i])
			var mid := (points[i] + points[i+1]) * 0.5
			next.append(mid + right * _rng.randf_range(-amount, amount) + Vector3.UP * _rng.randf_range(-amount, amount) * 0.25)
		next.append(points[-1])
		points = next
		amount *= 0.55
	return points

## Brightness over the strike: flash, flicker dark, return stroke, fade.
static func _bolt_flash(age: float) -> float:
	if age < 0.05: return 1.0
	if age < 0.09: return 0.35
	if age < 0.15: return 1.0
	return clampf(1.0 - (age - 0.15) / 0.27, 0.0, 1.0)

func _lightning(mesh: ImmediateMesh, bolt: Dictionary) -> void:
	var flash := _bolt_flash(bolt.age)
	if flash <= 0.0: return
	var tile: float = bolt.scale
	var layers := [[0.42, Color(0.3,0.45,1.0,0.3)], [0.2, Color(0.38,0.6,1.0,0.9)], [0.08, Color(1,1,1,1)]]
	for layer: Array in layers:
		var tint: Color = layer[1]
		tint.a *= flash
		_bolt_path(mesh, bolt.main, layer[0] * tile, tint, bolt.view, true)
		var thin: Color = tint
		thin.a *= 0.8
		for branch: PackedVector3Array in bolt.branches:
			_bolt_path(mesh, branch, layer[0] * tile * 0.55, thin, bolt.view)
	# Ground flash where the channel meets the road.
	var glow := Color(0.7,0.85,1.0,0.55*flash)
	_ground_disc(mesh, bolt.center + Vector3.UP * 0.02, 0.9 * tile * (0.6 + 0.4 * flash), glow)
	_diamond(mesh, bolt.center + Vector3.UP * 0.1 * tile, 0.22 * tile * flash, Color(1,1,1,flash))

func _bolt_path(mesh: ImmediateMesh, points: PackedVector3Array, width: float, color: Color, view: Vector3, fade_in := false) -> void:
	# One continuous strip with mitred joints, so the translucent glow never stacks at bends.
	var sides: Array[Vector3] = []
	var count := points.size()
	for i in count:
		var tangent := points[mini(i+1, count-1)] - points[maxi(i-1, 0)]
		var taper := 1.0 - 0.6 * float(i) / count
		sides.append(tangent.cross(view).normalized() * width * 0.5 * taper)
	for i in count - 1:
		var a := points[i]
		var b := points[i+1]
		var tint := color
		if fade_in: tint.a *= smoothstep(0.0, 0.18, float(i) / count)   # emerges from the cloud
		_triangle(mesh, a - sides[i], a + sides[i], b + sides[i+1], tint)
		_triangle(mesh, a - sides[i], b + sides[i+1], b - sides[i+1], tint)

func _process(delta: float) -> void:
	delta *= CombatClock.speed(self)
	$ImpactEffects.advance(delta)
	spell_patterns.advance(delta)
	if not _voice_stop_at.is_empty():
		var now := Time.get_ticks_msec()
		for voice: AudioStreamPlayer in _voice_stop_at.keys():
			if now >= int(_voice_stop_at[voice]):
				voice.stop()
				_voice_stop_at.erase(voice)
	for i in range(_pending_sounds.size()-1, -1, -1):
		_pending_sounds[i].delay -= maxf(0.0, delta)
		if _pending_sounds[i].delay <= 0.0:
			_play_spell(_pending_sounds[i].stream, _pending_sounds[i].get("from", 0.0))
			_pending_sounds.remove_at(i)
	for entries: Array in [beams, spell_rings, spell_arrows, lightning_bolts, cannon_blasts, spell_shells]:
		for i in range(entries.size()-1, -1, -1):
			entries[i].age += maxf(0.0, delta)
			if entries[i].age >= entries[i].duration:
				entries.remove_at(i)
	for blast in cannon_blasts:
		if not blast.landed and blast.age >= blast.flight:
			blast.landed = true
			_play_spell(blast.sound)
	if beams.is_empty() and projectiles.is_empty() and spell_rings.is_empty() and spell_arrows.is_empty() and lightning_bolts.is_empty() and cannon_blasts.is_empty() and spell_shells.is_empty() and spell_patterns.active.is_empty() and spell_patterns.anchor.is_empty():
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
	for shell in spell_shells: _mortar_shell(mesh, shell, clampf(shell.age / shell.duration, 0.0, 1.0))
	for arrow in spell_arrows:
		var fraction: float = minf(1.0,arrow.age/arrow.flight)
		if arrow.has("arc"):
			var follow: Variant = arrow.follow
			if follow != null and not is_instance_valid(follow): arrow.follow = null
			elif follow != null and fraction < 1.0 and follow.is_inside_tree():
				arrow.end = follow.global_position + Vector3.UP * 0.12
			var previous: Vector3 = arrow.position
			arrow.position = _lob(arrow.start, arrow.end, arrow.arc, fraction)
			var ahead := _lob(arrow.start, arrow.end, arrow.arc, minf(1.0, fraction + 0.03)) - _lob(arrow.start, arrow.end, arrow.arc, maxf(0.0, fraction - 0.03))
			if ahead.length_squared() > 0.000001: arrow.direction = ahead.normalized()
			arrow.travelled += previous.distance_to(arrow.position)
		else:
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
		if shot.get("hidden", false): continue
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
	if blast.age < blast.flight and blast.has("origin"):
		var fraction: float = blast.age / blast.flight
		var at := _lob(blast.origin, center, blast.arc, fraction)
		var behind := _lob(blast.origin, center, blast.arc, maxf(0.0, fraction - 0.06))
		if behind.distance_squared_to(at) > 0.000001:
			_ribbon(mesh,at,at + (behind - at).normalized() * 0.7 * tile,0.15 * tile,Color(1,0.62,0.24,0.6))
		_octahedron(mesh,at,Vector3.ONE * 0.22 * tile,Color("4c4039"))
		_octahedron(mesh,behind.lerp(at,0.7),Vector3.ONE * 0.12 * tile,Color("ffe5ad"))
		return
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
	if shot.get("outline", 0.0) > 0.0:
		_spell_arrow(mesh, shot)
		return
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

const ARROW_SHAFT := Color(0.47, 0.31, 0.18)
const ARROW_HEAD := Color(0.8, 0.82, 0.86)

## A commander arrow drawn flat toward the camera: wooden shaft, steel head and
## two feathers, each piece rimmed in dark so it reads against a bright sky.
func _spell_arrow(mesh: ImmediateMesh, shot: Dictionary) -> void:
	var alpha: float = shot.color.a
	if alpha <= 0.01: return
	var forward: Vector3 = shot.direction
	var camera := get_viewport().get_camera_3d()
	var view := camera.global_basis.z if camera != null else Vector3.BACK
	var side := forward.cross(view).normalized()
	if side.length_squared() < 0.001: side = forward.cross(Vector3.UP).normalized()
	var length: float = shot.length
	var w: float = shot.width * 0.5          # shaft thickness
	var head_length := length * 0.2
	var head_width := w * 2.6
	var fletch := length * 0.24
	var fan := w * 2.2
	var tail: Vector3 = shot.position - forward * length
	var pieces: Array = [
		[[0.0, -w*0.5], [length-head_length*0.7, -w*0.5], [length-head_length*0.7, w*0.5], [0.0, w*0.5]],
		[[length, 0.0], [length-head_length, head_width*0.5], [length-head_length*0.78, 0.0]],
		[[length, 0.0], [length-head_length*0.78, 0.0], [length-head_length, -head_width*0.5]],
		[[length*0.02, w*0.5], [length*0.02+fletch, w*0.5], [length*0.02+fletch*0.3, w*0.5+fan], [0.0, w*0.5+fan*0.85]],
		[[length*0.02, -w*0.5], [0.0, -w*0.5-fan*0.85], [length*0.02+fletch*0.3, -w*0.5-fan], [length*0.02+fletch, -w*0.5]],
	]
	var feather: Color = shot.color
	var colors := [ARROW_SHAFT, ARROW_HEAD, ARROW_HEAD.darkened(0.25), feather, feather.darkened(0.12)]
	var rim: float = shot.outline
	# Faint motion streak behind the feathers.
	var travelled: float = shot.travelled
	var streak := minf(shot.trail_length, maxf(0.0, travelled - length))
	if streak > 0.001:
		var fade := Color(feather, alpha * 0.35)
		_triangle(mesh, tail + side * w, tail - side * w, tail - forward * streak, fade)
	for outline_pass in 2:
		for n in pieces.size():
			var piece: Array = pieces[n]
			var centre := Vector2.ZERO
			for point: Array in piece: centre += Vector2(point[0], point[1])
			centre /= piece.size()
			var corners: Array[Vector3] = []
			for point: Array in piece:
				var at := Vector2(point[0], point[1])
				if outline_pass == 0: at += (at - centre).normalized() * rim
				corners.append(tail + forward * at.x + side * at.y)
			var tint: Color = Color(ARROW_OUTLINE, alpha * 0.85) if outline_pass == 0 else Color(colors[n], alpha)
			for i in range(1, corners.size() - 1):
				_triangle(mesh, corners[0], corners[i], corners[i+1], tint)
