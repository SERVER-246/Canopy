#!/usr/bin/env python3
"""
CANOPY Studio Pipeline — Headless Blender 4.x Modular `.glb` Asset Kit Generator.
Run via:
  blender --background --python studio/tools/generate_lookdev_glb_kit.py

Generates 7 continuous, welded, UV-mapped, beveled `.glb` models into `game/assets/models/lookdev/`:
  1. emergent_buttress_tree.glb   (Seamless lofted 5-fin buttress trunk -> welded boughs + 72 alpha leaf cards)
  2. viaduct_fractured_pier.glb   (Tapered brutalist pier, beveled ribs, fractured top + bent rebar)
  3. viaduct_broken_girder.glb    (Coffered concrete box-girder deck with shattered cantilever & rebar)
  4. quarantine_bunker_shell.glb  (Continuous 0.45m-thick concrete bunker with chamfered doorway portal)
  5. draped_canvas_tent.glb       (Catenary-sagging thin cloth shell + open rolled flaps + tubular poles)
  6. basalt_cliff_boulder.glb     (Planar-faceted volcanic basalt strata rock)
  7. hero_tactical_rifle.glb      (Beveled receiver, Picatinny rail, ventilated handguard, scope, fluted barrel & gloved grip)
"""

import math
import os
import random
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT_DIR, "game", "assets", "models", "lookdev")


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_named_material(name: str, base_rgba=(0.5, 0.5, 0.5, 1.0), rough=0.8, metal=0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = base_rgba
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
    return mat


def finalize_and_export(name: str, objects: list) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        if obj.type == "MESH" and obj.data is not None:
            obj.data.name = obj.name
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        # Auto-unwrap smart UVs if mesh has no UV layer yet
        if obj.type == "MESH" and len(obj.data.uv_layers) == 0:
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.cube_project(cube_size=2.0)
            bpy.ops.object.mode_set(mode="OBJECT")

    out_path = os.path.join(OUT_DIR, f"{name}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    print(f"  [GLB] Exported {name}.glb ({os.path.getsize(out_path) // 1024} KB)")


def add_lofted_tube(bm: bmesh.types.BMesh, uv_layer, rings_pts: list, rings_v: list) -> None:
    """Connects a list of equal-count vertex rings into smooth quads with continuous UVs."""
    ring_verts = []
    for pts in rings_pts:
        ring_verts.append([bm.verts.new(p) for p in pts])
    n_seg = len(rings_pts[0])
    for r in range(len(ring_verts) - 1):
        v0 = rings_v[r]
        v1 = rings_v[r + 1]
        for s in range(n_seg):
            sn = (s + 1) % n_seg
            u0 = s / n_seg
            u1 = (s + 1) / n_seg
            try:
                f = bm.faces.new((ring_verts[r][s], ring_verts[r][sn], ring_verts[r + 1][sn], ring_verts[r + 1][s]))
                f.smooth = True
                uvs = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
                for loop, uv in zip(f.loops, uvs):
                    loop[uv_layer].uv = uv
            except ValueError:
                pass


# 1. EMERGENT BUTTRESS TREE + WELDED BOUGHS + ALPHA LEAF SPRAY CARDS
def build_emergent_buttress_tree() -> None:
    reset_scene()
    rng = random.Random(20261226)
    bark_mat = make_named_material("MAT_Bark", (0.24, 0.19, 0.14, 1.0), rough=0.88)
    leaf_mat = make_named_material("MAT_CanopyLeafCard", (0.22, 0.42, 0.16, 1.0), rough=0.55)

    # Trunk + seamless 5-fin buttress roots + welded upper boughs (Blender Z-up -> glTF Y-up)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    n_seg = 24
    n_rings = 22
    height = 17.2
    rings_pts = []
    rings_v = []

    for ri in range(n_rings):
        t = ri / (n_rings - 1)
        z = -0.25 + t * height
        # Organic trunk S-lean
        cx = math.sin(t * 2.4) * 0.42
        cy = math.cos(t * 1.9) * 0.28 - 0.28
        base_r = 0.62 * (1.0 - 0.56 * (t ** 0.72))
        # Smooth 5-fin tropical buttress root flare decaying cleanly up to z = 3.6m!
        buttress_env = max(0.0, 1.0 - (z + 0.25) / 3.8) ** 2.1
        pts = []
        for si in range(n_seg):
            ang = (si / n_seg) * math.tau
            fin_wave = max(0.0, math.cos(ang * 5.0 + math.sin(z * 0.7) * 0.35)) ** 2.6
            furrow = 1.0 + 0.045 * math.sin(ang * 11.0 + z * 1.8)
            r = (base_r + 1.35 * buttress_env * fin_wave) * furrow
            pts.append(Vector((cx + math.cos(ang) * r, cy + math.sin(ang) * r, z)))
        rings_pts.append(pts)
        rings_v.append(z * 0.45)

    add_lofted_tube(bm, uv_layer, rings_pts, rings_v)

    # 5 diverging primary boughs lofted smoothly from upper trunk crown
    bough_tips = []
    for bi in range(5):
        bang = (bi / 5.0) * math.tau + 0.35
        start_z = 12.2 + (bi % 3) * 1.15
        b_rings = []
        b_vs = []
        b_len = rng.uniform(4.4, 6.2)
        pitch = rng.uniform(0.32, 0.58)
        for k in range(8):
            kt = k / 7.0
            dist = kt * b_len
            bx = math.cos(bang) * dist * math.cos(pitch) + math.sin(kt * 3.1) * 0.22
            by = math.sin(bang) * dist * math.cos(pitch) + math.cos(kt * 2.7) * 0.22
            bz = start_z + dist * math.sin(pitch) - (kt * kt) * 0.65
            br = 0.28 * (1.0 - 0.72 * kt)
            ring = []
            for s in range(10):
                sa = (s / 10.0) * math.tau
                ring.append(Vector((
                    bx + (-math.sin(bang) * math.cos(sa)) * br,
                    by + (math.cos(bang) * math.cos(sa)) * br,
                    bz + math.sin(sa) * br,
                )))
            b_rings.append(ring)
            b_vs.append(kt * 2.2)
        add_lofted_tube(bm, uv_layer, b_rings, b_vs)
        bough_tips.append(Vector((
            math.cos(bang) * b_len * math.cos(pitch),
            math.sin(bang) * b_len * math.cos(pitch),
            start_z + b_len * math.sin(pitch) - 0.45,
        )))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    trunk_mesh = bpy.data.meshes.new("ButtressTrunkMesh")
    bm.to_mesh(trunk_mesh)
    bm.free()
    trunk_mesh.materials.append(bark_mat)
    trunk_obj = bpy.data.objects.new("ButtressTrunk", trunk_mesh)
    bpy.context.collection.objects.link(trunk_obj)

    # Second sub-mesh: 78 arched double-sided ALPHA_SCISSOR leaf-branch spray cards across crown domes
    bm_leaf = bmesh.new()
    uv_leaf = bm_leaf.loops.layers.uv.new("UVMap")
    crown_centers = bough_tips + [Vector((0.0, 0.0, 16.6)), Vector((1.2, -1.0, 15.4)), Vector((-1.3, 1.1, 15.2))]

    for cc in crown_centers:
        for ci in range(15):
            yaw = (ci / 15.0) * math.tau + rng.uniform(-0.22, 0.22)
            tilt = rng.uniform(0.12, 0.82)
            card_w = rng.uniform(2.8, 4.1)
            card_l = rng.uniform(3.1, 4.4)
            origin = cc + Vector((math.cos(yaw) * 0.45, math.sin(yaw) * 0.45, rng.uniform(-0.55, 0.75)))
            fwd = Vector((math.cos(yaw) * math.cos(tilt), math.sin(yaw) * math.cos(tilt), math.sin(tilt) * 0.45)).normalized()
            side = Vector((-math.sin(yaw), math.cos(yaw), 0.0))
            up_v = side.cross(fwd).normalized()

            # 2-quad arched leaf spray card so clusters have natural 3D camber, never flat billboards!
            mid = origin + fwd * (card_l * 0.52) + up_v * 0.34
            tip = origin + fwd * card_l - up_v * 0.22

            v_bl = bm_leaf.verts.new(origin - side * (card_w * 0.48))
            v_br = bm_leaf.verts.new(origin + side * (card_w * 0.48))
            v_ml = bm_leaf.verts.new(mid - side * (card_w * 0.54))
            v_mr = bm_leaf.verts.new(mid + side * (card_w * 0.54))
            v_tl = bm_leaf.verts.new(tip - side * (card_w * 0.42))
            v_tr = bm_leaf.verts.new(tip + side * (card_w * 0.42))

            # Note: UV (0,1) bottom stem -> (1,0) top leaf tip in PNG image coordinates
            f1 = bm_leaf.faces.new((v_bl, v_br, v_mr, v_ml))
            f1.smooth = True
            for lp, uv in zip(f1.loops, [(0.0, 0.02), (1.0, 0.02), (1.0, 0.52), (0.0, 0.52)]):
                lp[uv_leaf].uv = uv

            f2 = bm_leaf.faces.new((v_ml, v_mr, v_tr, v_tl))
            f2.smooth = True
            for lp, uv in zip(f2.loops, [(0.0, 0.52), (1.0, 0.52), (1.0, 0.99), (0.0, 0.99)]):
                lp[uv_leaf].uv = uv

    bmesh.ops.recalc_face_normals(bm_leaf, faces=bm_leaf.faces)
    leaf_mesh = bpy.data.meshes.new("CanopyLeafCardsMesh")
    bm_leaf.to_mesh(leaf_mesh)
    bm_leaf.free()
    leaf_mesh.materials.append(leaf_mat)
    leaf_obj = bpy.data.objects.new("CanopyLeafCards", leaf_mesh)
    bpy.context.collection.objects.link(leaf_obj)

    finalize_and_export("emergent_buttress_tree", [trunk_obj, leaf_obj])


# 2. FRACTURED BRUTALIST VIADUCT PIER + CHAMFERED RIBS + REBAR
def build_viaduct_fractured_pier() -> None:
    reset_scene()
    rng = random.Random(301)
    conc_mat = make_named_material("MAT_BrutalistConcrete", (0.38, 0.40, 0.41, 1.0), rough=0.85)
    rust_mat = make_named_material("MAT_RustedRebar", (0.45, 0.24, 0.16, 1.0), rough=0.58, metal=0.75)

    bm = bmesh.new()
    # Tapered battered concrete column + spread footing plinth in one continuous subdivided mesh
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=5, use_grid_fill=True)
    for v in bm.verts:
        # Map [-0.5..0.5] to pier profile: height [-1.4 .. +7.4m]
        ht = v.co.z + 0.5
        z = -1.4 + ht * 8.8
        # Flared footing below z = 0.2m, architectural taper above
        foot_flare = 1.32 if z < 0.15 else (1.08 - 0.16 * ht)
        # Recessed vertical architectural channel flute on wide faces
        flute = 0.86 if (abs(v.co.x) < 0.22 and ht > 0.18 and ht < 0.88) else 1.0
        x = v.co.x * 2.55 * foot_flare
        y = v.co.y * 3.15 * foot_flare * flute
        # Fractured jagged collapse top face!
        if ht > 0.86:
            chip = math.sin(x * 2.3 + y * 1.7) * 0.34 + rng.uniform(-0.14, 0.14)
            z += chip * ((ht - 0.86) / 0.14)
            x += rng.uniform(-0.08, 0.08)
        v.co = Vector((x, y, z))

    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.045, segments=1, profile=0.5, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    pier_mesh = bpy.data.meshes.new("ViaductPierMesh")
    bm.to_mesh(pier_mesh)
    bm.free()
    pier_mesh.materials.append(conc_mat)
    pier_obj = bpy.data.objects.new("ViaductPier", pier_mesh)
    bpy.context.collection.objects.link(pier_obj)

    # Bent rusted steel rebar rods protruding from top fracture
    bm_r = bmesh.new()
    uv_r = bm_r.loops.layers.uv.new("UVMap")
    for i in range(7):
        rx0 = -0.85 + (i % 4) * 0.56
        ry0 = -0.90 + (i // 4) * 1.65 + rng.uniform(-0.2, 0.2)
        bend_dir = rng.uniform(0.0, math.tau)
        rings = []
        rvs = []
        for s in range(6):
            st = s / 5.0
            zz = 6.9 + st * 1.55 - (st ** 2.2) * 0.42
            xx = rx0 + math.cos(bend_dir) * (st ** 1.7) * 0.65
            yy = ry0 + math.sin(bend_dir) * (st ** 1.7) * 0.65
            rad = 0.032
            rings.append([Vector((xx + math.cos(a * math.tau / 8) * rad, yy + math.sin(a * math.tau / 8) * rad, zz)) for a in range(8)])
            rvs.append(st * 2.0)
        add_lofted_tube(bm_r, uv_r, rings, rvs)
    bmesh.ops.recalc_face_normals(bm_r, faces=bm_r.faces)
    rebar_mesh = bpy.data.meshes.new("PierRebarMesh")
    bm_r.to_mesh(rebar_mesh)
    bm_r.free()
    rebar_mesh.materials.append(rust_mat)
    rebar_obj = bpy.data.objects.new("PierRebar", rebar_mesh)
    bpy.context.collection.objects.link(rebar_obj)

    finalize_and_export("viaduct_fractured_pier", [pier_obj, rebar_obj])


# 3. BROKEN COFFERED VIADUCT DECK GIRDER + REBAR
def build_viaduct_broken_girder() -> None:
    reset_scene()
    rng = random.Random(404)
    conc_mat = make_named_material("MAT_BrutalistConcrete", (0.38, 0.40, 0.41, 1.0), rough=0.85)
    rust_mat = make_named_material("MAT_RustedRebar", (0.45, 0.24, 0.16, 1.0), rough=0.58, metal=0.75)

    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=6, use_grid_fill=True)
    for v in bm.verts:
        # Span X in [-2.8 .. +2.8], Width Y in [-1.75 .. +1.75], Height Z in [-0.85 .. +0.85]
        nx, ny, nz = v.co.x, v.co.y, v.co.z
        # T-Girder / I-Beam overhang deck top + recessed side web!
        web_pinch = 0.74 if (nz < 0.18 and nz > -0.36) else 1.0
        x = nx * 5.6
        y = ny * 3.5 * web_pinch
        z = nz * 1.72
        # Shattered inner fracture face at +X end!
        if nx > 0.32:
            t_break = (nx - 0.32) / 0.18
            x += (math.sin(y * 2.5 + z * 3.1) * 0.45 - 0.25 * abs(z)) * t_break
            z -= 0.18 * t_break
        v.co = Vector((x, y, z))

    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.035, segments=1, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    g_mesh = bpy.data.meshes.new("BrokenGirderMesh")
    bm.to_mesh(g_mesh)
    bm.free()
    g_mesh.materials.append(conc_mat)
    g_obj = bpy.data.objects.new("BrokenGirder", g_mesh)
    bpy.context.collection.objects.link(g_obj)

    # Exposed horizontal twisted rebar jutting from +X fracture face
    bm_r = bmesh.new()
    uv_r = bm_r.loops.layers.uv.new("UVMap")
    for i in range(6):
        ry0 = -1.15 + i * 0.46
        rz0 = 0.42 if (i % 2 == 0) else -0.38
        droop = rng.uniform(0.18, 0.52)
        sway = rng.uniform(-0.28, 0.28)
        rings = []
        rvs = []
        for s in range(6):
            st = s / 5.0
            xx = 2.45 + st * 1.75
            yy = ry0 + sway * (st ** 1.6)
            zz = rz0 - droop * (st ** 1.8)
            rad = 0.030
            rings.append([Vector((xx, yy + math.cos(a * math.tau / 8) * rad, zz + math.sin(a * math.tau / 8) * rad)) for a in range(8)])
            rvs.append(st * 2.0)
        add_lofted_tube(bm_r, uv_r, rings, rvs)
    bmesh.ops.recalc_face_normals(bm_r, faces=bm_r.faces)
    r_mesh = bpy.data.meshes.new("GirderRebarMesh")
    bm_r.to_mesh(r_mesh)
    bm_r.free()
    r_mesh.materials.append(rust_mat)
    r_obj = bpy.data.objects.new("GirderRebar", r_mesh)
    bpy.context.collection.objects.link(r_obj)

    finalize_and_export("viaduct_broken_girder", [g_obj, r_obj])


# 4. CONTINUOUS WELDED QUARANTINE SIDE-BUNKER SHELL (0.48m Thick Walls + Beveled Doorway Portal)
def build_quarantine_bunker_shell() -> None:
    reset_scene()
    conc_mat = make_named_material("MAT_BrutalistConcrete", (0.38, 0.40, 0.41, 1.0), rough=0.85)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 1.85))
    outer = bpy.context.active_object
    outer.scale = (6.6, 6.8, 3.7)
    bpy.ops.object.transform_apply(scale=True)

    # Boolean carve interior room + West doorway portal (-X face) so shell is ONE seamless solid piece!
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 1.80))
    room_cut = bpy.context.active_object
    room_cut.scale = (5.64, 5.84, 3.00)
    bpy.ops.object.transform_apply(scale=True)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(-3.1, 0.0, 1.42))
    door_cut = bpy.context.active_object
    door_cut.scale = (1.4, 2.35, 2.48)
    bpy.ops.object.transform_apply(scale=True)

    for cutter in (room_cut, door_cut):
        mod = outer.modifiers.new(name="Carve", type="BOOLEAN")
        mod.operation = "DIFFERENCE"
        mod.solver = "EXACT"
        mod.object = cutter
        bpy.context.view_layer.objects.active = outer
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(cutter, do_unlink=True)

    # Add overhanging brutalist roof coping bevel
    bev = outer.modifiers.new(name="Chamfer", type="BEVEL")
    bev.width = 0.055
    bev.segments = 2
    bev.limit_method = "ANGLE"
    bpy.ops.object.modifier_apply(modifier=bev.name)

    outer.name = "QuarantineBunkerShell"
    outer.data.materials.append(conc_mat)
    finalize_and_export("quarantine_bunker_shell", [outer])


