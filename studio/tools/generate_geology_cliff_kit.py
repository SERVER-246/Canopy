#!/usr/bin/env python3
"""
CANOPY Pelagus 2.0 — Headless Blender 4.5 Sculpted Geological Cliff, Cave Hood & Micro-Site `.glb` Generator.
Run via:
  blender --background --python studio/tools/generate_geology_cliff_kit.py

Exports 8 planar-fractured, beveled, UV-mapped `.glb` models into `game/assets/models/geology/`:
  1. coastal_sea_cliff_45m.glb       (44m x 46m craggy layered Pacific sea-cliff wall with wave-undercut base)
  2. coastal_sea_arch_stack.glb      (32m natural wave-carved coastal rock arch & sea-stack monolith)
  3. canyon_cliff_escarpment_28m.glb (30m x 28m stepped gorge/waterfall cliff wall replacing ALL BoxMesh ravine bricks!)
  4. cliff_embedded_cave_hood.glb    (48m x 34m x 38m mountain cliff formation with front cavern mouth burying caves in real rock!)
  5. columnar_basalt_lava_bridge.glb (18m natural fractured hexagonal basalt column arch spanning molten lava channels)
  6. angular_jungle_outcrop.glb      (Sharp planar fractured boulder outcrop with -1.8m buried ground skirt)
  7. beached_rusted_barge.glb        (16m hull-breached rusted coastal research/cargo boat for Crysis shoreline micro-sites)
  8. zipline_steel_pylon.glb         (4.5m brutalist A-frame steel survey cable pylon + pulley for 5 SurveyZipline descents)
"""

import math
import os
import random
import bpy
import bmesh
from mathutils import Vector

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT_DIR, "game", "assets", "models", "geology")


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba=(0.30, 0.31, 0.32, 1.0), rough=0.86, metal=0.0) -> bpy.types.Material:
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
    return m


def finalize_bmesh_obj(bm: bmesh.types.BMesh, name: str, mat: bpy.types.Material, flat_planar: bool = False) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = not flat_planar
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def export_glb(name: str, objects: list) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        if obj.type == "MESH" and obj.data is not None:
            obj.data.name = obj.name
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        if obj.type == "MESH" and len(obj.data.uv_layers) == 0:
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.cube_project(cube_size=4.0)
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
    print(f"  [GEOLOGY-GLB] Exported {name}.glb ({os.path.getsize(out_path) // 1024} KB)")


def hash_noise(x: float, y: float, z: float, seed: int = 17) -> float:
    return (
        math.sin(x * 0.41 + z * 0.37 + seed) * 0.45
        + math.cos(y * 0.53 - x * 0.29 + seed * 1.7) * 0.35
        + math.sin((x + y + z) * 0.91 - seed * 0.6) * 0.20
    )


