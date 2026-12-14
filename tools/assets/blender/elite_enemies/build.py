"""Run inside Blender through MCP. Reuses the current Art G soldier's body/boots.

    import runpy; runpy.run_path(r"<project>/tools/assets/blender/elite_enemies/build.py", run_name="__main__")

Only BWAR_ELITE_* datablocks belong to this builder. Existing scenes stay intact.
The Cast timeline documents the same rigid gestures sampled by Godot's wrapper
(scripts/enemies/rendering/support_enemy.gd), so node names, pivots and the door
hinge must stay as they are: Root / Rig / Body / Leg1 / Leg-1 / Arms, plus
HornPivot / Horn (horn player) or Cage / DoorPivot / Door (rat collector).

Detail level matches the Art G soldiers: smooth-shaded rounded parts (sharp only at
hard edges), sleeves with cuffs and gloved hands, trims, straps and small props.
"""
from pathlib import Path
import math
import sys
import json
import bpy
from mathutils import Vector, Matrix

SOURCE = Path(__file__).resolve().parent
PROJECT = SOURCE.parents[3]
OUTPUT = PROJECT / "assets/models/enemies/elite"
PREFIX = "BWAR_ELITE_"
sys.path.insert(0, str(SOURCE.parent / "art_slice_g"))
import style as geo  # noqa: E402


def linear(c):
    return c / 12.92 if c < .04045 else ((c + .055) / 1.055) ** 2.4


def color(hexcode):
    return tuple(linear(int(hexcode[i:i+2], 16)/255) for i in (0, 2, 4)) + (1,)


# Godot grades enemy colours (less saturation and contrast), so the sources are vivid.
PALETTE = {k: color(v) for k, v in dict(
    brass="D9A441", rim="F2D27A", inside="6F4E22", leather="6E4A33", strap="4F3424",
    cloth="4E8A4C", cloth_dark="2F5E3A", trim="E2B84C", crimson="B8322E", plume="D8493A",
    glove="7A5238", iron="4C5662", edge="8D979C", wood="8A5A36", wood_dark="5E3B24",
    collector="7A4E8E", collector_dark="4E2F5E", apron="9C7550", boot="494546",
    straw="C8A65E", rat="8E8C8C", rat_pink="D79A97", key="C9A24A").items()}

CENTRE_X = -.04          # the soldier's body is centred slightly off x = 0
SHOULDERS = (Vector((CENTRE_X - .16, -.005, .675)), Vector((CENTRE_X + .16, -.005, .675)))


def empty(scene, key, label, parent=None, at=(0, 0, 0)):
    obj = bpy.data.objects.new(PREFIX+key+"_"+label, None)
    scene.collection.objects.link(obj)
    obj.parent, obj.location = parent, at
    return obj


class Part:
    """One mesh object built from flat-shaded boxes and smooth-shaded rounded shapes."""

    def __init__(self, scene, key, label, parent, at=(0, 0, 0)):
        self.scene, self.name, self.parent, self.at = scene, PREFIX+key+"_"+label, parent, at
        self.verts, self.faces, self.colors, self.smooth = [], [], [], []

    def add(self, shape, tone, at=(0, 0, 0), smooth=False):
        verts, faces = shape
        offset = len(self.verts)
        self.verts.extend(tuple(Vector(v)+Vector(at)) for v in verts)
        self.faces.extend(tuple(i+offset for i in face) for face in faces)
        self.colors.extend([PALETTE[tone]]*len(faces))
        self.smooth.extend([smooth]*len(faces))

    def box(self, at, size, tone, bevel=.006):
        self.add(geo.box(*size, bevel), tone, at)

    def beam(self, start, end, width, tone):
        self.add(geo.beam(start, end, width), tone)

    def tube(self, points, radii, tone, sides=10, caps=True):
        self.add(sweep(points, radii, sides, caps), tone, smooth=True)

    def ball(self, centre, radii, tone, rings=6, sides=10):
        self.add(ellipsoid(radii, rings, sides), tone, centre, smooth=True)

    def finish(self, material):
        mesh = bpy.data.meshes.new(self.name+"_Mesh")
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        colors = mesh.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
        for face, tint, smooth in zip(mesh.polygons, self.colors, self.smooth):
            face.use_smooth = smooth
            for index in face.loop_indices: colors.data[index].color = tint
        # Rounded parts shade smoothly; hard edges (boxes, rims, caps) stay crisp.
        mesh.set_sharp_from_angle(angle=math.radians(48))
        mesh.materials.append(material)
        obj = bpy.data.objects.new(self.name, mesh)
        self.scene.collection.objects.link(obj)
        obj.parent, obj.location = self.parent, self.at
        return obj


