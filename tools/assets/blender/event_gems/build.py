"""Run in Blender via runpy.run_path; exports two event-card props."""
from pathlib import Path
from math import sin, cos, tau, pi
import bpy

SOURCE = Path(__file__).resolve().parent
ROOT = SOURCE.parents[3]
DEST = ROOT / 'assets/models/events'
DEST.mkdir(parents=True, exist_ok=True)

def ring(n, radius, z, phase=0, dx=0, dy=0):
    return [(dx + radius*cos(phase+i*tau/n), dy + radius*sin(phase+i*tau/n), z) for i in range(n)]

def build(name):
    verts, faces, indices = [], [], []
    def face(points, color):
        faces.append(points)
        indices.append(color)
    def loft(rings, bands, cap=0, cut=False):
        n = len(rings[0])
        start = len(verts)
        for row in rings:
            verts.extend(row)
        face(tuple(reversed(range(start,start+n))), bands[0])
        for k, color in enumerate(bands):
            for i in range(n):
                a = start+k*n+i
                b = start+k*n+(i+1)%n
                if cut and k == len(bands)-1:
                    face((a,b,b+n),color)
                    face((a,b+n,a+n),cap)
                else:
                    face((a,b,b+n,a+n),color)
        end = start+(len(rings)-1)*n
        face(tuple(range(end,end+n)),cap)
    if name == 'large_gem':
        palette = [('Deep jade',(.035,.27,.30)),('Tourmaline',(.08,.49,.48)),('Aqua crown',(.28,.75,.66)),
                   ('Gunmetal',(.12,.16,.19)),('Brushed pewter',(.31,.38,.39)),('Brass collars',(.56,.34,.14))]
        def crown(r,z,phase=0): return ring(8,r,z,phase,.5,-.5)
        loft([crown(.08,.28),crown(.65,.94),crown(.63,1.02),crown(.34,1.38,pi/8)], [0,1,1],2,True)
        loft([crown(.48,0),crown(.56,.06),crown(.56,.13),crown(.46,.19)], [3,3,4],4)
        for i in range(4):
            angle = pi/4+i*pi/2
            def section(distance,width,depth,z):
                return [(.5+(distance+v)*cos(angle)-u*sin(angle),-.5+(distance+v)*sin(angle)+u*cos(angle),z)
                        for v,u in [(-depth,-width),(depth,-width),(depth,width),(-depth,width)]]
            loft([section(.55,.13,.20,0),section(.55,.13,.20,.12),section(.46,.10,.10,.24),
                  section(.59,.085,.07,.77),section(.59,.085,.07,.84),section(.56,.065,.07,.94)],
                  [3,4,3,5,4],5)
    else:
        palette = [('Violet shadow',(.17,.15,.34)),('Iolite',(.32,.32,.62)),('Lilac fracture',(.59,.58,.86))]
        for x,y,r,h,lx,ly,p in [(-.13,.10,.21,.79,-.055,.04,.25),(.19,.01,.16,.50,.07,.045,.58),(-.035,-.23,.12,.29,-.04,-.05,.94)]:
            foot = ring(5,r*.84,0,p,x,y)
            shoulder = ring(5,r,h*.65,p,x+lx*.65,y+ly*.65)
            top = ring(5,r*.30,h,p+.24,x+lx,y+ly)
            top = [(a,b,c+(a-x-lx)*.6) for a,b,c in top]
            loft([foot,shoulder,top],[1,0],2,True)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    for label,rgb in palette:
        m = bpy.data.materials.new(label)
        m.diffuse_color = (*rgb,1)
        m.use_nodes = True
        shader = next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
        shader.inputs['Base Color'].default_value = (*rgb,1)
        shader.inputs['Roughness'].default_value = .48
        mesh.materials.append(m)
    for poly, idx in zip(mesh.polygons,indices): poly.material_index = idx
    mesh.calc_loop_triangles()
    print(name,len(mesh.loop_triangles),'triangles')
    return obj

window = bpy.context.window
original = window.scene
scene = bpy.data.scenes.new('Event gem models')
try:
    window.scene = scene
    props = [build(name) for name in ('large_gem','small_gem')]
    for obj in props:
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.export_scene.gltf(filepath=str(DEST/(obj.name+'.glb')),export_format='GLB',use_selection=True,use_active_scene=True)
        obj.select_set(False)
    # Arrange source models apart only after exporting their gameplay anchors.
    props[1].location.x = 2
    bpy.data.libraries.write(str(SOURCE/'model.blend'),{scene},fake_user=True)
finally:
    window.scene = original
    for obj in list(scene.objects):
        mesh = obj.data
        mats = list(mesh.materials)
        bpy.data.objects.remove(obj,do_unlink=True)
        bpy.data.meshes.remove(mesh)
        for mat in mats:
            if mat.users == 0: bpy.data.materials.remove(mat)
    bpy.data.scenes.remove(scene)
