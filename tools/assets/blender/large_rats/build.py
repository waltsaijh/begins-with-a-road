"""Armoured rats (large_rats): the Art G rat wearing overlapping steel plates.

Runs in a live Blender (MCP) or a background process; it works in a temporary scene
and leaves the open file alone:

    import runpy; runpy.run_path(r"<project>/tools/assets/blender/large_rats/build.py", run_name="__main__")

Writes model.blend beside this file and assets/models/enemies/art_g/large_rats.glb,
then rebuild in Godot: build_enemy_art_g.gd -- --only=large_rats.

Detail level matches the Art G enemies: thin scales that follow the rat's back (found
by ray casts against the body) and overlap like a pangolin's. The game uses the "rust"
style: four rusty plates on the middle of the back with dark iron trim and rivets, a
leather girth strap and a small spiked helmet; dress() keeps the other styles tried. Node names, pivots and the rest pose stay those of rats.glb.
"""
import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
ART = HERE.parents[3] / "assets/models/enemies/art_g"


def linear(c):
    return c / 12.92 if c < .04045 else ((c + .055) / 1.055) ** 2.4


def color(hexcode):
    return tuple(linear(int(hexcode[i:i+2], 16)/255) for i in (0, 2, 4)) + (1,)


STEEL, STEEL_LIGHT = color("4F6782"), color("8FA6BC")
BRASS, LINING, STRAP = color("D9A441"), color("232634"), color("5A3A28")
RUST, RUST_LIGHT, IRON = color("7A4A33"), color("A8653D"), color("3C4046")
MAIL, MAIL_DARK, PAD = color("9AA3AD"), color("6D7680"), color("8A5A3A")