# ------------------------------------------------------------------ rounded shapes
def _frame(tangent):
    t = tangent.normalized()
    up = Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((1, 0, 0))
    a = t.cross(up).normalized()
    return a, t.cross(a).normalized()


def sweep(points, radii, sides=10, caps=True, flat=1.0):
    """A smooth tube through `points` with a radius per point (`flat` squashes it)."""
    points = [Vector(p) for p in points]
    verts, faces = [], []
    n = len(points)
    for i, p in enumerate(points):
        tangent = points[min(i+1, n-1)] - points[max(i-1, 0)]
        a, b = _frame(tangent)
        r = radii[i]
        for k in range(sides):
            ang = math.tau*k/sides
            verts.append(tuple(p + a*math.cos(ang)*r + b*math.sin(ang)*r*flat))
    for i in range(n-1):
        for k in range(sides):
            m = (k+1) % sides
            faces.append((i*sides+k, i*sides+m, (i+1)*sides+m, (i+1)*sides+k))
    if caps:
        faces.append(tuple(reversed(range(sides))))
        faces.append(tuple((n-1)*sides+k for k in range(sides)))
    return verts, faces


def ellipsoid(radii, rings=6, sides=10):
    rx, ry, rz = radii
    verts = [(0, 0, -rz)]
    for j in range(1, rings):
        phi = math.pi*j/rings - math.pi/2
        for k in range(sides):
            th = math.tau*k/sides
            verts.append((rx*math.cos(phi)*math.cos(th), ry*math.cos(phi)*math.sin(th), rz*math.sin(phi)))
    verts.append((0, 0, rz))
    faces = []
    for k in range(sides):
        faces.append((0, 1+(k+1) % sides, 1+k))
    for j in range(rings-2):
        for k in range(sides):
            a, b = 1+j*sides+k, 1+j*sides+(k+1) % sides
            faces.append((a, b, b+sides, a+sides))
    top = len(verts)-1
    base = 1+(rings-2)*sides
    for k in range(sides):
        faces.append((base+k, base+(k+1) % sides, top))
    return verts, faces


def lathe(profile, sides=14, centre=(0, 0)):
    """Surface of revolution about the Z axis: profile = [(radius, z)], open ends."""
    verts, faces = [], []
    for r, z in profile:
        for k in range(sides):
            ang = math.tau*k/sides
            verts.append((centre[0]+r*math.cos(ang), centre[1]+r*math.sin(ang), z))
    for i in range(len(profile)-1):
        for k in range(sides):
            m = (k+1) % sides
            faces.append((i*sides+k, i*sides+m, (i+1)*sides+m, (i+1)*sides+k))
    return verts, faces


def bell(path, outer, inner, sides=16):
    """Hollow horn: outer skin along `path`, a lip, and the inside skin back to the throat."""
    points = [Vector(p) for p in path]
    rings = []
    for i, p in enumerate(points):
        tangent = points[min(i+1, len(points)-1)] - points[max(i-1, 0)]
        rings.append((p, *_frame(tangent)))
    verts, faces = [], []
    for radii in (outer, inner):
        for (p, a, b), r in zip(rings, radii):
            for k in range(sides):
                ang = math.tau*k/sides
                verts.append(tuple(p + a*math.cos(ang)*r + b*math.sin(ang)*r))
    n = len(points)
    for layer, flip in ((0, False), (n, True)):
        for i in range(n-1):
            for k in range(sides):
                m = (k+1) % sides
                q = ((layer+i)*sides+k, (layer+i)*sides+m, (layer+i+1)*sides+m, (layer+i+1)*sides+k)
                faces.append(tuple(reversed(q)) if flip else q)
    for i, flip in ((0, True), (n-1, False)):   # mouthpiece end and lip join the two skins
        for k in range(sides):
            m = (k+1) % sides
            q = (i*sides+k, (n+i)*sides+k, (n+i)*sides+m, i*sides+m)
            faces.append(tuple(reversed(q)) if flip else q)
    return verts, faces


