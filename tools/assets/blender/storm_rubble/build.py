"""Build the Storm event's loose rockfall in an isolated Blender scene."""
import math
from pathlib import Path
import random

import bpy
import bmesh
from mathutils import Vector

source = Path(__file__).resolve().parent
root = source.parents[3]
rng = random.Random(326)
vertices, faces, colors = [], [], []


def fragment(x, y, length, width, height, yaw, sides, tone):
    points = []
    angles = [(i + rng.uniform(-.17, .17)) * math.tau / sides for i in range(sides)]
    for level, radius in [(0, .80), (.38, 1), (1, .61)]:
        for angle in angles:
            r = radius * rng.uniform(.82, 1.1)
            u = length * (r * math.cos(angle) + .18 * level)
            v = width * r * math.sin(angle)
            z = height * level * (.87 + .21 * math.cos(angle + .4))
            points.append(Vector((x + u*math.cos(yaw)-v*math.sin(yaw),
                                  y + u*math.sin(yaw)+v*math.cos(yaw), z)))
    bm = bmesh.new()
    cloud = [bm.verts.new(p) for p in points]
    bmesh.ops.convex_hull(bm,input=cloud)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.verts.index_update()
    hull = [tuple(v.index for v in face.verts) for face in bm.faces]
    bm.free()
    center = sum(points, Vector()) / len(points)
    start = len(vertices)
    vertices.extend(points)
    for a,b,c in hull:
        if (points[b]-points[a]).cross(points[c]-points[a]).dot(points[a]-center) < 0:
            b,c = c,b
        faces.append((start+a,start+b,start+c))
        colors.append(tone)


# A tall broken block and two lower slabs leave open channels between masses.
fragment(-.085,.09,.242,.176,.38,.42,6,0)
fragment(.193,-.008,.195,.129,.205,1.02,5,1)
fragment(-.125,-.19,.177,.105,.135,-.31,5,2)
for i,(x,y,s) in enumerate([
        (-.33,.20,.075),(-.32,-.07,.059),(.13,.25,.075),(.26,.20,.037),
        (.32,-.17,.052),(.19,-.27,.064),(.11,-.35,.027),(-.03,-.34,.040),
        (-.24,-.31,.040),(-.36,-.21,.035),(-.24,.34,.033),(.04,.34,.044)]):
    fragment(x,y,s,s*rng.uniform(.45,.78),s*rng.uniform(.42,.85),rng.uniform(-3,3),5,i%3)

win = bpy.context.window
previous = win.scene
scene = bpy.data.scenes.new("Storm rubble")
mesh = bpy.data.meshes.new("Fractured slate")
obj = bpy.data.objects.new("Storm rubble",mesh)
materials = []
try:
    win.scene = scene
    scene.collection.objects.link(obj)
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    for name,rgb in [('Slate',(.19,.205,.20)),('Weathered stone',(.26,.265,.24)),('Split stone',(.31,.315,.295))]:
        mat = bpy.data.materials.new(name)
        materials.append(mat)
        mat.diffuse_color = (*rgb,1)
        mat.use_nodes = True
        bsdf = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        bsdf.inputs['Base Color'].default_value = (*rgb,1)
        bsdf.inputs['Roughness'].default_value = .95
        mesh.materials.append(mat)
    for face,tone in zip(mesh.polygons,colors): face.material_index = tone
    assert all(max(abs(v.x),abs(v.y)) < .5 and v.z >= 0 for v in vertices)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=str(root/'assets/models/events/storm_rubble.glb'),
                              use_selection=True,use_active_scene=True,export_format='GLB')
    bpy.data.libraries.write(str(source/'model.blend'),{scene},fake_user=True,compress=True)
    print('Storm rubble:',len(faces),'triangles')
finally:
    win.scene = previous
    bpy.data.objects.remove(obj,do_unlink=True)
    bpy.data.meshes.remove(mesh)
    for mat in materials: bpy.data.materials.remove(mat)
    bpy.data.scenes.remove(scene)
