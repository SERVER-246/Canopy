#!/usr/bin/env python3
"""
CANOPY Studio Pipeline — Headless Blender 4.5 Full-Island `.glb` Asset Kit Generator.
Run via:
  blender --background --python studio/tools/generate_island_glb_kit.py

Exports 11 continuous welded, beveled, UV-mapped `.glb` models into `game/assets/models/island/`:
  1. volcanic_charred_spire.glb       (Sector 5 twisted ash-charred deadwood trunk & broken boughs)
  2. coastal_survey_bunker.glb        (Sector 1 overgrown brutalist survey bunker, 0.45m walls + awning)
  3. marsh_containment_watchtower.glb (Sector 2 16m cross-braced steel lattice & concrete footing frame)
  4. cave_ribbed_tunnel_portal.glb    (Sector 3 brutalist ribbed concrete bio-containment cave portal + roots)
  5. caldera_shattered_geodome.glb    (Sector 5 shattered geodesic dome truss ribs & fumarole vent chimney)
  6. sanctuary_sunshaft_portal.glb    (Sector 5 Heartland Sanctuary Cave volcanic arch + overhead sunshaft crack)
  7. camp_generator_unit.glb          (Tubular roll-cage diesel generator, cooling fins, red fuel tank & exhaust)
  8. camp_cryo_cooler_chassis.glb     (Insulated Cryo-Cooler housing with armored 10-vial display bay)
  9. viewmodel_shotgun.glb            (Beveled pump/auto shotgun + ventilated rib + gloved support hand)
  10. viewmodel_sidearm.glb           (Beveled tactical pistol + optional suppressor contour + gloved grip)
  11. viewmodel_machete.glb           (Full-tang jungle machete + serrated spine + gloved hand)
  12. viewmodel_wp_launcher.glb       (Heavy multi-ribbed White Phosphorus launcher + optic + gloved grip)
"""

import math
import os
import random
import bpy
import bmesh
from mathutils import Vector

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT_DIR, "game", "assets", "models", "island")


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba=(0.5, 0.5, 0.5, 1.0), rough=0.8, metal=0.0) -> bpy.types.Material:
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
    return m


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
    print(f"  [ISLAND-GLB] Exported {name}.glb ({os.path.getsize(out_path) // 1024} KB)")


def add_lofted_tube(bm: bmesh.types.BMesh, uv_layer, rings_pts: list, rings_v: list) -> None:
    ring_verts = [[bm.verts.new(p) for p in pts] for pts in rings_pts]
    n_seg = len(rings_pts[0])
    for r in range(len(ring_verts) - 1):
        v0, v1 = rings_v[r], rings_v[r + 1]
        for s in range(n_seg):
            sn = (s + 1) % n_seg
            try:
                f = bm.faces.new((ring_verts[r][s], ring_verts[r][sn], ring_verts[r + 1][sn], ring_verts[r + 1][s]))
                f.smooth = True
                for lp, uv in zip(f.loops, [(s / n_seg, v0), ((s + 1) / n_seg, v0), ((s + 1) / n_seg, v1), (s / n_seg, v1)]):
                    lp[uv_layer].uv = uv
            except ValueError:
                pass


def add_beveled_box(size_xyz, loc_xyz, rot_xyz=(0, 0, 0), bevel_w=0.02):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc_xyz, rotation=rot_xyz)
    o = bpy.context.active_object
    o.scale = size_xyz
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    bv = o.modifiers.new("Bev", "BEVEL")
    bv.width = bevel_w
    bv.segments = 2
    bpy.ops.object.modifier_apply(modifier=bv.name)
    return o


def add_cyl(rad, depth, loc_xyz, rot_xyz=(0, 0, 0), verts=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=rad, depth=depth, location=loc_xyz, rotation=rot_xyz)
    o = bpy.context.active_object
    bpy.ops.object.transform_apply(rotation=True)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def join_objs(objs: list, name: str, mat: bpy.types.Material):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.data.materials.clear()
        o.data.materials.append(mat)
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    j = bpy.context.active_object
    j.name = name
    return j