# ------------------------------------------------------------------ shared pieces
def arm(part, shoulder, elbow, wrist, sleeve, cuff, hand_tone='glove', hand=.052):
    """Sleeved arm with a cuff and a mitten hand, like the Art G soldiers."""
    s, e, w = Vector(shoulder), Vector(elbow), Vector(wrist)
    part.ball(s, (.062, .062, .058), sleeve, 6, 10)
    part.tube([s, s.lerp(e, .5), e, e.lerp(w, .5), w], [.054, .052, .049, .046, .045], sleeve, 10)
    d = (w-e).normalized()
    part.tube([w - d*.012, w + d*.02], [.052, .052], cuff, 10)
    part.ball(w + d*(hand*.95), (hand, hand*.92, hand*1.05), hand_tone, 6, 10)


def recolor(obj, tone):
    colors = obj.data.color_attributes.active_color
    for datum in colors.data:
        r, g, b, a = datum.color_srgb
        # Pale linen becomes the livery; face, steel and boots stay.
        if min(r, g, b) > .5 and max(r, g, b)-min(r, g, b) < .24 and r >= b:
            datum.color = PALETTE[tone]


def clean(key):
    prefix = PREFIX+key+"_"
    for obj in list(bpy.data.objects):
        if obj.name.startswith(prefix): bpy.data.objects.remove(obj, do_unlink=True)
    for group in (bpy.data.meshes, bpy.data.materials, bpy.data.actions):
        for data in list(group):
            if data.name.startswith(prefix) and data.users == 0: group.remove(data)


def import_parts(path, keep):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    found = {}
    for obj in set(bpy.data.objects)-before:
        label = obj.name.split('.')[0]
        if label in keep and obj.type == 'MESH':
            found[label] = obj
        else:
            mesh = obj.data if obj.type == 'MESH' else None
            bpy.data.objects.remove(obj, do_unlink=True)
            if mesh is not None and mesh.users == 0: bpy.data.meshes.remove(mesh)
    return found


def rat_copy(part, at, yaw, scale):
    """A small caged rat from the Art G rat (body, legs and tail baked into one part)."""
    parts = import_parts(PROJECT / 'assets/models/enemies/art_g/rats.glb', ('Body', 'LegBL', 'LegBR', 'LegFL', 'LegFR', 'Tail'))
    spin = Matrix.Rotation(yaw, 4, 'Z')
    for obj in parts.values():
        mesh = obj.data
        colors = mesh.color_attributes.active_color
        world = spin @ Matrix.Diagonal((scale, scale, scale, 1)) @ obj.matrix_basis
        offset = len(part.verts)
        part.verts.extend(tuple(world @ v.co + Vector(at)) for v in mesh.vertices)
        part.faces.extend(tuple(i+offset for i in p.vertices) for p in mesh.polygons)
        for p in mesh.polygons:
            c = colors.data[p.loop_indices[0]].color if colors.domain == 'CORNER' else colors.data[p.vertices[0]].color
            part.colors.append(tuple(c))
            part.smooth.append(p.use_smooth)
        bpy.data.objects.remove(obj, do_unlink=True)
        if mesh.users == 0: bpy.data.meshes.remove(mesh)


