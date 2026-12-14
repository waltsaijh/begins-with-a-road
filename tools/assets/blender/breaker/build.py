from pathlib import Path
from math import sin, cos, tau, radians
import bpy
import bmesh
from mathutils import Vector as V

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[3] / "assets/models/enemies/elite/breaker.glb"
skin, shade, light = "E79C68", "C87551", "FCB77A"
hair, locks, dark = "532A21", "793F28", "301D20"
hide, boot, fur = "75422D", "46272A", "E9C08A"
iron, silver, gold = "455064", "ACC3CE", "F4AB42"
red, crimson = "DE382B", "93232A"


class Part:
    def __init__(self, name, pivot=(0, 0, 0)):
        self.name, self.pivot = name, V(pivot)
        self.vertices, self.faces, self.colors = [], [], []

    def loft(self, color, rings):
        n = len(rings[0])
        start = len(self.vertices)
        for ring in rings:
            self.vertices.extend(V(p)-self.pivot for p in ring)
        self.faces.append(list(range(start, start+n)))
        for j in range(len(rings)-1):
            for i in range(n):
                a = start+j*n+i
                b = start+j*n+(i+1)%n
                self.faces.append((a, b, b+n, a+n))
        self.faces.append(list(range(len(self.vertices)-n, len(self.vertices))))
        self.colors.extend([color]*(len(self.faces)-len(self.colors)))

    def stack(self, color, rows, n=8):
        n = max(12, n*2)   # rounder sections, shaded smooth (see finish)
        angles = [tau*(i+.5)/n for i in range(n)]
        self.loft(color, [[(x+rx*cos(a), y+ry*sin(a), z) for a in angles]
                          for x,y,z,rx,ry in rows])

    def bulk(self, color, x,y,z,w,d,h, n=8):
        self.stack(color, [(x,y,z+t*h,w*r,d*r) for t,r in
                            [(-1,.42),(-.8,.78),(-.45,.97),(0,1),(.45,.97),(.8,.8),(1,.47)]], n)

    def rod(self, color, a,b,r, end=None, n=8):
        n = max(10, n*2)
        axis = (V(b)-V(a)).normalized()
        u = axis.cross(V((0,1,0)) if abs(axis.y)<.9 else V((1,0,0))).normalized()
        v = axis.cross(u)
        self.loft(color, [[V(p)+radius*(u*cos(tau*i/n)+v*sin(tau*i/n)) for i in range(n)]
                          for p,radius in [(a,r),(b,end if end is not None else r)]])

    def plate(self, color, points, y, depth):
        self.loft(color, [[(x,t,z) for x,z in points] for t in (y-depth,y)])

    def finish(self, scene):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.vertices, [], self.faces)
        attr = mesh.color_attributes.new(name="Color", type='BYTE_COLOR', domain='CORNER')
        for poly, color in zip(mesh.polygons, self.colors):
            rgb = tuple(i/255 for i in bytes.fromhex(color))
            for i in poly.loop_indices:
                attr.data[i].color_srgb = (*rgb,1)
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        # Smooth like the Art G enemies; caps, blade bevels and plates keep hard edges.
        for poly in mesh.polygons: poly.use_smooth = True
        mesh.set_sharp_from_angle(angle=radians(46))
        obj = bpy.data.objects.new(self.name, mesh)
        scene.collection.objects.link(obj)
        obj.location = self.pivot


def body():
    p = Part("Body")
    p.stack(shade, [(0,0,.39,.195,.145),(0,0,.58,.222,.16),
                   (0,0,.75,.344,.207),(0,0,.848,.325,.19),(0,0,.936,.133,.12)])
    p.bulk(boot,0,0,.385,.238,.174,.103)
    p.stack(hide, [(0,0,.416,.249,.193),(0,0,.51,.228,.18)])
    p.plate(gold,[(-.074,.425),(.074,.425),(.074,.505),(-.074,.505)],.193,.048)
    p.plate(boot,[(-.04,.443),(.04,.443),(.04,.486),(-.04,.486)],.199,.02)
    p.plate(crimson,[(-.114,.424),(.109,.424),(.084,.235),(-.032,.19),(-.1,.24)],.19,.065)
    p.plate(red,[(-.068,.424),(.045,.424),(.027,.246),(-.045,.21)],.202,.034)
    p.bulk(hair,0,-.056,1.035,.233,.205,.214)
    p.bulk(skin,0,.055,1.033,.192,.178,.169)
    p.stack(hair,[(0,.165,.808,.077,.07),(0,.15,.887,.153,.124),
                  (0,.104,.99,.185,.133)])
    p.bulk(locks,0,.233,.89,.077,.055,.077,6)
    for s in (-1,1):
        p.bulk(skin,.142*s,.14,.757,.155,.117,.103)
        p.bulk(skin,.079*s,.145,.604,.081,.052,.056,6)
        p.bulk(locks,.158*s,-.102,.956,.103,.127,.183,7)
        p.rod(hair,(.157*s,.098,1.126),(.193*s,.182,.853),.059,.043,6)
        p.rod(gold,(.193*s,.182,.87),(.196*s,.187,.825),.046,.042,6)
        p.rod(locks,(.196*s,.187,.825),(.21*s,.2,.759),.042,.014,6)
        p.rod(locks,(.014*s,.116,1.195),(.194*s,.085,1.116),.06,.077,6)
        p.rod(hair,(.022*s,.154,1.171),(.19*s,.127,1.106),.039,.055,6)
        p.plate(dark,[(s*x,z) for x,z in [(.018,1.056),(.143,1.098),(.124,1.038),(.048,1.026)]],.226,.077)
        p.plate("FFE5A5",[(s*x,z) for x,z in [(.045,1.05),(.112,1.066),(.1,1.04),(.061,1.034)]],.23,.015)
        p.rod(locks,(0,.239,.975),(.115*s,.218,.934),.031,.018,6)
    p.bulk(light,0,.226,1.005,.044,.047,.042,5)
    p.rod(hair,(0,-.183,1.142),(0,-.253,.858),.112,.079)
    p.rod(gold,(0,-.25,.897),(0,-.261,.849),.087,.083)
    p.rod(locks,(0,-.261,.849),(0,-.263,.711),.081,.027,6)
    # leather baldric across the chest with iron studs
    start, end = V((-.215,.2,.83)), V((.2,.215,.47))
    p.rod(hide,start,end,.03)
    for t in (.18,.39,.6,.81):
        a = start.lerp(end,t)
        p.bulk(silver,a.x,a.y+.03,a.z,.019,.012,.019,5)
    # studs along the belt, and a fur pelt over the free shoulder
    for x in (-.15,-.075,.075,.15):
        p.bulk(silver,x,.205,.463,.017,.012,.017,5)
    p.bulk(fur,-.245,-.01,.85,.2,.21,.085,9)
    for dx,dy in ((-.33,.1),(-.33,-.12),(-.18,.15),(-.2,-.17)):
        p.rod(fur,(dx,dy,.86),(dx*1.08,dy*1.2,.76),.04,.012,5)
    return p