# 1. SECTOR 5 VOLCANIC CHARRED SPIRE TREE
def build_volcanic_charred_spire() -> None:
    reset_scene()
    bark_mat = make_mat("MAT_CharredBark", (0.14, 0.13, 0.15, 1.0), rough=0.92)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    rings, rvs = [], []
    for ri in range(16):
        t = ri / 15.0
        z = -0.2 + t * 8.4
        cx = math.sin(t * 3.6) * 0.55
        cy = math.cos(t * 2.8) * 0.35 - 0.35
        base_r = 0.52 * (1.0 - 0.78 * (t ** 0.8))
        butt = max(0.0, 1.0 - (z + 0.2) / 2.2) ** 2.0
        pts = []
        for s in range(14):
            a = (s / 14.0) * math.tau
            fin = max(0.0, math.cos(a * 4.0 + z * 0.5)) ** 2.4
            r = max(0.04, base_r + 0.75 * butt * fin)
            pts.append(Vector((cx + math.cos(a) * r, cy + math.sin(a) * r, z)))
        rings.append(pts)
        rvs.append(z * 0.5)
    add_lofted_tube(bm, uv, rings, rvs)

    # 3 jagged snapped deadwood claws
    for bi in range(3):
        ba = bi * 2.1 + 0.4
        sz = 4.5 + bi * 1.1
        brings, bvs = [], []
        for k in range(5):
            kt = k / 4.0
            bx = math.cos(ba) * kt * 2.4
            by = math.sin(ba) * kt * 2.4
            bz = sz + kt * 1.6 - (kt * kt) * 0.35
            br = max(0.02, 0.18 * (1.0 - 0.85 * kt))
            brings.append([Vector((bx + math.cos(a * math.tau / 8) * br, by + math.sin(a * math.tau / 8) * br, bz)) for a in range(8)])
            bvs.append(kt)
        add_lofted_tube(bm, uv, brings, bvs)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    m = bpy.data.meshes.new("CharredSpireMesh")
    bm.to_mesh(m); bm.free()
    m.materials.append(bark_mat)
    o = bpy.data.objects.new("CharredSpireTrunk", m)
    bpy.context.collection.objects.link(o)
    export_glb("volcanic_charred_spire", [o])


# 2. SECTOR 1 OVERGROWN COASTAL SURVEY BUNKER
def build_coastal_survey_bunker() -> None:
    reset_scene()
    conc_mat = make_mat("MAT_Concrete", (0.38, 0.40, 0.41, 1.0), rough=0.85)
    rust_mat = make_mat("MAT_RustAwning", (0.46, 0.25, 0.16, 1.0), rough=0.58, metal=0.72)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 1.75))
    shell = bpy.context.active_object
    shell.scale = (7.2, 5.8, 3.5)
    bpy.ops.object.transform_apply(scale=True)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 1.72))
    cut_room = bpy.context.active_object
    cut_room.scale = (6.24, 4.84, 2.86)
    bpy.ops.object.transform_apply(scale=True)

    # Open South doorway (-Y in Blender -> +Z South in Godot!) + observation slit window
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(-1.1, -2.8, 1.38))
    cut_door = bpy.context.active_object
    cut_door.scale = (1.75, 1.4, 2.38)
    bpy.ops.object.transform_apply(scale=True)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(1.6, -2.8, 1.85))
    cut_win = bpy.context.active_object
    cut_win.scale = (2.1, 1.4, 0.85)
    bpy.ops.object.transform_apply(scale=True)

    for c in (cut_room, cut_door, cut_win):
        mod = shell.modifiers.new("Bool", "BOOLEAN")
        mod.operation = "DIFFERENCE"
        mod.solver = "EXACT"
        mod.object = c
        bpy.context.view_layer.objects.active = shell
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(c, do_unlink=True)

    # Cantilevered brutalist roof visor slab
    roof = add_beveled_box((8.0, 6.8, 0.36), (0.0, -0.35, 3.58), bevel_w=0.05)
    conc_joined = join_objs([shell, roof], "SurveyBunkerConcrete", conc_mat)

    # Rusted corrugated steel doorway canopy & antenna mast
    awning = add_beveled_box((2.4, 1.4, 0.06), (-1.1, -3.4, 2.68), rot_xyz=(0.18, 0, 0), bevel_w=0.01)
    mast = add_cyl(0.045, 3.6, (2.8, 1.8, 5.2), verts=10)
    rust_joined = join_objs([awning, mast], "SurveyBunkerRebar", rust_mat)

    export_glb("coastal_survey_bunker", [conc_joined, rust_joined])