def build_grid_cliff_shell(
    bm: bmesh.types.BMesh,
    uv_layer,
    nx: int,
    nz: int,
    width: float,
    z_min: float,
    z_max: float,
    depth: float,
    profile_fn,
) -> None:
    """Builds a closed watertight sculpted cliff block with craggy front (+Y in Blender -> -Z/+Z in Godot) & back skirt."""
    front_grid = []
    back_grid = []
    for iz in range(nz + 1):
        tz = iz / nz
        z = z_min + tz * (z_max - z_min)
        f_row, b_row = [], []
        for ix in range(nx + 1):
            tx = ix / nx
            x = (tx - 0.5) * width
            fx, fy, fz = profile_fn(x, z, tx, tz)
            # Taper sides backward so adjacent cliff modules interlock cleanly into terrain!
            edge_pull = (abs(tx - 0.5) * 2.0) ** 2.4 * (depth * 0.42)
            fv = bm.verts.new(Vector((fx, fy - edge_pull, fz)))
            bv = bm.verts.new(Vector((fx * 0.94, -depth, fz)))
            f_row.append(fv)
            b_row.append(bv)
        front_grid.append(f_row)
        back_grid.append(b_row)

    def quad(v0, v1, v2, v3):
        try:
            f = bm.faces.new((v0, v1, v2, v3))
            for lp in f.loops:
                lp[uv_layer].uv = ((lp.vert.co.x + lp.vert.co.y) * 0.12, lp.vert.co.z * 0.12)
        except ValueError:
            pass

    for iz in range(nz):
        for ix in range(nx):
            quad(front_grid[iz][ix], front_grid[iz][ix + 1], front_grid[iz + 1][ix + 1], front_grid[iz + 1][ix])
            quad(back_grid[iz][ix + 1], back_grid[iz][ix], back_grid[iz + 1][ix], back_grid[iz + 1][ix + 1])
    # Top, bottom, left, right caps
    for ix in range(nx):
        quad(front_grid[nz][ix], front_grid[nz][ix + 1], back_grid[nz][ix + 1], back_grid[nz][ix])
        quad(back_grid[0][ix], back_grid[0][ix + 1], front_grid[0][ix + 1], front_grid[0][ix])
    for iz in range(nz):
        quad(back_grid[iz][0], front_grid[iz][0], front_grid[iz + 1][0], back_grid[iz + 1][0])
        quad(front_grid[iz][nx], back_grid[iz][nx], back_grid[iz + 1][nx], front_grid[iz + 1][nx])


# 1. 45M COASTAL SEA-CLIFF WALL
def build_coastal_sea_cliff_45m() -> None:
    reset_scene()
    rock_mat = make_mat("MAT_SeaCliffRock", (0.29, 0.31, 0.30, 1.0), rough=0.88)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")

    def prof(x, z, tx, tz):
        # Wave-undercut notch near sea level (z ~ 0..4m), stepped sedimentary terraces above, jagged crest!
        undercut = -2.8 * math.exp(-(((z - 1.5) / 3.8) ** 2))
        strata_step = math.floor(z / 6.2) * 0.55 + math.sin(z * 0.95) * 0.85
        fissure = -2.6 * (max(0.0, math.cos(x * 0.24 + math.sin(z * 0.08))) ** 4.0)
        buttress = 3.4 * (max(0.0, math.sin(x * 0.14 + 0.7)) ** 2.0) * (1.0 - tz * 0.35)
        crag = hash_noise(x * 0.35, 0.0, z * 0.35, 31) * 1.9
        crest_jag = math.sin(x * 0.32) * math.cos(x * 0.71) * 2.4 * (tz ** 3.0)
        fy = 4.5 + undercut - tz * 6.5 + strata_step * 0.35 + fissure + buttress + crag
        return x + hash_noise(x, z, 0, 11) * 0.7, fy, z + crest_jag

    build_grid_cliff_shell(bm, uv, nx=26, nz=18, width=44.0, z_min=-5.0, z_max=43.0, depth=16.0, profile_fn=prof)
    obj = finalize_bmesh_obj(bm, "SeaCliff_Rock", rock_mat)
    export_glb("coastal_sea_cliff_45m", [obj])