def axe(p, grip):
    up = V((.26,.21,1)).normalized()
    across = V((1,-.36,-.1844)).normalized()
    normal = up.cross(across)
    def point(t):
        return grip+up*t
    p.rod(hide,point(-.31),point(.612),.036)
    for t in (-.302,.132,.373,.566):
        p.rod(gold if t==.132 else iron,point(t),point(t+.044),.051)
    p.rod(iron,point(.386),point(.58),.08)
    p.rod(gold,point(.48)+normal*.066,point(.48)+normal*.089,.043,.03,6)
    for s,w,h in ((1,.32,.266),(-1,.221,.175)):
        # Flared crescent with a contrasting cutting edge on both faces.
        # Each column describes the blade at the root, waist, bevel and rim.
        columns = [(.04,.04,.32,.05), (.44,.48,.46,.045),
                   (.72,.99,.94,.039), (.86,1.17,1,.009)]
        rings = []
        for tip,mid,height,depth in columns:
            arc = [(tip+(mid-tip)*(1-z*z),z) for z in (-1,-.55,0,.55,1)]
            rings.append([point(.48+h*z*height)+across*s*w*x+normal*d
                          for path,d in ((arc,-depth),(reversed(arc),depth)) for x,z in path])
        for i,color in enumerate((iron,"748599","D5E3E8")):
            p.loft(color,rings[i:i+2])


def limbs(s):
    x = s*.123
    leg = Part("Leg"+str(-s),(x,0,.347))
    leg.bulk("633A31",x,0,.302,.126,.142,.149)
    leg.stack(boot,[(x,.044,0,.126,.162),(x,.044,.083,.128,.161),
                    (x,0,.132,.104,.117),(x,0,.23,.112,.126)])
    leg.bulk(fur,x,0,.206,.135,.15,.048)
    shoulder = V((.309*s,0,.797))
    elbow = V((.412*s,.034,.604))
    grip = V((.451*s,.313,.652) if s>0 else (-.419,.211,.443))
    arm = Part("Arm"+str(-s),shoulder)
    arm.bulk(skin,*shoulder,.164,.174,.159)
    arm.rod(skin,shoulder,elbow,.131,.112)
    arm.bulk(skin,.384*s,.051,.69,.13,.133,.128)
    arm.rod(skin,elbow,grip,.11,.086)
    def at(t):
        return elbow.lerp(grip,t)
    arm.rod(hide,at(.08),at(.808),.126,.101)
    for t,r in ((.095,.136),(.68,.118)):
        arm.rod(iron,at(t),at(t+.156),r)
        arm.rod(silver,at(t),at(t+.061),r+.003)
    arm.bulk(skin,*grip,.104,.097,.102)
    arm.bulk(light,grip.x-s*.066,grip.y+.038,grip.z+.045,.049,.055,.05,6)
    if s>0:
        axe(arm,grip)
    return leg,arm


def build(export=True, keep=False):
    """keep=True leaves the scene open (for a look in the viewport)."""
    window = bpy.context.window
    original = window.scene
    scene = bpy.data.scenes.new("BWAR_Breaker")
    try:
        window.scene = scene
        for part in (body(), *limbs(-1), *limbs(1)):
            part.finish(scene)
        bpy.context.view_layer.update()
        if not export: return
        bpy.data.libraries.write(str(HERE/"model.blend"),{scene},fake_user=True,compress=True)
        bpy.ops.export_scene.gltf(filepath=str(OUT),export_format='GLB',use_active_scene=True,
            export_yup=True,export_animations=False,export_vertex_color='ACTIVE',
            export_active_vertex_color_when_no_material=True)
        print(OUT, sum(len(o.data.loop_triangles) for o in scene.objects), "triangles")
    finally:
        if keep: return
        window.scene = original
        for obj in list(scene.objects):
            mesh = obj.data
            bpy.data.objects.remove(obj,do_unlink=True)
            if not mesh.users:
                bpy.data.meshes.remove(mesh)
        bpy.data.scenes.remove(scene)


if __name__ == "__main__":
    build()