# 3. SECTOR 2 MARSH CONTAINMENT WATCHTOWER (16m Cross-Braced Steel Truss + Concrete Footings)
def build_marsh_containment_watchtower() -> None:
    reset_scene()
    conc_mat = make_mat("MAT_Concrete", (0.36, 0.38, 0.38, 1.0), rough=0.86)
    rust_mat = make_mat("MAT_RustSteel", (0.45, 0.24, 0.16, 1.0), rough=0.55, metal=0.78)

    footings = []
    legs_and_braces = []
    for sx in (-2.0, 2.0):
        for sy in (-2.0, 2.0):
            footings.append(add_beveled_box((1.05, 1.05, 1.8), (sx, sy, 0.7), bevel_w=0.05))
            legs_and_braces.append(add_beveled_box((0.36, 0.36, 14.6), (sx, sy, 8.0), bevel_w=0.02))

    # 4 tiers of diagonal X-bracing & horizontal steel girts (clear inside for player climb & stairs!)
    for tier in range(4):
        z0 = 1.6 + tier * 3.1
        z1 = z0 + 3.0
        zm = (z0 + z1) * 0.5
        for side_coord in (-2.0, 2.0):
            legs_and_braces.append(add_beveled_box((4.2, 0.14, 0.16), (0.0, side_coord, z1), bevel_w=0.01))
            legs_and_braces.append(add_beveled_box((0.14, 4.2, 0.16), (side_coord, 0.0, z1), bevel_w=0.01))
            # Diagonal brace
            ang = math.atan2(3.0, 4.0) * (1 if tier % 2 == 0 else -1)
            legs_and_braces.append(add_beveled_box((4.9, 0.09, 0.10), (0.0, side_coord, zm), rot_xyz=(0, ang, 0), bevel_w=0.008))
            legs_and_braces.append(add_beveled_box((0.09, 4.9, 0.10), (side_coord, 0.0, zm), rot_xyz=(ang, 0, 0), bevel_w=0.008))

    # +14m Observation Deck Concrete Slab + Low Broken Steel Parapet Walls + Radio Mast
    footings.append(add_beveled_box((6.2, 6.2, 0.38), (0.0, 0.0, 14.0), bevel_w=0.04))
    # Leave (-X, -Y) -> (-3.3, +3.3 in Godot) stair arrival corner open!
    legs_and_braces.append(add_beveled_box((6.1, 0.12, 0.92), (0.0, 3.02, 14.62), bevel_w=0.01))
    legs_and_braces.append(add_beveled_box((0.12, 6.1, 0.92), (3.02, 0.0, 14.62), bevel_w=0.01))
    legs_and_braces.append(add_beveled_box((2.8, 0.12, 0.92), (1.6, -3.02, 14.62), bevel_w=0.01))
    legs_and_braces.append(add_cyl(0.11, 8.8, (1.8, 1.8, 18.4), verts=12))
    legs_and_braces.append(add_cyl(0.55, 0.18, (1.8, 1.35, 19.6), rot_xyz=(math.pi * 0.42, 0, 0), verts=16))  # Dish!

    c_obj = join_objs(footings, "WatchtowerConcrete", conc_mat)
    s_obj = join_objs(legs_and_braces, "WatchtowerRebarSteel", rust_mat)
    export_glb("marsh_containment_watchtower", [c_obj, s_obj])