# 2. NATURAL COASTAL SEA-ARCH & SEA-STACK MONOLITH
def build_coastal_sea_arch_stack() -> None:
    reset_scene()
    rock_mat = make_mat("MAT_SeaArchRock", (0.28, 0.30, 0.29, 1.0), rough=0.88)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")

    # Swept rock arch tube from (-13, 0, -4) -> (0, 0, 17) -> (+13, 0, -4) + towering side pinnacle (+16, 1.5, 25)!
    rings, rvs = [], []
    n_arc = 18
    for i in range(n_arc):
        t = i / (n_arc - 1)
        ang = math.pi * (1.0 - t)
        cx = math.cos(ang) * 13.5
        cz = -4.5 + math.sin(ang) * 20.5
        cy = math.sin(t * math.pi * 2.0) * 1.2
        rad_xy = 5.4 - math.sin(t * math.pi) * 2.1
        rad_z = 3.8 - math.sin(t * math.pi) * 1.1
        # Tangent along arch
        tx = math.sin(ang) * 13.5
        tz = math.cos(ang) * 20.5
        t_vec = Vector((tx, 0.0, tz)).normalized()
        in_vec = Vector((-t_vec.z, 0.0, t_vec.x))
        pts = []
        for s in range(10):
            sa = (s / 10.0) * math.tau
            crag = 1.0 + 0.22 * hash_noise(cx + math.cos(sa) * 3.0, math.sin(sa) * 3.0, cz, 55)
            p = Vector((cx, cy, cz)) + in_vec * (math.cos(sa) * rad_z * crag) + Vector((0.0, math.sin(sa) * rad_xy * crag, 0.0))
            pts.append(p)
        rings.append(pts)
        rvs.append(t * 6.0)

    # Loft arch
    rv_grid = [[bm.verts.new(p) for p in r] for r in rings]
    for r in range(n_arc - 1):
        for s in range(10):
            sn = (s + 1) % 10
            try:
                f = bm.faces.new((rv_grid[r][s], rv_grid[r][sn], rv_grid[r + 1][sn], rv_grid[r + 1][s]))
                for lp in f.loops:
                    lp[uv].uv = (lp.vert.co.x * 0.12, lp.vert.co.z * 0.12)
            except ValueError:
                pass

    # Add jagged sea-stack pinnacle spire on the outer pier (+13.5, 0, -4 -> +25m!)
    p_rings = []
    for k in range(10):
        kt = k / 9.0
        pz = -4.5 + kt * 29.5
        pr = 5.8 * (1.0 - 0.78 * (kt ** 1.15))
        prow = []
        for s in range(9):
            sa = (s / 9.0) * math.tau
            crag = 1.0 + 0.24 * math.sin(sa * 3.0 + kt * 5.0)
            prow.append(bm.verts.new(Vector((13.5 + math.cos(sa) * pr * crag, 0.8 + math.sin(sa) * pr * 0.85 * crag, pz))))
        p_rings.append(prow)
    for r in range(9):
        for s in range(9):
            sn = (s + 1) % 9
            try:
                f = bm.faces.new((p_rings[r][s], p_rings[r][sn], p_rings[r + 1][sn], p_rings[r + 1][s]))
                for lp in f.loops:
                    lp[uv].uv = (lp.vert.co.x * 0.12, lp.vert.co.z * 0.12)
            except ValueError:
                pass

    obj = finalize_bmesh_obj(bm, "SeaArch_Rock", rock_mat)
    export_glb("coastal_sea_arch_stack", [obj])


# 3. 28M CANYON & WATERFALL CLIFF ESCARPMENT (Replaces ALL BoxMesh ravine strata bricks!)
def build_canyon_cliff_escarpment_28m() -> None:
    reset_scene()
    rock_mat = make_mat("MAT_CanyonCliffRock", (0.26, 0.28, 0.27, 1.0), rough=0.88)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")

    def prof(x, z, tx, tz):
        # Sharp horizontal sedimentary/basalt ledges + fractured vertical dihedral ribs
        terrace = math.sin(z * 0.65) * 1.15 - tz * 4.2
        rib = 2.4 * (abs(math.sin(x * 0.26 + 0.4)) ** 1.6) - 1.6 * (max(0.0, math.cos(x * 0.42)) ** 3.0)
        crag = hash_noise(x * 0.45, 0.0, z * 0.45, 73) * 1.35
        crest = math.sin(x * 0.35) * 1.5 * (tz ** 2.5)
        return x, 3.2 + terrace + rib + crag, z + crest

    build_grid_cliff_shell(bm, uv, nx=22, nz=14, width=30.0, z_min=-4.0, z_max=25.0, depth=12.0, profile_fn=prof)
    obj = finalize_bmesh_obj(bm, "CanyonCliff_Rock", rock_mat)
    export_glb("canyon_cliff_escarpment_28m", [obj])


