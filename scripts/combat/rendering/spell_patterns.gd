extends RefCounted
## Bounded, value-only spell glyphs. Drawn into AttackVisuals' existing mesh.
const LIMIT := 24
const COLORS := {
	&"bind":Color("a8b6ed"), &"fortify":Color("77c9d5"),
	&"rally":Color("edcc7b"), &"reinforce":Color("91d1ac"),
	&"last":Color("c2ddff"), &"charge":Color("f2a16c"),
	&"snipe":Color("e3e6cd"),
}
var active: Array[Dictionary] = []
var anchor: Dictionary = {}

func set_anchor(center: Vector3, radius: float, map: GridMap) -> void:
	anchor = {"center":center,"radius":radius,"basis":map.global_basis*Basis.from_scale(map.cell_size),"scale":map.cell_size.x}

func add(kind: StringName, center: Vector3, radius: float, map: GridMap, right: Vector3) -> void:
	if active.size() >= LIMIT: active.pop_front()
	active.append({"kind":kind,"center":center,"radius":radius,"basis":map.global_basis*Basis.from_scale(map.cell_size),"scale":map.cell_size.x,"right":right,"age":0.0,"duration":0.8 if kind == &"charge" else (0.35 if kind == &"snipe" else 0.65)})

func finish_charge(center: Vector3) -> void:
	for i in active.size():
		if active[i].kind == &"charge" and active[i].center.is_equal_approx(center):
			active.remove_at(i)
			return

func advance(delta: float) -> void:
	for i in range(active.size()-1,-1,-1):
		active[i].age += maxf(0,delta)
		if active[i].age >= active[i].duration: active.remove_at(i)

func draw(host: Node3D, mesh: ImmediateMesh) -> void:
	if not anchor.is_empty(): _circle(host,mesh,anchor,anchor.radius,Color(0.91,0.57,0.34,0.9),32)
	for effect in active:
		var t: float = effect.age/effect.duration
		var tint: Color = COLORS[effect.kind]
		tint.a = 1.0-smoothstep(0.5,1.0,t)
		var radius: float = effect.radius
		match effect.kind:
			&"charge":
				_circle(host,mesh,effect,radius,Color(tint,0.18),32)
				_circle(host,mesh,effect,radius,tint,maxi(1,int(32*(1.0-t))))
				continue
			&"bind": radius *= lerpf(1.0,0.55,t)
			&"snipe": radius = lerpf(0.5,0.15,t)
			_: radius *= 1.0-pow(1.0-t,3)
		_circle(host,mesh,effect,radius,Color(tint,tint.a*0.7),32)
		var anchor: Vector3 = effect.center + Vector3.UP*effect.scale*(0.15+t*0.3)
		match effect.kind:
			&"bind":
				for i in 8:
					var angle := TAU*i/8.0
					var at: Vector3 = effect.center + effect.basis*Vector3(cos(angle)*radius,0.12,sin(angle)*radius)
					_outline(host,mesh,effect,at,[Vector2(0,0.15),Vector2(0.09,0),Vector2(0,-0.15),Vector2(-0.09,0)],tint,true)
			&"fortify", &"last":
				var size := 1.25 if effect.kind == &"last" else 1.0
				_outline(host,mesh,effect,anchor,[Vector2(-0.35,0.65)*size,Vector2(0,0.78)*size,Vector2(0.35,0.65)*size,Vector2(0.28,0.2)*size,Vector2(0,-0.03)*size,Vector2(-0.28,0.2)*size],tint,true)
				if effect.kind == &"last":
					for x in [-0.11,0.11]: _outline(host,mesh,effect,anchor,[Vector2(x,0.24),Vector2(x,0.65)],tint,false)
			&"reinforce", &"rally":
				var count := 2 if effect.kind == &"reinforce" else 3
				for i in count:
					var at: Vector3 = anchor + effect.right*(float(i)-(count-1)*0.5)*0.45*effect.scale
					_outline(host,mesh,effect,at,[Vector2(-0.12,0.22),Vector2(0,0.38),Vector2(0.12,0.22)],tint,false)
					_outline(host,mesh,effect,at,[Vector2(0,0.02),Vector2(0,0.36)],tint,false)
			&"snipe":
				for i in 4:
					var direction := Vector2(cos(TAU*i/4),sin(TAU*i/4))
					_outline(host,mesh,effect,effect.center,[direction*radius,direction*(radius+0.18)],tint,false)

func _circle(host: Node3D, mesh: ImmediateMesh, effect: Dictionary, radius: float, tint: Color, segments: int) -> void:
	for i in segments:
		var a := Vector3(cos(TAU*i/32),0,sin(TAU*i/32))*radius
		var b := Vector3(cos(TAU*(i+1)/32),0,sin(TAU*(i+1)/32))*radius
		host._ribbon(mesh,effect.center+effect.basis*a,effect.center+effect.basis*b,0.035*effect.scale,tint)

func _outline(host: Node3D, mesh: ImmediateMesh, effect: Dictionary, at: Vector3, points: Array, tint: Color, closed: bool) -> void:
	# Camera-facing quads keep vertical glyph strokes visible from the game camera.
	for i in (points.size() if closed else points.size()-1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i+1)%points.size()]
		var normal := (b-a).orthogonal().normalized()*0.023
		var world: Array[Vector3] = []
		for p: Vector2 in [a-normal,a+normal,b+normal,b-normal]:
			world.append(at+(effect.right*p.x+Vector3.UP*p.y)*effect.scale)
		host._triangle(mesh,world[0],world[1],world[2],tint)
		host._triangle(mesh,world[0],world[2],world[3],tint)