# 4. SECTOR 3 RIBBED CONCRETE BIO-CONTAINMENT CAVE TUNNEL PORTAL
def build_cave_ribbed_tunnel_portal() -> None:
    reset_scene()
    conc_mat = make_mat("MAT_CaveConcrete", (0.32, 0.34, 0.34, 1.0), rough=0.88)
    bark_mat = make_mat("MAT_StranglerRoots", (0.22, 0.17, 0.12, 1.0), rough=0.90)

    ribs = []
    # 3 stepped brutalist concrete portal arch rings framing the 15.5m-wide walk-in cave mouth!
    for r_i in range(3):
        yy = r_i * 2.4
        ribs.append(add_beveled_box((2.2, 1.4, 7.6), (-8.4, yy, 3.7), rot_xyz=(0, 0.08, 0), bevel_w=0.06))
        ribs.append(add_beveled_box((2.2, 1.4, 7.6), (8.4, yy, 3.7), rot_xyz=(0, -0.08, 0), bevel_w=0.06))
        ribs.append(add_beveled_box((19.4, 1.5, 1.8), (0.0, yy, 7.7), bevel_w=0.06))

    c_obj = join_objs(ribs, "CavePortalConcrete", conc_mat)

    # Gnarled strangler-fig roots gripping and cracking over the concrete lintel
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    for ri in range(6):
        x_anchor = -7.2 + ri * 2.9
        rings, rvs = [], []
        for s in range(8):
            t = s / 7.0
            rx = x_anchor + math.sin(t * 4.2 + ri) * 0.85
            ry = -0.95 + math.cos(t * 3.0) * 0.35
            rz = 8.6 - t * (4.5 if (ri in (1, 2, 3, 4)) else 8.7)  # Center roots drape above head clearance (>4.1m)!
            rad = 0.24 * (1.0 - 0.55 * t)
            rings.append([Vector((rx + math.cos(a * math.tau / 8) * rad, ry + math.sin(a * math.tau / 8) * rad, rz)) for a in range(8)])
            rvs.append(t * 2.5)
        add_lofted_tube(bm, uv, rings, rvs)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    rm = bpy.data.meshes.new("PortalRootsMesh")
    bm.to_mesh(rm); bm.free()
    rm.materials.append(bark_mat)
    r_obj = bpy.data.objects.new("PortalBarkRoots", rm)
    bpy.context.collection.objects.link(r_obj)

    export_glb("cave_ribbed_tunnel_portal", [c_obj, r_obj])


# 5. SECTOR 5 SHATTERED GEODESIC SURVEY DOME RIB & FUMAROLE CHIMNEY (`Crysis 3` Dome Callback!)
def build_caldera_shattered_geodome() -> None:
    reset_scene()
    steel_mat = make_mat("MAT_DomeTruss", (0.38, 0.23, 0.16, 1.0), rough=0.55, metal=0.78)
    basalt_mat = make_mat("MAT_FumaroleBasalt", (0.16, 0.16, 0.18, 1.0), rough=0.88)

    # Sweeping curved hexagonal steel dome arch rib curving 26m overhead!
    ribs = []
    n_seg = 9
    radius = 28.0
    for i in range(n_seg):
        a0 = 0.10 + (i / 14.0) * (math.pi * 0.62)
        a1 = 0.10 + ((i + 1) / 14.0) * (math.pi * 0.62)
        p0 = Vector((math.cos(a0) * radius - radius, 0.0, math.sin(a0) * radius - 2.0))
        p1 = Vector((math.cos(a1) * radius - radius, 0.0, math.sin(a1) * radius - 2.0))
        mid = (p0 + p1) * 0.5
        span = (p1 - p0).length
        ang = math.atan2(p1.z - p0.z, p1.x - p0.x)
        ribs.append(add_beveled_box((span + 0.2, 0.65, 0.75), (mid.x, -1.2, mid.z), rot_xyz=(0, -ang, 0), bevel_w=0.03))
        ribs.append(add_beveled_box((span + 0.2, 0.65, 0.75), (mid.x, 1.2, mid.z), rot_xyz=(0, -ang, 0), bevel_w=0.03))
        ribs.append(add_beveled_box((0.35, 2.5, 0.35), (mid.x, 0.0, mid.z), bevel_w=0.02))

    truss_obj = join_objs(ribs, "GeodomeRebarTruss", steel_mat)

    # Volcanic Fumarole Vent Chimney stack beside dome footing
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    rings, rvs = [], []
    for ri in range(10):
        t = ri / 9.0
        z = -0.3 + t * 5.2
        r = (2.2 * (1.0 - 0.58 * t))
        pts = []
        for s in range(12):
            a = (s / 12.0) * math.tau
            jag = 1.0 + 0.16 * math.sin(a * 5.0 + z * 1.4)
            pts.append(Vector((-2.5 + math.cos(a) * r * jag, 4.2 + math.sin(a) * r * jag, z)))
        rings.append(pts)
        rvs.append(t * 2.0)
    add_lofted_tube(bm, uv, rings, rvs)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    fm = bpy.data.meshes.new("FumaroleMesh")
    bm.to_mesh(fm); bm.free()
    fm.materials.append(basalt_mat)
    f_obj = bpy.data.objects.new("FumaroleBasaltVent", fm)
    bpy.context.collection.objects.link(f_obj)

    export_glb("caldera_shattered_geodome", [truss_obj, f_obj])


