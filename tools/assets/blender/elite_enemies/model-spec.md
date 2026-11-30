# Elite enemies — Blender source and Godot integration

Uses the installed `bwar-modeling` workflow, adapted to enemies. The actual current reference is `assets/models/enemies/art_g/soldier.glb`, not the older Slice A documentation. Soldier body/boots preserve the current miniature proportions; new gear and poses were authored through Blender MCP.

| Asset | Rest bounds, Blender XYZ | Meshes | Triangles | Vertices | Palette materials |
| --- | --- | ---: | ---: | ---: | ---: |
| horn_player | (-0.3184, -0.1906, 0.0016) → (0.3184, 0.8391, 1.1891) | 5 | 4976 | 2641 | 1 |
| rat_collector | (-0.3350, -0.1906, 0.0016) → (0.6650, 0.4780, 1.0136) | 6 | 5064 | 2745 | 1 |

Exact source measurements are in `geometry.json`. One unit equals one road cell. Origin is at feet; original boots are 0.0016 above zero. Blender +Y is forward / +Z up; glTF converts once to Godot −Z / +Y. Root scale is one, no mirrored object transforms. The gear extends beyond the small body footprint for recognition, but does not alter logical occupancy or targeting.

Horn: wide brass bell with a real interior and thick rim, green coat, two supporting hands. `Rig/HornPivot` is at the mouth (Blender 0, .13, .88); `Horn` has its own longitudinal scale channel. Gesture raises from −18° to +6°, with ±6.5% longitudinal and opposite ±1.8% cross-section breathing. Cage: purple coat, offset iron cage carried by its top handle; `Rig/DoorPivot` is the left hinge (Blender .14, .44, .23), door swings 108°. Bars, top, floor and latch are actual geometry; no alpha mask or black cutout. Godot adds `Rig/SummonOrigin` at the lower opening.

Palette: brass B99346, rim D5BC74, iron 525D68, edge 858F91, green cloth 778763, purple cloth 786079, glove 735039. Neutral skin/steel/boots remain from the current soldier. One vertex-color Principled material per source, roughness .9, metallic 0; no textures, normal maps, external buffers, Draco or mesh compression dependency.

Rebuild with Blender 5.2.3 LTS through MCP:

```python
path = r'D:\games\begins-with-a-road-routing\tools\assets\blender\elite_enemies\build.py'
exec(compile(open(path, encoding='utf-8').read(), path, 'exec'),
     {'__file__': path, '__name__': '__main__'})
```

The builder owns only `BWAR_ELITE_<id>_*` objects/data in dedicated scenes. It leaves the original Scene and Cube/Light/Camera intact. Source-only `.blend` files are written with `bpy.data.libraries.write({scene})`; source directories are excluded from Godot scanning by the existing parent `.gdignore`. Two consecutive builds retained exactly 17 objects, 11 meshes, 2 materials and 3 actions. No `.001` buildup inside the owned namespace.

Exports use GLB, active scene and selected hierarchy only, Y-up, normals, active vertex colors, no cameras/lights/tangents/UVs, and scene animation (61 frames / 30 fps). Each GLB contains only its one root. Animation is named after the asset scene by the current exporter; runtime wrappers intentionally strip AnimationPlayer and sample matching poses in `support_enemy.gd`.

After Godot import, run `godot --headless --path . --script res://tools/assets/build_elite_enemies.gd`. This makes only new wrappers and derived `.res` meshes. The current enemy material uses COLOR directly; the tower solid-color baker's extra custom channels are not required. Each part merges to one shared Art G surface. Elite Soldier / Heavy and Large Winged are palette variants baked from existing Art G scenes (including codex detail versions), with unchanged bounds; large winged's 1.4 scale belongs to its Troop Resource.

Verified: Blender three-quarter/front/side views, five gesture frames, real bell opening, cage door clearance, positive-volume/no-zero-area/no-non-manifold new gear; isolated GLB contents; same-count rebuild; Godot headless import, palette/bounds checks and gameplay integration. Formal Godot GPU/zoomed-out dense battle and Web appearance/performance remain manual checks via `tests/enemies/elite_playground.tscn`.