# 4. CLIFF-EMBEDDED CAVE HOOD (`62m x 36m x 40m` natural jagged mountain cliff massif burying cave chambers!)
def build_cliff_embedded_cave_hood() -> None:
    reset_scene()
    rock_mat = make_mat("MAT_CaveMountainRock", (0.22, 0.23, 0.24, 1.0), rough=0.90)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")

    # Continuous sculpted mountain cliff shell over X in [-31..+31], Y_blender in [-18.5..+22], Z_blender in [-3.5..+31]
    # Front face (-Y in Blender -> +Z South in Godot) has a tight natural rock arch opening (|x| < 6.2m, z < 6.4m)
    # that wraps tightly around the brutalist/volcanic cave portal so ZERO interior BoxMesh walls/roof ever show!
    # Also preserves a 3.2m overhead skylight shaft at (0, +0.5, top) for Heartland Sanctuary's sunbeam!
    nx, ny = 28, 20
    top_grid = []
    for iy in range(ny + 1):
        ty = iy / ny
        y = -18.8 + ty * 41.0  # -18.8 (front +Z portal plane) -> +22.2 (back into mountain)
        row = []
        for ix in range(nx + 1):
            tx = ix / nx
            x = (tx - 0.5) * 62.0
            ax = abs(x)
            # Radial envelope so edges plunge smoothly (-3.5m) into surrounding terrain slopes!
            edge_x = min(1.0, ax / 30.5)
            edge_back = max(0.0, (y - 8.0) / 14.2)
            dome_env = max(0.0, 1.0 - (edge_x ** 2.1) - (edge_back ** 2.0))
            crag = hash_noise(x * 0.22, y * 0.22, dome_env * 6.0, 91) * 2.6 + math.sin(x * 0.48 + y * 0.31) * 1.1
            strata = math.sin((dome_env * 24.0 + crag) * 0.85) * 0.75

            base_h = -3.5 + (dome_env ** 0.68) * 32.5 + (crag + strata) * min(1.0, dome_env * 2.2)
            # Guarantee clearance over interior cave chamber (|x| < 14.5, y in [-16.5..+16.0] -> z >= 11.4m)!
            in_room = (1.0 - min(1.0, max(0.0, (ax - 13.5) / 5.0))) * (1.0 - min(1.0, max(0.0, (abs(y + 0.5) - 15.5) / 4.5)))
            if in_room > 0.05:
                base_h = max(base_h, 11.4 + in_room * 9.5 + abs(crag) * 0.8)

            # Front portal arch cutout on the very front rows (y < -15.2, |x| < 6.4m):
            if y < -15.0 and ax < 8.5:
                arch_t = max(0.0, 1.0 - (ax / 6.6) ** 2.0)
                portal_arch_z = 6.35 * arch_t + 0.2
                front_w = max(0.0, (-15.0 - y) / 3.8)
                base_h = base_h * (1.0 - front_w) + max(portal_arch_z, base_h * 0.32 if ax < 6.2 else -2.5) * front_w
                if iy == 0:
                    base_h = portal_arch_z if ax <= 6.4 else -3.5
            elif iy == 0 or iy == ny or ix == 0 or ix == nx:
                base_h = -3.5

            row.append(bm.verts.new(Vector((x, y, base_h))))
        top_grid.append(row)

    for iy in range(ny):
        for ix in range(nx):
            # Leave central 3.5m skylight hole open at top center (|x| < 2.8, |y - 0.5| < 2.8) for Sanctuary sunbeam!
            cx_m = ((ix + 0.5) / nx - 0.5) * 62.0
            cy_m = -18.8 + ((iy + 0.5) / ny) * 41.0
            if abs(cx_m) < 2.6 and abs(cy_m - 0.5) < 2.6:
                continue
            v00 = top_grid[iy][ix]
            v10 = top_grid[iy][ix + 1]
            v11 = top_grid[iy + 1][ix + 1]
            v01 = top_grid[iy + 1][ix]
            try:
                f = bm.faces.new((v00, v10, v11, v01))
                for lp in f.loops:
                    lp[uv].uv = (lp.vert.co.x * 0.09, (lp.vert.co.y + lp.vert.co.z) * 0.09)
            except ValueError:
                pass

    obj = finalize_bmesh_obj(bm, "CaveHood_Rock", rock_mat, flat_planar=True)
    export_glb("cliff_embedded_cave_hood", [obj])