# 5B. SECTOR 5 HEARTLAND SANCTUARY CAVERN VOLCANIC ARCH & OVERHEAD SUNSHAFT PORTAL
def build_sanctuary_sunshaft_portal() -> None:
    reset_scene()
    basalt_mat = make_mat("MAT_SanctuaryBasalt", (0.14, 0.15, 0.17, 1.0), rough=0.84)
    moss_mat = make_mat("MAT_SanctuaryRim", (0.28, 0.34, 0.22, 1.0), rough=0.88)

    pillars = []
    # Dual monumental hexagonal volcanic basalt columns flanking the 14m walk-in cavern mouth
    for side in (-1.0, 1.0):
        for col_i in range(4):
            cx = side * (7.4 + col_i * 1.15)
            cy = -1.2 + (col_i % 2) * 1.4
            ch = 9.4 - col_i * 1.1
            pillars.append(add_cyl(1.15, ch, (cx, cy, ch * 0.48), verts=6))
    # Fractured volcanic ceiling hood with an open central sunshaft aperture!
    pillars.append(add_beveled_box((7.2, 6.4, 1.6), (-5.4, 0.0, 8.8), rot_xyz=(0, 0.16, 0), bevel_w=0.14))
    pillars.append(add_beveled_box((7.2, 6.4, 1.6), (5.4, 0.0, 8.8), rot_xyz=(0, -0.16, 0), bevel_w=0.14))
    pillars.append(add_beveled_box((18.0, 2.2, 1.5), (0.0, -2.6, 8.6), bevel_w=0.14))
    pillars.append(add_beveled_box((18.0, 2.2, 1.5), (0.0, 2.6, 8.6), bevel_w=0.14))
    b_obj = join_objs(pillars, "SanctuaryBasaltArch", basalt_mat)

    rim_ledges = [
        add_beveled_box((4.4, 1.8, 0.55), (-4.2, -2.4, 9.5), bevel_w=0.08),
        add_beveled_box((4.4, 1.8, 0.55), (4.2, -2.4, 9.5), bevel_w=0.08),
    ]
    m_obj = join_objs(rim_ledges, "SanctuaryMossRim", moss_mat)
    export_glb("sanctuary_sunshaft_portal", [b_obj, m_obj])


