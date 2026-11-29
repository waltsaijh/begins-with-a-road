"""Run inside Blender through MCP. Reuses the current Art G soldier's body/boots.

Only BWAR_ELITE_* datablocks belong to this builder. Existing scenes stay intact.
The Cast timeline documents the same rigid gestures sampled by Godot's wrapper.
"""
from pathlib import Path
import math
import sys
import json
import bpy
from mathutils import Vector

SOURCE = Path(__file__).resolve().parent
PROJECT = SOURCE.parents[3]
OUTPUT = PROJECT / "assets/models/enemies/elite"
PREFIX = "BWAR_ELITE_"
sys.path.insert(0, str(SOURCE.parent / "art_slice_g"))
import style as geo


def linear(c):
    return c / 12.92 if c < .04045 else ((c + .055) / 1.055) ** 2.4


def color(hexcode):
    return tuple(linear(int(hexcode[i:i+2], 16)/255) for i in (0, 2, 4)) + (1,)


PALETTE = {k: color(v) for k, v in dict(
    brass="B99346", rim="D5BC74", inside="6F592F", leather="674B36",
    cloth="778763", glove="735039", iron="525D68", edge="858F91",
    collector="786079", boot="494546", straw="9D8662").items()}


def empty(scene, key, label, parent=None, at=(0, 0, 0)):
    obj = bpy.data.objects.new(PREFIX+key+"_"+label, None)
    scene.collection.objects.link(obj)
    obj.parent, obj.location = parent, at
    return obj


class Part:
    def __init__(self, scene, key, label, parent, at=(0, 0, 0)):
        self.scene, self.name, self.parent, self.at = scene, PREFIX+key+"_"+label, parent, at
        self.verts, self.faces, self.colors = [], [], []

    def add(self, shape, tone, at=(0, 0, 0)):
        verts, faces = shape
        offset = len(self.verts)
        self.verts.extend(tuple(Vector(v)+Vector(at)) for v in verts)
        self.faces.extend(tuple(i+offset for i in face) for face in faces)
        self.colors.extend([PALETTE[tone]]*len(faces))

    def box(self, at, size, tone, bevel=.006):
        self.add(geo.box(*size, bevel), tone, at)

    def beam(self, start, end, width, tone):
        self.add(geo.beam(start, end, width), tone)

    def finish(self, material):
        mesh = bpy.data.meshes.new(self.name+"_Mesh")
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        colors = mesh.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
        for face, tint in zip(mesh.polygons, self.colors):
            for index in face.loop_indices: colors.data[index].color = tint
        mesh.materials.append(material)
        obj = bpy.data.objects.new(self.name, mesh)
        self.scene.collection.objects.link(obj)
        obj.parent, obj.location = self.parent, self.at
        return obj


def tube(rings, sides=12):
    """Open bell with real inside, lip thickness, and a sealed mouthpiece end."""
    verts = []
    for y, z, outer, inner in rings:
        for radius in (outer, inner):
            for i in range(sides):
                a = math.tau*i/sides
                verts.append((math.cos(a)*radius, y, z+math.sin(a)*radius))
    faces = []
    for j in range(len(rings)-1):
        for i in range(sides):
            n = (i+1) % sides
            a, b = j*sides*2, (j+1)*sides*2
            faces.append((a+i, b+i, b+n, a+n))
            faces.append((a+sides+n, b+sides+n, b+sides+i, a+sides+i))
    for j in (0, len(rings)-1):
        a = j*sides*2
        for i in range(sides):
            n = (i+1) % sides
            face = (a+i, a+n, a+sides+n, a+sides+i)
            faces.append(face if j else tuple(reversed(face)))
    return verts, [tuple(reversed(face)) for face in faces]


def clean(key):
    prefix = PREFIX+key+"_"
    for obj in list(bpy.data.objects):
        if obj.name.startswith(prefix): bpy.data.objects.remove(obj, do_unlink=True)
    for group in (bpy.data.meshes, bpy.data.materials, bpy.data.actions):
        for data in list(group):
            if data.name.startswith(prefix) and data.users == 0: group.remove(data)


