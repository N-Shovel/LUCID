# Turns a heavy Tripo HD export (millions of faces, split at UV seams) into a
# game-ready low-poly .glb, run inside Blender (Blender MCP or the Scripting tab):
#   exec(open(r"<LUCID>/tools/tripo_bake.py").read()); bake_tripo(src, dst, faces=10000)
# Steps: import -> voxel remesh (closes the seams so decimate can work) ->
# decimate -> fresh UVs -> bake the original's colour onto the low-poly -> export.
import bpy, os


def bake_tripo(src, dst, faces=10000, tex_size=2048, voxel=None):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=src)
    new = [o for o in bpy.data.objects if o not in before]
    hi = next(o for o in new if o.type == 'MESH')
    name = os.path.splitext(os.path.basename(dst))[0]
    hi.name = name + "_HI"

    lo = hi.copy(); lo.data = hi.data.copy(); lo.name = name
    bpy.context.collection.objects.link(lo)
    for x in bpy.context.selected_objects:
        x.select_set(False)
    bpy.context.view_layer.objects.active = lo
    lo.select_set(True)

    # Voxel size: 1/250 of the longest side keeps detail without blowing up.
    r = lo.modifiers.new("vox", 'REMESH'); r.mode = 'VOXEL'
    r.voxel_size = voxel or max(lo.dimensions) / 250
    bpy.ops.object.modifier_apply(modifier="vox")
    d = lo.modifiers.new("dec", 'DECIMATE')
    d.ratio = min(1.0, faces / max(1, len(lo.data.polygons)))
    bpy.ops.object.modifier_apply(modifier="dec")

    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.003)
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.shade_flat()

    img = bpy.data.images.new(name + "_basecolor", tex_size, tex_size)
    mat = bpy.data.materials.new(name); mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    tex = nt.nodes.new('ShaderNodeTexImage'); tex.image = img
    nt.links.new(tex.outputs[0], bsdf.inputs[0])
    bsdf.inputs['Roughness'].default_value = 0.85
    lo.data.materials.clear(); lo.data.materials.append(mat)
    nt.nodes.active = tex

    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 4
    b = sc.render.bake
    size = max(hi.dimensions)
    b.use_selected_to_active = True
    b.cage_extrusion = size * 0.01
    b.max_ray_distance = size * 0.03
    b.margin = 8
    b.use_pass_direct = False; b.use_pass_indirect = False; b.use_pass_color = True
    hi.select_set(True); lo.select_set(True); bpy.context.view_layer.objects.active = lo
    bpy.ops.object.bake(type='DIFFUSE')

    # JPEG keeps the .glb small; Godot imports it like the other Tripo textures.
    img.file_format = 'JPEG'
    for x in bpy.context.selected_objects:
        x.select_set(False)
    lo.select_set(True)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=dst, use_selection=True, export_format='GLB',
                              export_image_format='JPEG')
    tris = sum(len(p.vertices) - 2 for p in lo.data.polygons)

    # Clean up so the next asset starts from an empty scene.
    for o in new + [lo]:
        if o.name in bpy.data.objects:
            bpy.data.objects.remove(o, do_unlink=True)
    for blocks in (bpy.data.meshes, bpy.data.materials, bpy.data.images):
        for blk in list(blocks):
            if blk.users == 0:
                blocks.remove(blk)
    return {"dst": dst, "tris": tris, "mb": round(os.path.getsize(dst) / 1e6, 2)}


def bake_all(src_dir, dst_dir, since, faces=10000, min_mb=30):
    # Bakes every .glb in src_dir saved after `since` (a time.time() value) that
    # dst_dir doesn't have yet. "bakery building 3d model.glb" -> bakery_building.glb
    # (rename the results to their asset names afterwards).
    import time
    done = []
    for f in sorted(os.listdir(src_dir)):
        p = os.path.join(src_dir, f)
        if not f.lower().endswith(".glb") or os.path.getmtime(p) < since:
            continue
        if os.path.getsize(p) < min_mb * 1e6:
            continue  # already low poly (Smart Mesh NPCs): rig as is, don't remesh
        name = f[:-4].lower().replace(" 3d model", "").strip().replace(" ", "_")
        dst = os.path.join(dst_dir, name + ".glb")
        if os.path.exists(dst):
            continue
        t = time.time()
        r = bake_tripo(p, dst, faces)
        done.append((name, r["tris"], r["mb"], round(time.time() - t)))
        print(done[-1])
    return done