# 5. COLUMNAR BASALT LAVA LAND-BRIDGE (`18m` walkable rock arch + hexagonal basalt columns!)
def build_columnar_basalt_lava_bridge() -> None:
    reset_scene()
    rock_mat = make_mat("MAT_ColumnarBasalt", (0.18, 0.18, 0.20, 1.0), rough=0.84)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")

    # Walkable arched basalt slab deck spanning X in [-9.2..+9.2], width Y in [-2.6..+2.6]
    nx, ny = 14, 5
    top_g, bot_g = [], []
    for iy in range(ny + 1):
        ty = iy / ny
        y = (ty - 0.5) * 5.2
        t_row, b_row = [], []
        for ix in range(nx + 1):
            tx = ix / nx
            x = (tx - 0.5) * 18.4
            arch_top = 1.65 * math.cos((tx - 0.5) * math.pi) - 0.15 + hash_noise(x * 0.6, y * 0.6, 0, 131) * 0.12
            in_span = 1.0 - min(1.0, (abs(tx - 0.5) * 2.0) ** 1.8)
            arch_bot = -2.2 + in_span * 2.65
            edge_crag = math.sin(x * 0.9) * 0.35 * (abs(ty - 0.5) * 2.0)
            t_row.append(bm.verts.new(Vector((x, y + edge_crag, arch_top))))
            b_row.append(bm.verts.new(Vector((x, y * 0.82, arch_bot))))
        top_g.append(t_row)
        bot_g.append(b_row)

    def quad(v0, v1, v2, v3):
        try:
            f = bm.faces.new((v0, v1, v2, v3))
            for lp in f.loops:
                lp[uv].uv = (lp.vert.co.x * 0.2, (lp.vert.co.y + lp.vert.co.z) * 0.2)
        except ValueError:
            pass

    for iy in range(ny):
        for ix in range(nx):
            quad(top_g[iy][ix], top_g[iy][ix + 1], top_g[iy + 1][ix + 1], top_g[iy + 1][ix])
            quad(bot_g[iy][ix + 1], bot_g[iy][ix], bot_g[iy + 1][ix], bot_g[iy + 1][ix + 1])
    for ix in range(nx):
        quad(top_g[0][ix + 1], top_g[0][ix], bot_g[0][ix], bot_g[0][ix + 1])
        quad(top_g[ny][ix], top_g[ny][ix + 1], bot_g[ny][ix + 1], bot_g[ny][ix])

    # Flanking hexagonal basalt columns at both bridge abutments!
    rng = random.Random(20270102)
    for side_s in [-1.0, 1.0]:
        for ci in range(7):
            cx = side_s * rng.uniform(5.8, 9.0)
            cy = rng.choice([-1.0, 1.0]) * rng.uniform(2.1, 3.2)
            ch = rng.uniform(1.1, 2.8)
            cr = rng.uniform(0.45, 0.72)
            bot_v = [bm.verts.new(Vector((cx + math.cos(s * math.tau / 6) * cr, cy + math.sin(s * math.tau / 6) * cr, -2.4))) for s in range(6)]
            top_v = [bm.verts.new(Vector((cx + math.cos(s * math.tau / 6) * cr, cy + math.sin(s * math.tau / 6) * cr, ch))) for s in range(6)]
            for s in range(6):
                sn = (s + 1) % 6
                quad(bot_v[s], bot_v[sn], top_v[sn], top_v[s])
            try:
                f = bm.faces.new(top_v)
                for lp in f.loops:
                    lp[uv].uv = (lp.vert.co.x * 0.25, lp.vert.co.y * 0.25)
            except ValueError:
                pass

    obj = finalize_bmesh_obj(bm, "BasaltBridge_Rock", rock_mat, flat_planar=True)
    export_glb("columnar_basalt_lava_bridge", [obj])