# ------------------------------------------------------------------ the two units
def horn_player(scene, key, rig, mat):
    """Herald: green tabard and short mantle, a red plume, and a long brass herald's
    trumpet with a crimson banner, held in both hands."""
    dress = Part(scene, key, 'Dress', rig)
    x = CENTRE_X
    # tabard: front and back panels with gold borders and a gold badge
    for side in (1, -1):
        y = .13 if side > 0 else -.163       # just outside the tunic's front and back
        dress.box((x, y, .555), (.17, .018, .31), 'cloth_dark', .008)
        for z in (.555 + .145, .41):
            dress.box((x, y + .006*side, z), (.185, .012, .02), 'trim', .004)
        for sx in (-1, 1):
            dress.box((x + sx*.088, y + .006*side, .555), (.014, .012, .31), 'trim', .003)
    dress.add(geo.prism_xz([(0, .035), (.028, 0), (0, -.035), (-.028, 0)], 0, .012), 'trim', (x, .139, .57))
    # short mantle over the shoulders, with a brass clasp
    dress.add(lathe([(.205, .655), (.19, .7), (.15, .745), (.11, .76)], 16, (x, 0)), 'cloth', smooth=True)
    dress.add(lathe([(.212, .643), (.207, .66)], 16, (x, 0)), 'trim', smooth=True)
    dress.ball((x, .15, .74), (.022, .012, .022), 'brass', 4, 8)
    # baldric across the chest and a leather pouch on the belt
    dress.beam((x - .15, .148, .73), (x + .1, .148, .45), .028, 'strap')
    dress.box((x + .13, .1, .44), (.07, .05, .07), 'leather', .012)
    dress.box((x + .13, .127, .465), (.072, .006, .03), 'strap', .003)
    # red plume swept back from the helmet crown
    plume = [(x, -.02, 1.0), (x, -.07, 1.07), (x, -.15, 1.1), (x, -.22, 1.07), (x, -.26, 1.01)]
    dress.add(sweep(plume, [.012, .03, .034, .022, .004], 8, True, .45), 'plume', smooth=True)
    dress.ball((x, -.015, 1.0), (.02, .02, .016), 'brass', 4, 8)
    dress.finish(mat)

    mouth = Vector((x, .13, .83))
    assembly = empty(scene, key, 'HornPivot', rig, tuple(mouth))
    horn = Part(scene, key, 'Horn', assembly)

    def lift(y):
        return .12*(y/.66)**2
    # long straight herald's trumpet along +Y, rising slightly, with a flared bell
    path = [(0, y, lift(y)) for y in (0, .04, .12, .22, .32, .42, .5, .56, .6, .63, .65)]
    outer = [.022, .014, .013, .013, .014, .016, .024, .045, .08, .13, .16]
    inner = [.012, .008, .008, .008, .009, .011, .018, .037, .071, .121, .15]
    horn.add(bell(path, outer, inner, 16), 'brass', smooth=True)
    horn.add(sweep([(0, .645, lift(.645)), (0, .662, lift(.662))], [.168, .168], 16, False), 'rim', smooth=True)
    for y, r in ((.03, .026), (.2, .02), (.36, .022)):          # mouthpiece cup and two knops
        horn.add(sweep([(0, y-.012, lift(y)), (0, y+.012, lift(y))], [r, r], 12, True), 'rim', smooth=True)
    # crimson banner with a gold hem and badge, hung from the tube
    y0, y1 = .14, .38
    z0, z1 = lift(y0) - .016, lift(y1) - .016
    k, ym = -.15, (y0+y1)/2
    horn.add(geo.prism_yz([(y0, z0), (y1, z1), (y1, z1 + k), (ym, z1 + k + .05), (y0, z0 + k)], -.005, .005), 'crimson')
    horn.add(geo.prism_yz([(y0, z0 + k), (ym, z1 + k + .05), (ym, z1 + k + .035), (y0, z0 + k - .015)], -.006, .006), 'trim')
    horn.add(geo.prism_yz([(ym, z1 + k + .05), (y1, z1 + k), (y1, z1 + k - .015), (ym, z1 + k + .035)], -.006, .006), 'trim')
    zm = (z0+z1)/2 - .06
    horn.add(geo.prism_yz([(ym, zm+.035), (ym+.028, zm), (ym, zm-.035), (ym-.028, zm)], -.008, .008), 'trim')
    for y, z in ((y0, z0+.016), (y1, z1+.016)):
        horn.add(sweep([(-.012, y, z), (.012, y, z)], [.016, .016], 8, False), 'rim', smooth=True)
    bell_obj = horn.finish(mat)

    # both hands on the tube at the rest pose (the pivot dips the trumpet 18 degrees)
    rest = Matrix.Rotation(math.radians(-18), 3, 'X')
    grips = [mouth + rest @ Vector((0, d, lift(d) - .03)) for d in (.12, .28)]
    arms = Part(scene, key, 'Arms', rig)
    for shoulder, grip, out in ((SHOULDERS[0], grips[0], -1), (SHOULDERS[1], grips[1], 1)):
        elbow = shoulder.lerp(grip, .5) + Vector((out*.07, -.02, -.07))
        wrist = grip - (grip - elbow).normalized()*.045
        arm(arms, shoulder, elbow, wrist, 'cloth', 'trim')
    arms.finish(mat)

    for frame in range(1, 62):
        t = (frame-1)/60
        envelope = min(1, t/.22, (1-t)/.2)
        assembly.rotation_euler.x = math.radians(-18+24*envelope)
        beat = math.sin(t*math.tau*4)*envelope
        bell_obj.scale = (1-.018*beat, 1+.065*beat, 1-.018*beat)
        assembly.keyframe_insert('rotation_euler', frame=frame)
        bell_obj.keyframe_insert('scale', frame=frame)