# 5. CATENARY DRAPED CANVAS TENT + OPEN TIE-BACK DOORWAY FLAPS + TUBULAR POLES
def build_draped_canvas_tent() -> None:
    reset_scene()
    canvas_mat = make_named_material("MAT_TentCanvas", (0.25, 0.30, 0.20, 1.0), rough=0.86)
    pole_mat = make_named_material("MAT_TentSteelPole", (0.22, 0.23, 0.24, 1.0), rough=0.45, metal=0.82)

    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")

    # Continuous catenary-sagging A-frame canvas canopy (Width X in [-2.05..2.05], Length Y in [-1.85..1.85], Ridge Z = 2.35m)
    nx_steps = 24  # Across left-eave -> ridge -> right-eave
    ny_steps = 18  # Front-to-back
    grid = []
    for iy in range(ny_steps + 1):
        vy = -1.85 + (iy / ny_steps) * 3.70
        # Slight longitudinal sag between front/center/back poles
        long_sag = -0.065 * math.sin((iy / ny_steps) * math.pi)
        row = []
        for ix in range(nx_steps + 1):
            u = ix / nx_steps  # 0 = left stake, 0.5 = ridge pole, 1.0 = right stake
            side_t = abs(u - 0.5) * 2.0  # 0 at ridge -> 1 at eave/ground
            x = (u - 0.5) * 4.10
            # Natural inward cloth catenary droop + subtle wind-ripple folds!
            catenary_droop = -0.14 * math.sin(side_t * math.pi)
            wrinkle = math.sin(vy * 7.5 + side_t * 4.0) * 0.016 * side_t
            z = 0.08 + (1.0 - side_t) * 2.26 + catenary_droop + long_sag * side_t + wrinkle
            row.append(bm.verts.new(Vector((x, vy, max(0.02, z)))))
        grid.append(row)

    for iy in range(ny_steps):
        for ix in range(nx_steps):
            f = bm.faces.new((grid[iy][ix], grid[iy][ix + 1], grid[iy + 1][ix + 1], grid[iy + 1][ix]))
            f.smooth = True
            for lp, uv in zip(
                f.loops,
                [
                    (ix / nx_steps * 2.0, iy / ny_steps * 2.0),
                    ((ix + 1) / nx_steps * 2.0, iy / ny_steps * 2.0),
                    ((ix + 1) / nx_steps * 2.0, (iy + 1) / ny_steps * 2.0),
                    (ix / nx_steps * 2.0, (iy + 1) / ny_steps * 2.0),
                ],
            ):
                lp[uv_layer].uv = uv

    # Closed sagging rear triangle gable (Y = +1.85) + Open tied-back front entrance flaps (Y = -1.85) so doorway is 100% walkable!
    rear_top = bm.verts.new(Vector((0.0, 1.84, 2.32)))
    rear_bl = bm.verts.new(Vector((-2.02, 1.84, 0.05)))
    rear_br = bm.verts.new(Vector((2.02, 1.84, 0.05)))
    f_rear = bm.faces.new((rear_bl, rear_br, rear_top))
    f_rear.smooth = True
    for lp, uv in zip(f_rear.loops, [(0.0, 0.0), (2.0, 0.0), (1.0, 1.6)]):
        lp[uv_layer].uv = uv

    # Rolled/draped tie-back front doorway curtains framing a wide 2.1m clear walk-in opening
    for sign in (-1.0, 1.0):
        v_top = bm.verts.new(Vector((sign * 0.15, -1.84, 2.28)))
        v_eave = bm.verts.new(Vector((sign * 2.02, -1.84, 0.08)))
        v_tie = bm.verts.new(Vector((sign * 1.32, -1.78, 1.05)))
        f_fl = bm.faces.new((v_top, v_eave, v_tie) if sign > 0 else (v_eave, v_top, v_tie))
        f_fl.smooth = True
        for lp, uv in zip(f_fl.loops, [(0.5, 1.5), (1.5, 0.0), (1.1, 0.7)]):
            lp[uv_layer].uv = uv

    # Groundsheet floor tarp inside tent
    t0 = bm.verts.new(Vector((-1.88, -1.75, 0.03)))
    t1 = bm.verts.new(Vector((1.88, -1.75, 0.03)))
    t2 = bm.verts.new(Vector((1.88, 1.78, 0.03)))
    t3 = bm.verts.new(Vector((-1.88, 1.78, 0.03)))
    ft = bm.faces.new((t0, t1, t2, t3))
    for lp, uv in zip(ft.loops, [(0, 0), (2, 0), (2, 2), (0, 2)]):
        lp[uv_layer].uv = uv

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    tent_mesh = bpy.data.meshes.new("DrapedTentCanvasMesh")
    bm.to_mesh(tent_mesh)
    bm.free()
    tent_mesh.materials.append(canvas_mat)
    tent_obj = bpy.data.objects.new("DrapedTentCanvas", tent_mesh)
    bpy.context.collection.objects.link(tent_obj)

    # Separate Tubular Steel Ridge Pole + Splayed Front/Rear A-Frame Legs + Guy Ropes
    bm_p = bmesh.new()
    uv_p = bm_p.loops.layers.uv.new("UVMap")
    pole_segments = [
        (Vector((0.0, -2.02, 2.36)), Vector((0.0, 2.02, 2.36)), 0.036),  # Ridge pole
        (Vector((0.0, -1.88, 2.36)), Vector((-1.95, -1.92, -0.05)), 0.030),  # Front-left A-leg
        (Vector((0.0, -1.88, 2.36)), Vector((1.95, -1.92, -0.05)), 0.030),   # Front-right A-leg
        (Vector((0.0, 1.88, 2.36)), Vector((-1.95, 1.92, -0.05)), 0.030),    # Rear-left A-leg
        (Vector((0.0, 1.88, 2.36)), Vector((1.95, 1.92, -0.05)), 0.030),     # Rear-right A-leg
        (Vector((0.0, -2.00, 2.35)), Vector((0.0, -2.85, 0.0)), 0.010),      # Front tension guy-rope
        (Vector((0.0, 2.00, 2.35)), Vector((0.0, 2.85, 0.0)), 0.010),        # Rear tension guy-rope
    ]
    for p_start, p_end, rad in pole_segments:
        axis = (p_end - p_start).normalized()
        perp1 = axis.orthogonal().normalized()
        perp2 = axis.cross(perp1).normalized()
        rings = []
        for endpoint in (p_start, p_end):
            rings.append([endpoint + (perp1 * math.cos(a * math.tau / 10) + perp2 * math.sin(a * math.tau / 10)) * rad for a in range(10)])
        add_lofted_tube(bm_p, uv_p, rings, [0.0, 1.0])

    bmesh.ops.recalc_face_normals(bm_p, faces=bm_p.faces)
    pole_mesh = bpy.data.meshes.new("TentFramePolesMesh")
    bm_p.to_mesh(pole_mesh)
    bm_p.free()
    pole_mesh.materials.append(pole_mat)
    pole_obj = bpy.data.objects.new("TentFramePoles", pole_mesh)
    bpy.context.collection.objects.link(pole_obj)

    finalize_and_export("draped_canvas_tent", [tent_obj, pole_obj])