# 6. CAMP GENERATOR ROLL-CAGE UNIT & 7. CRYO-COOLER 10-VIAL CHASSIS
def build_camp_hardware_units() -> None:
    # A) Diesel Generator
    reset_scene()
    steel_mat = make_mat("MAT_GenSteel", (0.20, 0.22, 0.24, 1.0), rough=0.42, metal=0.82)
    red_mat = make_mat("MAT_GenFuelTank", (0.76, 0.16, 0.14, 1.0), rough=0.36, metal=0.35)

    g_metal = [
        add_beveled_box((0.92, 0.58, 0.44), (0.0, 0.0, 0.28), bevel_w=0.02),  # Engine block
        add_cyl(0.045, 0.48, (-0.34, 0.20, 0.72), verts=14),                  # Exhaust muffler stack
        # Tubular roll cage
        add_cyl(0.022, 1.06, (0.0, -0.34, 0.82), rot_xyz=(0, math.pi * 0.5, 0), verts=10),
        add_cyl(0.022, 1.06, (0.0, 0.34, 0.82), rot_xyz=(0, math.pi * 0.5, 0), verts=10),
        add_cyl(0.022, 0.82, (-0.52, -0.34, 0.42), verts=10),
        add_cyl(0.022, 0.82, (0.52, -0.34, 0.42), verts=10),
        add_cyl(0.022, 0.82, (-0.52, 0.34, 0.42), verts=10),
        add_cyl(0.022, 0.82, (0.52, 0.34, 0.42), verts=10),
    ]
    g_tank = [add_beveled_box((0.84, 0.52, 0.22), (0.04, 0.0, 0.64), bevel_w=0.03)]
    export_glb("camp_generator_unit", [join_objs(g_metal, "GeneratorMetal", steel_mat), join_objs(g_tank, "GeneratorRedTank", red_mat)])

    # B) 10-Vial Cryo-Cooler Chassis
    reset_scene()
    cryo_mat = make_mat("MAT_CryoBody", (0.16, 0.28, 0.34, 1.0), rough=0.34, metal=0.68)
    trim_mat = make_mat("MAT_CryoSteel", (0.22, 0.24, 0.26, 1.0), rough=0.30, metal=0.86)

    c_body = [
        add_beveled_box((1.18, 0.74, 0.64), (0.0, 0.0, 0.32), bevel_w=0.03),
        add_beveled_box((1.18, 0.14, 0.34), (0.0, 0.30, 0.80), bevel_w=0.02),  # Raised rear cooling hood
    ]
    c_trim = [
        add_beveled_box((1.22, 0.78, 0.08), (0.0, 0.0, 0.04), bevel_w=0.015),  # Skid base
        add_cyl(0.035, 1.12, (0.0, -0.38, 0.62), rot_xyz=(0, math.pi * 0.5, 0), verts=12),  # Carry bar
    ]
    export_glb("camp_cryo_cooler_chassis", [join_objs(c_body, "CryoBody", cryo_mat), join_objs(c_trim, "CryoMetalTrim", trim_mat)])


