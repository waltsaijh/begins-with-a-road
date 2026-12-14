"""High-detail codex (圖鑑) versions of enemy models, like art_g/<troop>_detail.glb.

Run inside Blender (MCP or the Python console):

    import runpy; runpy.run_path(r"<project>/tools/assets/blender/codex_details.py", run_name="__main__")

For each game model it imports the GLB in a temporary scene at its rest pose (frame 1),
bakes every part into one mesh, welds coincident vertices, creases the hard edges
(sharper than 40 degrees) so boxes, rims and blades keep their shape, adds one level of
subdivision and smooth shading, and exports <model>_detail.glb with a single "Detail"
object. Godot then wraps it with tools/assets/build_codex_details.gd. The game models are
not touched.
"""
from pathlib import Path
import math
import bpy
import bmesh

HERE = Path(__file__).resolve().parent
MODELS = HERE.parents[2] / "assets/models/enemies"
TARGETS = ("elite/breaker", "elite/horn_player", "elite/rat_collector", "art_g/large_rats")


def bake(source: Path, target: Path):
    window = bpy.context.window
    original = window.scene
    scene = bpy.data.scenes.new("BWAR_CodexDetail")
    try:
        window.scene = scene
        bpy.ops.import_scene.gltf(filepath=str(source))
        scene.frame_set(1)
        bpy.context.view_layer.update()
        depsgraph = bpy.context.evaluated_depsgraph_get()
        bm = bmesh.new()
        color_name = None
        for obj in [o for o in scene.objects if o.type == 'MESH']:
            evaluated = obj.evaluated_get(depsgraph)
            mesh = evaluated.to_mesh()
            mesh.transform(obj.matrix_world)
            attr = mesh.color_attributes.active_color
            if attr is not None:
                color_name = color_name or attr.name
                if attr.name != color_name: attr.name = color_name
            part = bmesh.new()
            part.from_mesh(mesh)
            # bmesh.from_mesh appends to an existing bmesh only through a temporary mesh
            temp = bpy.data.meshes.new("BWAR_CodexDetail_part")
            part.to_mesh(temp)
            part.free()
            bm.from_mesh(temp)
            bpy.data.meshes.remove(temp)
            evaluated.to_mesh_clear()
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0004)
        crease = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
        for edge in bm.edges:
            if len(edge.link_faces) == 2 and edge.calc_face_angle(0) > math.radians(40):
                edge[crease] = 1.0
            elif len(edge.link_faces) != 2:
                edge[crease] = 1.0
        mesh = bpy.data.meshes.new("Detail")
        bm.to_mesh(mesh)
        bm.free()
        for poly in mesh.polygons: poly.use_smooth = True
        obj = bpy.data.objects.new("Detail", mesh)
        scene.collection.objects.link(obj)
        modifier = obj.modifiers.new("Subdivision", 'SUBSURF')
        modifier.levels = modifier.render_levels = 1
        modifier.boundary_smooth = 'PRESERVE_CORNERS'
        bpy.context.view_layer.objects.active = obj
        for other in list(scene.objects):
            if other is not obj:
                data = other.data
                bpy.data.objects.remove(other, do_unlink=True)
                if isinstance(data, bpy.types.Mesh) and data.users == 0: bpy.data.meshes.remove(data)
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        mesh.set_sharp_from_angle(angle=math.radians(40))
        if mesh.color_attributes:
            mesh.color_attributes.active_color = mesh.color_attributes[0]
        bpy.ops.export_scene.gltf(filepath=str(target), export_format='GLB', use_selection=True, use_active_scene=True,
                                  export_yup=True, export_animations=False, export_vertex_color='ACTIVE',
                                  export_active_vertex_color_when_no_material=True)
        mesh.calc_loop_triangles()
        return len(mesh.loop_triangles)
    finally:
        window.scene = original
        for o in list(scene.objects):
            data = o.data
            bpy.data.objects.remove(o, do_unlink=True)
            if isinstance(data, bpy.types.Mesh) and data.users == 0: bpy.data.meshes.remove(data)
        bpy.data.scenes.remove(scene)


def build(targets=TARGETS):
    for rel in targets:
        source = MODELS / (rel + ".glb")
        print("CODEX_DETAIL", rel, bake(source, MODELS / (rel + "_detail.glb")), "triangles")


if __name__ == "__main__":
    build()