# 6. ANGULAR PLANAR JUNGLE OUTCROP (Replaces potato sphere boulders!)
def build_angular_jungle_outcrop() -> None:
    reset_scene()
    rock_mat = make_mat("MAT_JungleOutcropRock", (0.25, 0.27, 0.26, 1.0), rough=0.88)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")

    # 3 interlocking planar-sliced angular rock blocks with deep -1.6m buried skirt
    blocks = [
        (Vector((0.0, 0.0, 0.45)), Vector((1.85, 1.45, 1.55)), 0.2),
        (Vector((1.35, 0.55, 0.05)), Vector((1.25, 1.05, 1.05)), 1.4),
        (Vector((-1.15, -0.45, -0.15)), Vector((1.10, 1.15, 0.92)), 2.6),
    ]
    planes = [
        (Vector((0.72, 0.35, 0.58)).normalized(), 1.18),
        (Vector((-0.68, 0.48, 0.55)).normalized(), 1.15),
        (Vector((0.22, -0.82, 0.52)).normalized(), 1.12),
        (Vector((-0.45, -0.62, 0.64)).normalized(), 1.16),
        (Vector((0.08, 0.15, 0.98)).normalized(), 1.05),
    ]
    for center, scl, seed_a in blocks:
        ret = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.35)
        verts = ret["verts"]
        for nrm, dist in planes:
            rn = Vector((
                nrm.x * math.cos(seed_a) - nrm.y * math.sin(seed_a),
                nrm.x * math.sin(seed_a) + nrm.y * math.cos(seed_a),
                nrm.z,
            ))
            for v in verts:
                d = v.co.dot(rn)
                if d > dist:
                    v.co -= rn * (d - dist) * 0.88
        for v in verts:
            p = Vector((v.co.x * scl.x, v.co.y * scl.y, v.co.z * scl.z))
            if p.z < -0.2:
                p.z = p.z * 1.45 - 0.35  # Deep ground skirt!
            v.co = center + p

    for f in bm.faces:
        for lp in f.loops:
            lp[uv].uv = ((lp.vert.co.x + lp.vert.co.y) * 0.25, lp.vert.co.z * 0.25)

    obj = finalize_bmesh_obj(bm, "Outcrop_Rock", rock_mat, flat_planar=True)
    export_glb("angular_jungle_outcrop", [obj])


# 7. BEACHED RUSTED RESEARCH / CARGO BOAT (`16m` Crysis shoreline micro-site prop!)
def build_beached_rusted_barge() -> None:
    reset_scene()
    hull_mat = make_mat("MAT_BoatHullRust", (0.36, 0.21, 0.15, 1.0), rough=0.84, metal=0.45)
    cabin_mat = make_mat("MAT_BoatCabin", (0.58, 0.56, 0.50, 1.0), rough=0.78, metal=0.15)

    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")

    # Sculpted boat hull cross-sections from stern (y=-7.8m) to sharp raked bow (y=+8.2m)
    stations = [
        (-7.8, 2.25, 0.0, 2.1, 0.0),
        (-4.5, 2.65, -0.1, 2.2, 0.0),
        (0.0, 2.70, -0.15, 2.25, 0.0),
        (4.2, 2.15, 0.05, 2.45, 0.0),
        (7.0, 0.85, 0.45, 2.85, 0.0),
        (8.4, 0.12, 1.35, 3.15, 0.0),
    ]
    rings = []
    for sy, hw, keel_z, gun_z, _ in stations:
        pts = [
            Vector((0.0, sy, keel_z)),
            Vector((hw * 0.72, sy, keel_z + 0.42)),
            Vector((hw, sy, gun_z)),
            Vector((hw * 0.86, sy, gun_z - 0.55)),
            Vector((-hw * 0.86, sy, gun_z - 0.55)),
            Vector((-hw, sy, gun_z)),
            Vector((-hw * 0.72, sy, keel_z + 0.42)),
        ]
        rings.append([bm.verts.new(p) for p in pts])

    for r in range(len(rings) - 1):
        for s in range(7):
            sn = (s + 1) % 7
            try:
                f = bm.faces.new((rings[r][s], rings[r][sn], rings[r + 1][sn], rings[r + 1][s]))
                for lp in f.loops:
                    lp[uv].uv = (lp.vert.co.x * 0.2, lp.vert.co.y * 0.15)
            except ValueError:
                pass
    try:
        bm.faces.new(rings[0][::-1])
    except ValueError:
        pass
    hull_obj = finalize_bmesh_obj(bm, "Barge_HullRust", hull_mat)

    # Wheelhouse cabin + radar mast
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, -2.6, 2.75))
    cab = bpy.context.active_object
    cab.scale = (3.1, 3.6, 2.1)
    bpy.ops.object.transform_apply(scale=True)
    cab.data.materials.append(cabin_mat)
    cab.name = "Barge_CabinConcrete"

    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.11, depth=3.4, location=(0.0, -2.2, 4.8))
    mast = bpy.context.active_object
    mast.data.materials.append(hull_mat)
    mast.name = "Barge_MastRebar"

    export_glb("beached_rusted_barge", [hull_obj, cab, mast])