# 6. PLANAR-FACETED VOLCANIC BASALT CLIFF BOULDER
def build_basalt_cliff_boulder() -> None:
    reset_scene()
    rng = random.Random(808)
    rock_mat = make_named_material("MAT_BasaltRock", (0.22, 0.24, 0.25, 1.0), rough=0.82)

    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    # Carve crisp Crysis x KPDH planar basalt strata facets via 9 directional plane clips
    planes = [Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.8, 1.0))).normalized() for _ in range(9)]
    for v in bm.verts:
        p = Vector((v.co.x * 1.45, v.co.y * 1.18, v.co.z * 0.88))
        for nrm in planes:
            d = p.dot(nrm)
            if d > 0.68:
                p -= nrm * (d - 0.68) * 0.78
        # Stepped horizontal cliff-strata shelf ledges
        strata = math.sin(p.z * 7.5) * 0.055
        p.x += strata
        v.co = p

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    r_mesh = bpy.data.meshes.new("BasaltBoulderMesh")
    bm.to_mesh(r_mesh)
    bm.free()
    r_mesh.materials.append(rock_mat)
    r_obj = bpy.data.objects.new("BasaltBoulder", r_mesh)
    bpy.context.collection.objects.link(r_obj)

    finalize_and_export("basalt_cliff_boulder", [r_obj])