def make(key):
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
    before = set(bpy.data.objects)
    materials_before = set(bpy.data.materials)
    bpy.ops.import_scene.gltf(filepath=str(PROJECT / 'assets/models/enemies/art_g/soldier.glb'))
    imported = set(bpy.data.objects)-before
    for obj in imported:
        label = obj.name.split('.')[0]
        if label not in ('Body', 'Leg1', 'Leg-1'):
            mesh = obj.data if obj.type == 'MESH' else None
            bpy.data.objects.remove(obj, do_unlink=True)
            if mesh is not None and mesh.users == 0: bpy.data.meshes.remove(mesh)
            continue
        obj.name = PREFIX+key+"_"+label
        obj.data.name = obj.name+"_Mesh"
        obj.parent = rig if label == 'Body' else root
        obj.data.materials.clear()
        obj.data.materials.append(mat)
        colors = obj.data.color_attributes.active_color
        for datum in colors.data:
            r, g, b, a = datum.color_srgb
            # Retain face/steel/boots; replace only pale linen with the new livery.
            if min(r, g, b) > .5 and max(r, g, b)-min(r, g, b) < .24 and r >= b:
                datum.color = PALETTE['cloth' if key == 'horn_player' else 'collector']
        if key == 'rat_collector':
            # Broad coat, same feet and head language as the existing soldiers.
            for v in obj.data.vertices:
                if label == 'Body' and v.co.z < .75: v.co.x *= 1.15

    for material in set(bpy.data.materials)-materials_before:
        if material.users == 0: bpy.data.materials.remove(material)

    if key == 'horn_player':
        assembly = empty(scene, key, 'HornPivot', rig, (0, .13, .88))
        horn = Part(scene, key, 'Horn', assembly)
        horn.add(tube([(0, 0, .025, .014), (.13, -.035, .04, .025),
                       (.32, 0, .065, .048), (.48, .045, .115, .095),
                       (.62, .09, .225, .201)]), 'brass')
        horn.add(tube([(.61, .087, .23, .2), (.64, .095, .23, .2)]), 'rim')
        bell = horn.finish(mat)
        arms = Part(scene, key, 'Arms', rig)
        for side in (-1, 1):
            arms.beam((side*.18, 0, .69), (side*.24, .12, .56), .13, 'cloth')
            arms.beam((side*.24, .12, .56), (side*.075, .35, .84), .095, 'glove')
            arms.box((side*.075, .35, .84), (.11, .11, .12), 'glove', .018)
        arms.finish(mat)
        for frame in range(1, 62):
            t = (frame-1)/60
            envelope = min(1, t/.22, (1-t)/.2)
            assembly.rotation_euler.x = math.radians(-18+24*envelope)
            beat = math.sin(t*math.tau*4)*envelope
            bell.scale = (1-.018*beat, 1+.065*beat, 1-.018*beat)
            assembly.keyframe_insert('rotation_euler', frame=frame)
            bell.keyframe_insert('scale', frame=frame)
    else:
        arms = Part(scene, key, 'Arms', rig)
        arms.beam((.18, 0, .70), (.28, .10, .86), .14, 'collector')
        arms.beam((.28, .10, .86), (.39, .18, .86), .10, 'glove')
        arms.box((.39, .18, .86), (.13, .12, .11), 'glove', .015)
        arms.beam((-.18, 0, .70), (-.25, .09, .52), .13, 'collector')
        arms.beam((-.25, .09, .52), (.08, .40, .48), .095, 'glove')
        arms.finish(mat)
        cage = Part(scene, key, 'Cage', rig)
        # Offset iron cage: hollow sides and visible door opening toward +Y.
        cage.box((.39, .18, .19), (.52, .52, .065), 'iron')
        cage.box((.39, .18, .71), (.55, .55, .065), 'iron')
        cage.box((.39, .18, .232), (.44, .44, .02), 'straw', 0)
        for x in (.14, .64):
            for y in (-.07, .43): cage.beam((x, y, .19), (x, y, .71), .045, 'edge')
            for y in (.03, .13, .23, .33): cage.beam((x, y, .22), (x, y, .69), .023, 'iron')
        for x in (.24, .34, .44, .54): cage.beam((x, -.07, .22), (x, -.07, .69), .023, 'iron')
        for x in (.30, .48): cage.beam((x, .18, .74), (x, .18, .84), .035, 'edge')
        cage.beam((.30, .18, .84), (.48, .18, .84), .035, 'edge')
        cage.finish(mat)
        hinge = empty(scene, key, 'DoorPivot', rig, (.14, .44, .23))
        door = Part(scene, key, 'Door', hinge)
        for z in (0, .45): door.beam((0, 0, z), (.49, 0, z), .035, 'edge')
        for x in (0, .10, .20, .30, .40, .49): door.beam((x, 0, 0), (x, 0, .45), .025, 'iron')
        door.box((.43, .018, .23), (.06, .04, .07), 'brass')
        door.finish(mat)
        for frame in range(1, 62):
            t = (frame-1)/60
            envelope = min(1, t/.22, (1-t)/.18)
            hinge.rotation_euler.z = math.radians(108)*max(0, envelope)
            hinge.keyframe_insert('rotation_euler', frame=frame)

    for obj in scene.objects:
        if obj.animation_data and obj.animation_data.action:
            obj.animation_data.action.name = obj.name+'_Cast'
    scene.frame_set(1)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action='DESELECT')
    for obj in scene.objects: obj.select_set(True)
    bpy.context.view_layer.objects.active = root
    # Confirmed Blender 5.2 export enum values via RNA before first build.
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


def build():
    reports = [make(key) for key in ('horn_player', 'rat_collector')]
    (SOURCE/'geometry.json').write_text(json.dumps(reports, indent=2), encoding='utf-8')
    print('ELITE_MODELS', json.dumps(reports))


if __name__ == '__main__': build()