class Armour:
    """Faces added to the rat's body mesh, each with a colour and a smooth flag."""

    def __init__(self, bm, layer, domain):
        self.bm, self.layer, self.domain, self.faces = bm, layer, domain, []

    def face(self, verts, tone, smooth=True):
        f = self.bm.faces.new(verts)
        f.smooth = smooth
        for loop in f.loops:
            (loop.vert if self.domain == "POINT" else loop)[self.layer] = tone
        self.faces.append(f)

    def ring_strip(self, rings, tone, closed=False, smooth=True):
        n = len(rings[0])
        for a, b in zip(rings, rings[1:]):
            for i in range(n if closed else n-1):
                j = (i+1) % n
                self.face([a[i], a[j], b[j], b[i]], tone, smooth)

    def ball(self, centre, r, tone, rings=4, sides=8):
        c = Vector(centre)
        top = self.bm.verts.new(c + Vector((0, 0, r)))
        bottom = self.bm.verts.new(c - Vector((0, 0, r)))
        layers = []
        for j in range(1, rings):
            phi = math.pi*j/rings
            layers.append([self.bm.verts.new(c + Vector((math.sin(phi)*math.cos(math.tau*k/sides)*r,
                                                          math.sin(phi)*math.sin(math.tau*k/sides)*r,
                                                          math.cos(phi)*r))) for k in range(sides)])
        for k in range(sides):
            m = (k+1) % sides
            self.face([top, layers[0][k], layers[0][m]][::-1], tone)
            self.face([bottom, layers[-1][m], layers[-1][k]][::-1], tone)
        self.ring_strip(layers, tone, closed=True)

    def surface(self, y, angle, lift):
        """Point on the rat's back at section y: cast from the body's axis outward at
        `angle` (0 = straight up, +/- towards the flanks), then lifted off the fur."""
        cz = self.axis(y)
        direction = Vector((math.sin(angle), 0, math.cos(angle)))
        hit = self.bvh.ray_cast(Vector((0, y, cz)) + direction*.3, -direction)
        point = hit[0] if hit[0] is not None else Vector((0, y, cz)) + direction*.08
        return point + direction*lift

    def axis(self, y):
        top = self.bvh.ray_cast(Vector((0, y, .6)), Vector((0, 0, -1)))[0]
        bottom = self.bvh.ray_cast(Vector((0, y, -.3)), Vector((0, 0, 1)))[0]
        return (top.z + bottom.z)/2 if top and bottom else .14

    def plate(self, y, length, reach=78, steps=13, steel=STEEL, ridge_tone=STEEL_LIGHT, trim=BRASS):
        """One scale of the back armour, following the body like a pangolin's: a thin
        steel shell over the back and upper flanks, its rear edge lifted a little so it
        overlaps the next plate, trimmed in brass along that edge with two rivets."""
        arc = [math.radians(-reach + 2*reach*i/(steps-1)) for i in range(steps)]
        ys = (y, y - length*.5, y - length)
        lifts = (.006, .011, .018)                     # rises towards the rear edge
        outer = [[self.bm.verts.new(self.surface(yy, a, lift + .008)) for a in arc] for yy, lift in zip(ys, lifts)]
        inner = [[self.bm.verts.new(self.surface(yy, a, lift)) for a in arc] for yy, lift in zip(ys[::2], lifts[::2])]
        self.ring_strip(outer, steel)
        self.ring_strip(inner[::-1], LINING, smooth=False)
        self.ring_strip([inner[0], outer[0]], steel, smooth=False)       # front edge, under the plate ahead
        self.ring_strip([outer[-1], inner[1]], LINING, smooth=False)     # rear edge
        for i, flip in ((0, False), (-1, True)):                         # lower edges on the flanks
            side = [outer[0][i], outer[1][i], outer[2][i], inner[1][i], inner[0][i]]
            self.face(side[::-1] if flip else side, LINING, False)
        # brass band along the rear edge, a ridge down the spine and two rivets
        band = [[self.bm.verts.new(self.surface(ys[2] + dy, a, lifts[2] + .012)) for a in arc[1:-1]] for dy in (.012, 0)]
        self.ring_strip(band, trim)
        ridge = [[self.bm.verts.new(self.surface(yy, a, lift + .016)) for a in (-.08, 0, .08)] for yy, lift in zip(ys, lifts)]
        self.ring_strip(ridge, ridge_tone)
        for a in (arc[3], arc[-4]):
            self.ball(self.surface(ys[1], a, lifts[1] + .012), .006, trim, 3, 6)

    def shell(self, y0, y1, a0, a1, rows, cols, lift, tone, thick=.008):
        """A curved piece lying on the body between sections y0 (front) and y1 and the
        angles a0..a1 (degrees): outer skin coloured by tone(row, col), lining, edges."""
        ys = [y0 + (y1-y0)*i/rows for i in range(rows+1)]
        angs = [math.radians(a0 + (a1-a0)*j/cols) for j in range(cols+1)]
        outer = [[self.bm.verts.new(self.surface(y, a, lift + thick)) for a in angs] for y in ys]
        inner = [[self.bm.verts.new(self.surface(y, a, lift)) for a in angs] for y in ys]
        for i in range(rows):
            for j in range(cols):
                self.face([outer[i][j], outer[i][j+1], outer[i+1][j+1], outer[i+1][j]], tone(i, j))
                self.face([inner[i+1][j], inner[i+1][j+1], inner[i][j+1], inner[i][j]], LINING, False)
        self.ring_strip([inner[0], outer[0]], LINING, smooth=False)
        self.ring_strip([outer[-1], inner[-1]], LINING, smooth=False)
        for j, flip in ((0, True), (-1, False)):
            a = [row[j] for row in outer]
            b = [row[j] for row in inner]
            self.ring_strip([b, a] if flip else [a, b], LINING, smooth=False)

    def band(self, y, a0, a1, lift, tone, width=.012, steps=10):
        """A trim strip lying across the back at section y."""
        angs = [math.radians(a0 + (a1-a0)*j/steps) for j in range(steps+1)]
        self.ring_strip([[self.bm.verts.new(self.surface(y + dy, a, lift)) for a in angs] for dy in (width/2, -width/2)], tone)

    def seam(self, a, y0, y1, lift, tone, width=.014, steps=8):
        """A trim strip running along the body at angle a (degrees)."""
        ys = [y0 + (y1-y0)*i/steps for i in range(steps+1)]
        half = math.radians(width*4)
        self.ring_strip([[self.bm.verts.new(self.surface(y, math.radians(a) + d, lift)) for y in ys] for d in (-half, half)], tone)

    def strap(self, y):
        """A leather girth strap hugging the body all the way round."""
        rings = [[self.bm.verts.new(self.surface(y + dy, math.tau*k/16, .006)) for k in range(16)] for dy in (-.01, .01)]
        self.ring_strip(rings, STRAP, closed=True)

    def helmet(self, at, rx, ry, rz, steel=STEEL, trim=BRASS):
        """Small round cap with a brass rim and spike, over the rat's head."""
        c = Vector(at)
        layers = []
        for j in range(0, 4):
            phi = math.pi/2*j/4
            layers.append([self.bm.verts.new(c + Vector((math.cos(math.tau*k/12)*rx*math.cos(phi),
                                                          math.sin(math.tau*k/12)*ry*math.cos(phi),
                                                          rz*math.sin(phi)))) for k in range(12)])
        top = self.bm.verts.new(c + Vector((0, 0, rz)))
        self.ring_strip(layers, steel, closed=True)
        for k in range(12):
            self.face([layers[-1][k], layers[-1][(k+1) % 12], top], steel)
        rim = [[self.bm.verts.new(c + Vector((math.cos(math.tau*k/12)*(rx+.006), math.sin(math.tau*k/12)*(ry+.006), dz)))
                for k in range(12)] for dz in (-.006, .008)]
        self.ring_strip(rim, trim, closed=True)
        base = [self.bm.verts.new(c + Vector((math.cos(math.tau*k/6)*.012, math.sin(math.tau*k/6)*.012, rz - .004))) for k in range(6)]
        tip = self.bm.verts.new(c + Vector((0, -.006, rz + .045)))
        for k in range(6):
            self.face([base[k], base[(k+1) % 6], tip], trim, False)