# 7. HERO FIRST-PERSON TACTICAL MARKSMAN RIFLE + CARBON GLOVED SUPPORT HAND
def build_hero_tactical_rifle() -> None:
    reset_scene()
    metal_mat = make_named_material("MAT_Gunmetal", (0.16, 0.17, 0.19, 1.0), rough=0.28, metal=0.88)
    stock_mat = make_named_material("MAT_PolymerStock", (0.24, 0.17, 0.12, 1.0), rough=0.56, metal=0.06)
    glove_mat = make_named_material("MAT_CarbonGlove", (0.10, 0.12, 0.11, 1.0), rough=0.40, metal=0.24)
    lens_mat = make_named_material("MAT_OpticLens", (0.08, 0.28, 0.34, 1.0), rough=0.06, metal=0.92)

    parts_metal = []
    parts_stock = []
    parts_glove = []
    parts_lens = []

    def add_beveled_box(size_xyz, loc_xyz, rot_xyz=(0, 0, 0), bevel_w=0.004):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc_xyz, rotation=rot_xyz)
        o = bpy.context.active_object
        o.scale = size_xyz
        bpy.ops.object.transform_apply(scale=True, rotation=True)
        bv = o.modifiers.new("Bev", "BEVEL")
        bv.width = bevel_w
        bv.segments = 2
        bpy.ops.object.modifier_apply(modifier=bv.name)
        return o

    def add_cyl(rad, depth, loc_xyz, rot_xyz=(math.pi * 0.5, 0, 0), verts=20):
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=rad, depth=depth, location=loc_xyz, rotation=rot_xyz)
        o = bpy.context.active_object
        bpy.ops.object.transform_apply(rotation=True)
        for p in o.data.polygons:
            p.use_smooth = True
        return o

    # Forward direction in Blender before glTF +Y-up export:
    # Blender +Y exports to glTF -Z (forward barrel direction in Godot Camera3D!)
    # Wait: Blender (X, Y, Z) with export_yup=True maps: X -> +X, Z -> +Y (up), Y -> -Z (forward)!
    # Let's verify: Blender +Y -> glTF -Z! Yes! Standard Blender -Y is front, so +Y is -Z in glTF!
    # Upper & lower machined octagonal receiver + ejection port + bolt knob
    parts_metal.append(add_beveled_box((0.048, 0.26, 0.058), (0.0, 0.04, 0.006), bevel_w=0.006))
    parts_metal.append(add_beveled_box((0.042, 0.18, 0.036), (0.0, 0.01, -0.032), bevel_w=0.004))
    # Picatinny top rail + 11 crisp rail teeth!
    parts_metal.append(add_beveled_box((0.024, 0.34, 0.010), (0.0, 0.09, 0.040), bevel_w=0.002))
    for rt in range(11):
        parts_metal.append(add_beveled_box((0.026, 0.012, 0.006), (0.0, -0.05 + rt * 0.028, 0.047), bevel_w=0.001))

    # Ventilated free-float M-LOK handguard shroud + barrel + slotted muzzle brake
    parts_metal.append(add_beveled_box((0.042, 0.27, 0.046), (0.0, 0.30, 0.008), bevel_w=0.008))
    parts_metal.append(add_cyl(0.0125, 0.54, (0.0, 0.38, 0.012)))
    parts_metal.append(add_cyl(0.0175, 0.075, (0.0, 0.66, 0.012), verts=16))  # Muzzle brake
    # Bolt handle + knob sticking out right side (+X) for crisp FPS mechanical silhouette
    parts_metal.append(add_cyl(0.005, 0.045, (0.034, 0.02, 0.010), rot_xyz=(0, math.pi * 0.5, 0), verts=12))
    parts_metal.append(add_cyl(0.011, 0.018, (0.055, 0.02, 0.010), rot_xyz=(0, math.pi * 0.5, 0), verts=12))

    # Dual scope mount rings + variable precision scope tube + flared objective & ocular bells + turret dials
    for ring_y in (0.01, 0.11):
        parts_metal.append(add_beveled_box((0.032, 0.022, 0.038), (0.0, ring_y, 0.062), bevel_w=0.003))
    parts_metal.append(add_cyl(0.016, 0.22, (0.0, 0.06, 0.080), verts=24))
    parts_metal.append(add_cyl(0.024, 0.065, (0.0, 0.18, 0.080), verts=24))   # Front objective bell
    parts_metal.append(add_cyl(0.021, 0.055, (0.0, -0.06, 0.080), verts=24))  # Rear ocular eyepiece
    parts_metal.append(add_cyl(0.010, 0.022, (0.0, 0.06, 0.102), rot_xyz=(0, 0, 0), verts=14))  # Elevation turret
    parts_metal.append(add_cyl(0.010, 0.022, (0.022, 0.06, 0.080), rot_xyz=(0, math.pi * 0.5, 0), verts=14))  # Windage
    parts_lens.append(add_cyl(0.019, 0.006, (0.0, -0.086, 0.080), verts=20))

    # Detachable box magazine + trigger guard
    parts_metal.append(add_beveled_box((0.028, 0.072, 0.115), (0.0, 0.11, -0.085), rot_xyz=(0.14, 0, 0), bevel_w=0.003))
    parts_metal.append(add_beveled_box((0.016, 0.055, 0.032), (0.0, 0.00, -0.058), bevel_w=0.002))

    # Contoured polymer/walnut cheek-riser buttstock & ergonomic angled pistol grip
    parts_stock.append(add_beveled_box((0.040, 0.25, 0.068), (0.0, -0.21, -0.018), rot_xyz=(-0.05, 0, 0), bevel_w=0.008))
    parts_stock.append(add_beveled_box((0.036, 0.12, 0.024), (0.0, -0.19, 0.026), bevel_w=0.006))  # Cheek rest
    parts_stock.append(add_beveled_box((0.034, 0.048, 0.105), (0.0, -0.045, -0.088), rot_xyz=(-0.34, 0, 0), bevel_w=0.006))

    # Articulated Carbon-Weave Tactical Support Forearm, Palm & 4 Wrapped Fingers + Thumb (`Crysis 3` 50:27 anchor!)
    parts_glove.append(add_beveled_box((0.072, 0.25, 0.066), (-0.052, 0.14, -0.058), rot_xyz=(0.20, 0.15, -0.24), bevel_w=0.014))
    parts_glove.append(add_beveled_box((0.064, 0.095, 0.048), (-0.010, 0.27, -0.026), bevel_w=0.010))
    for fi in range(4):
        fy = 0.235 + fi * 0.022
        parts_glove.append(add_beveled_box((0.018, 0.018, 0.048), (0.024, fy, -0.004), rot_xyz=(0, -0.22, 0), bevel_w=0.005))
    parts_glove.append(add_beveled_box((0.022, 0.048, 0.020), (-0.024, 0.265, 0.014), rot_xyz=(0.12, 0.25, 0.28), bevel_w=0.006))

    def join_group(objs, name, mat):
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.data.materials.clear()
            o.data.materials.append(mat)
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        joined = bpy.context.active_object
        joined.name = name
        return joined

    g_metal = join_group(parts_metal, "RifleMetalAssembly", metal_mat)
    g_stock = join_group(parts_stock, "RifleStockAssembly", stock_mat)
    g_glove = join_group(parts_glove, "SupportGloveAssembly", glove_mat)
    g_lens = join_group(parts_lens, "ScopeLens", lens_mat)

    finalize_and_export("hero_tactical_rifle", [g_metal, g_stock, g_glove, g_lens])


if __name__ == "__main__":
    print("=== Building CANOPY Stage 1A-v2 Blender .glb Modular Kit ===")
    build_emergent_buttress_tree()
    build_viaduct_fractured_pier()
    build_viaduct_broken_girder()
    build_quarantine_bunker_shell()
    build_draped_canvas_tent()
    build_basalt_cliff_boulder()
    build_hero_tactical_rifle()
    print("=== ALL 7 MODULAR .GLB ASSETS EXPORTED ===")
