# LOD, Culling, MultiMesh

Reference for `skills/3d-essentials/SKILL.md` — mesh LOD, visibility ranges, occlusion culling, MultiMeshInstance3D.

> ← Back to [SKILL.md](../SKILL.md)

---
## 8. Optimization — LOD, Culling, MultiMesh

### Mesh LOD (Automatic)

Godot auto-generates LOD levels on import for glTF, Blend, Collada, and FBX files. No manual setup needed.

Control LOD aggressiveness:

```gdscript
# Per-object LOD bias (GeometryInstance3D property)
# > 1.0 = keep high detail longer, < 1.0 = switch to low detail sooner
$MeshInstance3D.lod_bias = 1.5
```


Global LOD threshold: **Project Settings > Rendering > Mesh LOD > LOD Change > Threshold Pixels** (default 1.0 — perceptually lossless).

### Visibility Ranges (Manual LOD)

For custom LOD with different meshes at different distances:

```gdscript
# Close-up: full-detail tree (0–30m)
$TreeDetailed.visibility_range_begin = 0.0
$TreeDetailed.visibility_range_end = 30.0
$TreeDetailed.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

# Far: billboard impostor (25–100m, with crossfade overlap)
$TreeBillboard.visibility_range_begin = 25.0
$TreeBillboard.visibility_range_end = 100.0
$TreeBillboard.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
```

### Occlusion Culling

Prevents rendering objects hidden behind walls/large geometry.

**Setup:**
1. Enable: **Project Settings > Rendering > Occlusion Culling > Use Occlusion Culling**
2. Add an **OccluderInstance3D** node to your scene
3. Select it → click **Bake Occluders** in the 3D toolbar
4. Exclude dynamic objects via **Bake > Cull Mask** (assign them to different visual layers)

> Only bake occluders from static geometry. Moving OccluderInstance3D nodes at runtime forces expensive BVH rebuilds.

### MultiMeshInstance3D

Render thousands of identical meshes (grass, trees, debris) in a single draw call.


```gdscript
func spawn_grass(positions: PackedVector3Array) -> void:
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.mesh = preload("res://meshes/grass_blade.tres")
    mm.instance_count = positions.size()

    for i in positions.size():
        # Rotate/scale the Basis only: Transform3D.rotated()/scaled() would move the origin too.
        var s := randf_range(0.8, 1.2)
        var basis := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, s, s))
        mm.set_instance_transform(i, Transform3D(basis, positions[i]))

    var mmi := MultiMeshInstance3D.new()
    mmi.multimesh = mm
    add_child(mmi)
```


---