CAGE = Vector((.39, .18, 0))
CAGE_R = .235
FLOOR, TOP = .2, .62
DOOR = (math.radians(118), math.radians(62))   # front arc of bars that swings open


def cage_ring(part, z, radius, thick, tone, sides=20):
    pts = [(CAGE.x + radius*math.cos(math.tau*k/sides), CAGE.y + radius*math.sin(math.tau*k/sides), z) for k in range(sides+1)]
    part.add(sweep(pts, [thick]*len(pts), 6, False), tone, smooth=True)


def rat_collector(scene, key, rig, mat):
    """Rat catcher: purple coat with a leather apron and hood, a ring of keys, and a
    round iron cage with two rats inside, carried by its top ring."""
    dress = Part(scene, key, 'Dress', rig)
    x = CENTRE_X
    # leather apron with a pocket and neck straps
    dress.box((x, .132, .47), (.19, .018, .25), 'apron', .01)
    dress.box((x, .143, .45), (.09, .01, .07), 'leather', .006)
    dress.beam((x - .07, .125, .6), (x - .05, .1, .74), .02, 'strap')
    dress.beam((x + .07, .125, .6), (x + .05, .1, .74), .02, 'strap')
    # hood thrown back behind the helmet
    dress.ball((x, -.13, .79), (.13, .07, .09), 'collector_dark', 6, 12)
    dress.add(lathe([(.135, .735), (.125, .765), (.1, .785)], 16, (x, -.005)), 'collector_dark', smooth=True)
    # key ring hanging from the belt, in front of the left hip
    kx, ky, kz = x - .14, .135, .42
    ring = [(kx + .03*math.cos(math.tau*k/12), ky, kz + .03*math.sin(math.tau*k/12)) for k in range(13)]
    dress.add(sweep(ring, [.006]*13, 5, False), 'key', smooth=True)
    for dx, dz, tilt in ((-.014, -.052, .25), (.012, -.058, -.2), (0, -.064, 0)):
        dress.box((kx + dx, ky + .004, kz + dz), (.012, .008, .055), 'key', .002)
        dress.box((kx + dx + .008, ky + .004, kz + dz - .02), (.012, .008, .01), 'key', .002)
    dress.finish(mat)

    cage = Part(scene, key, 'Cage', rig)
    # wooden floor, straw and two rats
    cage.add(lathe([(.0, FLOOR - .03), (CAGE_R + .02, FLOOR - .03), (CAGE_R + .025, FLOOR - .005),
                    (CAGE_R + .02, FLOOR + .015), (.0, FLOOR + .015)], 20, tuple(CAGE.xy)), 'wood')
    cage.add(lathe([(.0, FLOOR + .016), (CAGE_R - .02, FLOOR + .016), (CAGE_R - .03, FLOOR + .03), (.0, FLOOR + .045)],
                   16, tuple(CAGE.xy)), 'straw', smooth=True)
    # tails toward the middle, so nothing pokes through the bars
    rat_copy(cage, (CAGE.x - .09, CAGE.y - .01, FLOOR + .03), math.radians(90), .42)
    rat_copy(cage, (CAGE.x + .09, CAGE.y + .04, FLOOR + .03), math.radians(-90), .4)
    # iron bands and the fixed bars (the front arc belongs to the door)
    cage_ring(cage, FLOOR + .02, CAGE_R, .014, 'iron')
    cage_ring(cage, TOP, CAGE_R, .014, 'iron')
    cage_ring(cage, (FLOOR+TOP)/2 + .04, CAGE_R + .003, .009, 'edge')
    for k in range(16):
        ang = math.tau*k/16 + math.tau/32
        dome = [(CAGE.x + CAGE_R*math.cos(ang)*c, CAGE.y + CAGE_R*math.sin(ang)*c, TOP + .14*s)
                for c, s in ((1, 0), (.92, .45), (.7, .82), (.38, .98), (.12, 1.0))]
        cage.add(sweep(dome, [.0085]*5, 6, False), 'iron', smooth=True)   # the dome stays shut
        if DOOR[1] < ang < DOOR[0]: continue
        bx, by = CAGE.x + CAGE_R*math.cos(ang), CAGE.y + CAGE_R*math.sin(ang)
        cage.add(sweep([(bx, by, FLOOR + .02), (bx, by, TOP)], [.0085, .0085], 6, False), 'iron', smooth=True)
    for ang in DOOR:   # door posts
        bx, by = CAGE.x + CAGE_R*math.cos(ang), CAGE.y + CAGE_R*math.sin(ang)
        cage.add(sweep([(bx, by, FLOOR + .01), (bx, by, TOP + .01)], [.012, .012], 6, True), 'edge', smooth=True)
    cage.add(lathe([(.035, TOP + .13), (.05, TOP + .145), (.035, TOP + .16)], 10, tuple(CAGE.xy)), 'edge', smooth=True)
    handle = [(CAGE.x + .055*math.cos(a), CAGE.y, TOP + .2 + .055*math.sin(a)) for a in [math.tau*k/14 for k in range(15)]]
    cage.add(sweep(handle, [.011]*15, 6, False), 'edge', smooth=True)
    cage.finish(mat)

    # door: the front arc of bars between two bands, hinged on its left post
    hinge_at = Vector((CAGE.x + CAGE_R*math.cos(DOOR[0]), CAGE.y + CAGE_R*math.sin(DOOR[0]), FLOOR + .03))
    hinge = empty(scene, key, 'DoorPivot', rig, tuple(hinge_at))
    door = Part(scene, key, 'Door', hinge)
    steps = 8
    arc = [DOOR[0] + (DOOR[1]-DOOR[0])*i/steps for i in range(steps+1)]

    def at(a, r=CAGE_R):
        return CAGE.x + r*math.cos(a) - hinge_at.x, CAGE.y + r*math.sin(a) - hinge_at.y
    for z in (.01, TOP - FLOOR - .05):
        door.add(sweep([(*at(a), z) for a in arc], [.011]*len(arc), 6, False), 'edge', smooth=True)
    for a in arc[1::2]:
        door.add(sweep([(*at(a), .01), (*at(a), TOP - FLOOR - .05)], [.0085, .0085], 6, False), 'iron', smooth=True)
    door.box((*at(arc[-2], CAGE_R + .012), .2), (.045, .02, .055), 'brass', .008)
    door.finish(mat)

    # right hand up on the cage ring, left hand down by the keys
    arms = Part(scene, key, 'Arms', rig)
    grip = Vector((CAGE.x - .02, CAGE.y, TOP + .2))
    right = SHOULDERS[1]
    arm(arms, right, right.lerp(grip, .5) + Vector((.04, -.03, -.06)), grip - Vector((.03, 0, .03)), 'collector', 'collector_dark')
    left = SHOULDERS[0]
    arm(arms, left, left + Vector((-.05, .02, -.12)), left + Vector((-.04, .06, -.22)), 'collector', 'collector_dark')
    arms.finish(mat)

    for frame in range(1, 62):
        t = (frame-1)/60
        envelope = min(1, t/.22, (1-t)/.18)
        hinge.rotation_euler.z = math.radians(108)*max(0, envelope)
        hinge.keyframe_insert('rotation_euler', frame=frame)