# 8. BRUTALIST STEEL SURVEY ZIPLINE PYLON (`4.5m` A-frame anchor + concrete footing + pulley!)
def build_zipline_steel_pylon() -> None:
    reset_scene()
    conc_mat = make_mat("MAT_PylonConcrete", (0.38, 0.39, 0.37, 1.0), rough=0.88)
    steel_mat = make_mat("MAT_PylonSteel", (0.32, 0.22, 0.16, 1.0), rough=0.52, metal=0.72)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.15))
    base = bpy.context.active_object
    base.scale = (2.1, 1.8, 0.7)
    bpy.ops.object.transform_apply(scale=True)
    base.data.materials.append(conc_mat)
    base.name = "Pylon_ConcreteBase"

    steel_parts = []
    for sx in [-0.72, 0.72]:
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=10,
            radius=0.09,
            depth=4.35,
            location=(sx * 0.55, 0.0, 2.35),
            rotation=(0.0, sx * 0.16, 0.0),
        )
        leg = bpy.context.active_object
        bpy.ops.object.transform_apply(rotation=True)
        steel_parts.append(leg)

    # Top crossbar + cable pulley wheel
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 4.35))
    bar = bpy.context.active_object
    bar.scale = (1.35, 0.26, 0.24)
    bpy.ops.object.transform_apply(scale=True)
    steel_parts.append(bar)

    bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.22, depth=0.14, location=(0.0, -0.22, 4.12), rotation=(0.0, math.pi * 0.5, 0.0))
    pulley = bpy.context.active_object
    bpy.ops.object.transform_apply(rotation=True)
    steel_parts.append(pulley)

    bpy.ops.object.select_all(action="DESELECT")
    for sp in steel_parts:
        sp.data.materials.clear()
        sp.data.materials.append(steel_mat)
        sp.select_set(True)
    bpy.context.view_layer.objects.active = steel_parts[0]
    bpy.ops.object.join()
    steel_obj = bpy.context.active_object
    steel_obj.name = "Pylon_SteelRebar"

    export_glb("zipline_steel_pylon", [base, steel_obj])


def main() -> None:
    print("=== Generating CANOPY Pelagus 2.0 8-Piece Sculpted Geological Cliff & Micro-Site `.glb` Kit ===")
    build_coastal_sea_cliff_45m()
    build_coastal_sea_arch_stack()
    build_canyon_cliff_escarpment_28m()
    build_cliff_embedded_cave_hood()
    build_columnar_basalt_lava_bridge()
    build_angular_jungle_outcrop()
    build_beached_rusted_barge()
    build_zipline_steel_pylon()
    print("=== All 8 Pelagus 2.0 Geological & Micro-Site `.glb` Models Exported Cleanly! ===")


if __name__ == "__main__":
    main()