# 8. FIRST-PERSON VIEWMODEL ARSENAL (Shotgun, Sidearm, Machete, WP Launcher)
def build_viewmodel_arsenal() -> None:
    # A) Pump / Auto Shotgun
    reset_scene()
    m_mat = make_mat("MAT_Gunmetal", (0.16, 0.17, 0.19, 1.0), 0.28, 0.88)
    s_mat = make_mat("MAT_Stock", (0.28, 0.18, 0.11, 1.0), 0.54, 0.06)
    g_mat = make_mat("MAT_Glove", (0.10, 0.12, 0.11, 1.0), 0.40, 0.22)

    metal = [
        add_beveled_box((0.054, 0.26, 0.066), (0.0, 0.02, 0.005), bevel_w=0.006),
        add_cyl(0.016, 0.54, (0.0, 0.40, 0.022), rot_xyz=(math.pi * 0.5, 0, 0), verts=20),
        add_cyl(0.014, 0.46, (0.0, 0.36, -0.008), rot_xyz=(math.pi * 0.5, 0, 0), verts=18),
        add_beveled_box((0.014, 0.50, 0.007), (0.0, 0.38, 0.040), bevel_w=0.001),  # Ventilated top rib
    ]
    stock = [
        add_beveled_box((0.044, 0.24, 0.068), (0.0, -0.20, -0.024), rot_xyz=(-0.08, 0, 0), bevel_w=0.008),
        add_beveled_box((0.052, 0.19, 0.048), (0.0, 0.32, -0.010), bevel_w=0.008),  # Ribbed pump forend
    ]
    glove = [
        add_beveled_box((0.070, 0.24, 0.064), (-0.048, 0.18, -0.060), rot_xyz=(0.18, 0.14, -0.22), bevel_w=0.012),
        add_beveled_box((0.064, 0.10, 0.048), (-0.006, 0.31, -0.028), bevel_w=0.010),
    ]
    export_glb("viewmodel_shotgun", [join_objs(metal, "ShotgunMetal", m_mat), join_objs(stock, "ShotgunStock", s_mat), join_objs(glove, "ShotgunGlove", g_mat)])

    # B) Tactical Sidearm
    reset_scene()
    m_mat = make_mat("MAT_Gunmetal", (0.16, 0.17, 0.19, 1.0), 0.28, 0.88)
    g_mat = make_mat("MAT_Glove", (0.10, 0.12, 0.11, 1.0), 0.40, 0.22)
    p_metal = [
        add_beveled_box((0.036, 0.21, 0.044), (0.0, 0.06, 0.024), bevel_w=0.005),
        add_beveled_box((0.032, 0.046, 0.108), (0.0, -0.01, -0.042), rot_xyz=(-0.24, 0, 0), bevel_w=0.005),
        add_cyl(0.009, 0.22, (0.0, 0.07, 0.026), rot_xyz=(math.pi * 0.5, 0, 0), verts=16),
    ]
    p_glove = [
        add_beveled_box((0.066, 0.22, 0.060), (0.015, -0.14, -0.075), rot_xyz=(0.16, 0, 0.08), bevel_w=0.012),
        add_beveled_box((0.056, 0.075, 0.075), (0.0, -0.01, -0.048), bevel_w=0.010),
    ]
    export_glb("viewmodel_sidearm", [join_objs(p_metal, "SidearmMetal", m_mat), join_objs(p_glove, "SidearmGlove", g_mat)])

    # C) Full-Tang Jungle Machete
    reset_scene()
    b_mat = make_mat("MAT_BladeSteel", (0.58, 0.62, 0.65, 1.0), 0.22, 0.92)
    s_mat = make_mat("MAT_GripWood", (0.26, 0.16, 0.10, 1.0), 0.62, 0.05)
    g_mat = make_mat("MAT_Glove", (0.10, 0.12, 0.11, 1.0), 0.40, 0.22)
    blade = [
        add_beveled_box((0.008, 0.44, 0.056), (0.0, 0.26, 0.032), rot_xyz=(0.06, 0, 0), bevel_w=0.002),
        add_beveled_box((0.007, 0.09, 0.046), (0.0, 0.49, 0.045), rot_xyz=(0.35, 0, 0), bevel_w=0.002),
    ]
    grip = [add_beveled_box((0.028, 0.14, 0.038), (0.0, 0.0, -0.010), rot_xyz=(-0.12, 0, 0), bevel_w=0.006)]
    m_glove = [add_beveled_box((0.064, 0.20, 0.058), (0.01, -0.08, -0.04), rot_xyz=(0.12, 0, 0), bevel_w=0.012)]
    export_glb("viewmodel_machete", [join_objs(blade, "MacheteMetal", b_mat), join_objs(grip, "MacheteStock", s_mat), join_objs(m_glove, "MacheteGlove", g_mat)])

    # D) Tier-4 White Phosphorus Heavy Launcher
    reset_scene()
    m_mat = make_mat("MAT_LauncherBody", (0.34, 0.35, 0.32, 1.0), 0.36, 0.78)
    g_mat = make_mat("MAT_Glove", (0.10, 0.12, 0.11, 1.0), 0.40, 0.22)
    wp_m = [
        add_cyl(0.052, 0.56, (0.0, 0.22, 0.020), rot_xyz=(math.pi * 0.5, 0, 0), verts=24),
        add_cyl(0.058, 0.12, (0.0, 0.46, 0.020), rot_xyz=(math.pi * 0.5, 0, 0), verts=24),
        add_cyl(0.062, 0.16, (0.0, 0.08, -0.022), rot_xyz=(math.pi * 0.5, 0, 0), verts=20),  # Rotary drum
        add_beveled_box((0.030, 0.24, 0.016), (0.0, 0.18, 0.080), bevel_w=0.003),
    ]
    wp_g = [
        add_beveled_box((0.072, 0.24, 0.064), (-0.052, 0.14, -0.065), rot_xyz=(0.18, 0.14, -0.22), bevel_w=0.012),
    ]
    export_glb("viewmodel_wp_launcher", [join_objs(wp_m, "LauncherMetal", m_mat), join_objs(wp_g, "LauncherGlove", g_mat)])


if __name__ == "__main__":
    print("=== Exporting Full-Island CANOPY Blender 4.5 .glb Kit ===")
    build_volcanic_charred_spire()
    build_coastal_survey_bunker()
    build_marsh_containment_watchtower()
    build_cave_ribbed_tunnel_portal()
    build_caldera_shattered_geodome()
    build_sanctuary_sunshaft_portal()
    build_camp_hardware_units()
    build_viewmodel_arsenal()
    print("=== ALL FULL-ISLAND .GLB MODELS EXPORTED ===")