def make(key, export=True):
    clean(key)
    scene_name = PREFIX+key
    scene = bpy.data.scenes.get(scene_name) or bpy.data.scenes.new(scene_name)
    bpy.context.window.scene = scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1
    scene.render.fps = 30
    scene.frame_start, scene.frame_end = 1, 61
    scene.frame_set(1)
    mat = bpy.data.materials.new(PREFIX+key+"_VertexPalette")
    mat.use_nodes = True
    mat.use_backface_culling = True
    shader = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Roughness'].default_value = .9
    shader.inputs['Metallic'].default_value = 0
    vc = mat.node_tree.nodes.new('ShaderNodeVertexColor')
    vc.layer_name = 'Color'
    mat.node_tree.links.new(vc.outputs['Color'], shader.inputs['Base Color'])
    root = empty(scene, key, "Root")
    rig = empty(scene, key, "Rig", root)
    materials_before = set(bpy.data.materials)
    parts = import_parts(PROJECT / 'assets/models/enemies/art_g/soldier.glb', ('Body', 'Leg1', 'Leg-1'))
    for label, obj in parts.items():
        obj.name = PREFIX+key+"_"+label
        obj.data.name = obj.name+"_Mesh"
        obj.parent = rig if label == 'Body' else root
        obj.data.materials.clear()
        obj.data.materials.append(mat)
        recolor(obj, 'cloth' if key == 'horn_player' else 'collector')
        if key == 'rat_collector' and label == 'Body':
            # broad coat, same feet and head language as the existing soldiers
            for v in obj.data.vertices:
                if v.co.z < .75: v.co.x = CENTRE_X + (v.co.x - CENTRE_X)*1.12
    for material in set(bpy.data.materials)-materials_before:
        if material.users == 0: bpy.data.materials.remove(material)

    (horn_player if key == 'horn_player' else rat_collector)(scene, key, rig, mat)

    for obj in scene.objects:
        if obj.animation_data and obj.animation_data.action:
            obj.animation_data.action.name = obj.name+'_Cast'
    scene.frame_set(1)
    if export:
        OUTPUT.mkdir(parents=True, exist_ok=True)
        bpy.ops.object.select_all(action='DESELECT')
        for obj in scene.objects: obj.select_set(True)
        bpy.context.view_layer.objects.active = root
        bpy.ops.export_scene.gltf(filepath=str(OUTPUT/(key+'.glb')), export_format='GLB',
            use_selection=True, use_active_scene=True, export_yup=True, export_apply=False, export_cameras=False,
            export_lights=False, export_normals=True, export_tangents=False,
            export_texcoords=False, export_vertex_color='ACTIVE', export_materials='EXPORT',
            export_animations=True, export_animation_mode='SCENE', export_anim_scene_split_object=False,
            export_nla_strips_merged_animation_name='Cast', export_frame_range=True)
        bpy.data.libraries.write(str(SOURCE/(key+'.blend')), {scene}, fake_user=True, compress=True)
    scene.frame_set(1)
    return report(scene, key)


def report(scene, key):
    scene.view_layers[0].update()
    meshes = [o for o in scene.objects if o.type == 'MESH']
    corners = [o.matrix_world @ Vector(v) for o in meshes for v in o.bound_box]
    low = [min(p[i] for p in corners) for i in range(3)]
    high = [max(p[i] for p in corners) for i in range(3)]
    for obj in meshes: obj.data.calc_loop_triangles()
    return dict(id=key, bounds=[low, high], objects=len(scene.objects), meshes=len(meshes),
        vertices=sum(len(o.data.vertices) for o in meshes),
        triangles=sum(len(o.data.loop_triangles) for o in meshes), materials=1,
        parts=sorted(o.name.removeprefix(PREFIX+key+'_') for o in scene.objects),
        root_scale=list(scene.objects[PREFIX+key+'_Root'].scale))


def build(keys=('horn_player', 'rat_collector'), export=True):
    reports = [make(key, export) for key in keys]
    if export:
        (SOURCE/'geometry.json').write_text(json.dumps(reports, indent=2), encoding='utf-8')
    print('ELITE_MODELS', json.dumps(reports))


if __name__ == '__main__': build()