def dress(armour, variant):
    """The armour styles tried for the large rats; GAME is the one exported for the game."""
    if variant == "scales":           # pangolin-like steel scales over back and flanks
        armour.strap(-.09)
        armour.strap(.02)
        for y in (-.15, -.1, -.05, .0, .05, .1):    # tail end first: each rear edge overlaps the plate behind
            armour.plate(y, .062, reach=82 if y < .07 else 70)
        armour.helmet((0, .16, .215), .05, .054, .042)   # sits behind the eyes
    elif variant == "rust":           # fewer, rusty scales on the middle of the back only
        armour.strap(-.06)
        for y in (-.09, -.035, .02, .075):
            armour.plate(y, .065, reach=68, steel=RUST, ridge_tone=RUST_LIGHT, trim=IRON)
        armour.helmet((0, .16, .215), .05, .054, .042, steel=RUST, trim=IRON)
    elif variant == "saddle":         # leather harness, a saddle plate and two shoulder guards
        armour.strap(-.07)
        armour.strap(.035)
        armour.shell(.06, -.115, -62, 62, 4, 8, .004, lambda i, j: PAD, .006)        # saddle pad
        armour.shell(.045, -.1, -50, 50, 4, 8, .012, lambda i, j: STEEL, .009)       # saddle plate
        for y in (.045, -.1):
            armour.band(y, -50, 50, .023, BRASS)
        armour.seam(0, .045, -.1, .023, STEEL_LIGHT)
        for a in (-38, -14, 14, 38):
            armour.ball(armour.surface(-.03, math.radians(a), .024), .006, BRASS, 3, 6)
        for a0, a1 in ((38, 88), (-88, -38)):                                         # shoulder guards
            armour.shell(.115, .06, a0, a1, 2, 4, .006, lambda i, j: STEEL, .008)
            armour.band(.06, a0, a1, .016, BRASS, .008, 4)
        armour.helmet((0, .16, .215), .05, .054, .042)
    elif variant == "mail":           # a short mail coat with a brass hem and spine
        armour.shell(.105, -.165, -92, 92, 24, 16, .006,
                     lambda i, j: MAIL if (i + j) % 2 == 0 else MAIL_DARK, .007)
        armour.band(.105, -92, 92, .015, BRASS, .014, 16)
        armour.seam(0, .1, -.16, .015, BRASS)
        for a in (-92, 92):
            armour.seam(a, .1, -.16, .015, BRASS)
        armour.helmet((0, .16, .215), .05, .054, .042)
    else:
        raise ValueError(variant)


VARIANTS = ("scales", "rust", "saddle", "mail")
GAME = "rust"    # chosen 2026-12-14: fewer, rusty scales on the middle of the back


def build(export=True, keep=False, variant=GAME):
    """keep=True leaves the scene open (for a look in the viewport) and skips the files.
    `variant` picks an armour style (see dress()); only GAME is exported to the game."""
    window = bpy.context.window if bpy.context.window else None
    original = window.scene if window else bpy.context.scene
    scene = bpy.data.scenes.new("BWAR_LargeRats" + ("" if variant == GAME else "_" + variant))
    try:
        if window: window.scene = scene
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(ART / "rats.glb"))
        imported = set(bpy.data.objects) - before
        for obj in imported:   # node names drive the gait in build_enemy_art_g.gd
            obj.name = obj.name.split(".")[0]
            assert not export or "." not in obj.name, "Another object already uses the name " + obj.name
        body = next(o for o in imported if o.type == 'MESH' and o.name.split(".")[0] == "Body")
        mesh = body.data
        attr = mesh.color_attributes.active_color
        bm = bmesh.new()
        bm.from_mesh(mesh)
        domain = bm.verts if attr.domain == "POINT" else bm.loops
        layer = (domain.layers.float_color if attr.data_type == "FLOAT_COLOR" else domain.layers.color)[attr.name]
        armour = Armour(bm, layer, attr.domain)
        armour.bvh = BVHTree.FromBMesh(bm)
        dress(armour, variant)
        bmesh.ops.recalc_face_normals(bm, faces=armour.faces)
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        mesh.set_sharp_from_angle(angle=math.radians(48))
        bpy.context.view_layer.update()
        for obj in imported:
            if obj.type == 'MESH': obj.data.calc_loop_triangles()
        print("LARGE_RATS", sum(len(o.data.loop_triangles) for o in scene.objects if o.type == 'MESH'), "triangles")
        if not export or variant != GAME: return
        bpy.data.libraries.write(str(HERE / "model.blend"), {scene}, fake_user=True, compress=True)
        bpy.ops.object.select_all(action='DESELECT')
        for obj in scene.objects: obj.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(ART / "large_rats.glb"), export_format="GLB", use_selection=True,
                                  use_active_scene=True, export_yup=True, export_animations=False,
                                  export_vertex_color="ACTIVE", export_active_vertex_color_when_no_material=True)
    finally:
        if keep: return
        if window: window.scene = original
        for obj in list(scene.objects):
            data = obj.data
            bpy.data.objects.remove(obj, do_unlink=True)
            if data is not None and data.users == 0 and isinstance(data, bpy.types.Mesh): bpy.data.meshes.remove(data)
        bpy.data.scenes.remove(scene)


if __name__ == "__main__":
    build()
