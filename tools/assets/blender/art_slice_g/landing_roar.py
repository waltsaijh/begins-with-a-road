"""Author the siege mammoth's landing clip in Blender. Run after ravager.py."""
from math import radians
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[4]
ART = ROOT / "assets/models/enemies/art_g"
FPS = 24
# Frame, neck pitch, roll and yaw in Blender axes. The rider stays on the saddle.
POSES = [(0, 0, 0, 0), (3, -11, 2, -3), (8, -6, 3, -10),
         (15, 17, -4, 13), (22, 30, -7, 24), (32, 20, 5, -23),
         (43, 25, -4, 16), (58, 19, 3, -9), (73, 11, -2, 5),
         (86, 4, 1, -2), (94, 0, 0, 0)]


def export_rotation(scene, head):
    # Sample the evaluated Blender curve. Y-up conversion maps (x,y,z) to (x,z,-y).
    keys = []
    for frame in range(POSES[-1][0] + 1):
        scene.frame_set(frame)
        q = head.rotation_euler.to_quaternion()
        keys.extend((frame / FPS, 1, q.x, q.z, -q.y, q.w))
    text = '''[gd_resource type="Animation" format=3]

[ext_resource type="AudioStream" path="res://assets/audio/enemies/ravager_impact.wav" id="impact"]
[ext_resource type="AudioStream" path="res://assets/audio/enemies/ravager_roar.mp3" id="voice"]

[resource]
resource_name = "landing_roar"
length = %.8f
tracks/0/type = "rotation_3d"
tracks/0/path = NodePath("Rig/Head")
tracks/0/interp = 1
tracks/0/loop_wrap = false
tracks/0/keys = PackedFloat32Array(%s)
tracks/1/type = "audio"
tracks/1/path = NodePath("Arrival/Impact")
tracks/1/use_blend = false
tracks/1/keys = {"times": PackedFloat32Array(0), "clips": [{"start_offset": 0.0, "end_offset": 0.0, "stream": ExtResource("impact")}]}
tracks/2/type = "audio"
tracks/2/path = NodePath("Arrival/Voice")
tracks/2/use_blend = false
tracks/2/keys = {"times": PackedFloat32Array(0.375), "clips": [{"start_offset": 0.0, "end_offset": 0.0, "stream": ExtResource("voice")}]}
'''
    (ART / 'ravager_landing_roar.tres').write_text(
        text % (POSES[-1][0] / FPS, ', '.join(f'{x:.8g}' for x in keys)), encoding='utf-8')


def main():
    window = bpy.context.window
    original = window.scene
    scene = bpy.data.scenes.new("Ravager landing")
    try:
        window.scene = scene
        bpy.ops.import_scene.gltf(filepath=str(ART / 'ravager.glb'))
        head = next(o for o in scene.objects if o.name.split('.')[0] == 'Head')
        scene.render.fps = FPS
        scene.frame_start, scene.frame_end = 0, POSES[-1][0]
        scene.timeline_markers.new("Impact", frame=0)
        scene.timeline_markers.new("Voice", frame=9)
        head.rotation_mode = 'XYZ'
        for frame, pitch, roll, yaw in POSES:
            head.rotation_euler = tuple(map(radians, (pitch, roll, yaw)))
            head.keyframe_insert('rotation_euler', frame=frame, group='Neck')
        head.animation_data.action.name = 'Landing roar'
        export_rotation(scene, head)
        scene.frame_set(0)
        bpy.data.libraries.write(str(Path(__file__).with_name('landing.blend')), {scene},
                                 fake_user=True, compress=True)
        print("Landing roar:", len(POSES), "poses,", scene.frame_end + 1, "samples")
    finally:
        window.scene = original
        owned = list(scene.objects)
        meshes = {o.data for o in owned if o.type == 'MESH'}
        mats = {m for mesh in meshes for m in mesh.materials if m}
        actions = {o.animation_data.action for o in owned if o.animation_data and o.animation_data.action}
        for o in owned:
            bpy.data.objects.remove(o, do_unlink=True)
        for mesh in meshes:
            if not mesh.users: bpy.data.meshes.remove(mesh)
        for m in mats:
            if not m.users: bpy.data.materials.remove(m)
        for a in actions:
            if not a.users: bpy.data.actions.remove(a)
        bpy.data.scenes.remove(scene)


if __name__ == '__main__':
    main()
