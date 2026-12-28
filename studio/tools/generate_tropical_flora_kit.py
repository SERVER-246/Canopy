#!/usr/bin/env python3
"""
CANOPY Pelagus 2.0 — Headless Blender 4.5 7-Species Tropical Rainforest Flora `.glb` Generator.
Run via:
  blender --background --python studio/tools/generate_tropical_flora_kit.py

Exports 7 organic multi-strata tropical plant `.glb` models into `game/assets/models/flora/`:
  1. cathedral_banyan_tree.glb     (16m fluted buttress banyan, aerial prop-roots, 15m interlocking multi-dome leaf crown)
  2. curved_coconut_palm.glb       (11.5m S-curved ringed trunk, coconut cluster, 15 arching pinnate palm fronds)
  3. coastal_pandanus_mangrove.glb (Stilt prop-root pyramid, forked branches, terminal tropical sword-leaf rosettes)
  4. broadleaf_banana_clump.glb    (3 wild banana pseudostems + 15 wide arching split banana paddle leaves)
  5. giant_tree_fern.glb           (3.8m fibrous cyathea trunk + 13 wide arching fern fronds)
  6. feathered_bamboo_clump.glb    (6 outward-arching nodal giant bamboo culms + 26 tiered feathery bamboo leaf sprays)
  7. distant_canopy_cluster.glb    (14m bumpy multi-dome 3D forest canopy impostor cluster for 220m-3400m F4 altitude views!)
"""

import math
import os
import random
import bpy
import bmesh
from mathutils import Vector

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT_DIR, "game", "assets", "models", "flora")


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba=(0.5, 0.5, 0.5, 1.0), rough=0.82) -> bpy.types.Material:
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = rough
    return m


def finalize_bmesh_obj(bm: bmesh.types.BMesh, name: str, mat: bpy.types.Material) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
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
    print(f"  [FLORA-GLB] Exported {name}.glb ({os.path.getsize(out_path) // 1024} KB)")


def add_lofted_tube(bm: bmesh.types.BMesh, uv_layer, rings_pts: list, rings_v: list, cap_tip: bool = False) -> None:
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
    if cap_tip and len(ring_verts) > 0:
        last_ring = ring_verts[-1]
        center = sum((v.co for v in last_ring), Vector((0, 0, 0))) / len(last_ring)
        cv = bm.verts.new(center)
        for s in range(n_seg):
            sn = (s + 1) % n_seg
            try:
                f = bm.faces.new((last_ring[s], last_ring[sn], cv))
                f.smooth = True
            except ValueError:
                pass


def add_spine_tube(bm: bmesh.types.BMesh, uv_layer, spine_pts: list, radii: list, n_sides: int = 8) -> None:
    rings, rvs = [], []
    accum_v = 0.0
    for idx, pt in enumerate(spine_pts):
        if idx == 0:
            tangent = (spine_pts[1] - spine_pts[0]).normalized()
        elif idx == len(spine_pts) - 1:
            tangent = (spine_pts[-1] - spine_pts[-2]).normalized()
            accum_v += (spine_pts[idx] - spine_pts[idx - 1]).length * 0.45
        else:
            tangent = (spine_pts[idx + 1] - spine_pts[idx - 1]).normalized()
            accum_v += (spine_pts[idx] - spine_pts[idx - 1]).length * 0.45
        up_ref = Vector((0, 0, 1)) if abs(tangent.z) < 0.92 else Vector((1, 0, 0))
        side_a = tangent.cross(up_ref).normalized()
        side_b = side_a.cross(tangent).normalized()
        rad = radii[idx]
        ring = []
        for s in range(n_sides):
            ang = (s / n_sides) * math.tau
            ring.append(pt + (side_a * math.cos(ang) + side_b * math.sin(ang)) * rad)
        rings.append(ring)
        rvs.append(accum_v)
    add_lofted_tube(bm, uv_layer, rings, rvs, cap_tip=True)


def add_arched_frond_ribbon(
    bm: bmesh.types.BMesh,
    uv_layer,
    origin: Vector,
    yaw: float,
    length: float,
    max_width: float,
    rise_h: float,
    droop_h: float,
    v_fold: float = 0.14,
    segs: int = 5,
    twist: float = 0.0,
) -> None:
    """Builds a graceful 2-strip V-folded arching botanical frond card (UV.y=1 at base -> UV.y=0 at tip)."""
    fwd = Vector((math.cos(yaw), math.sin(yaw), 0.0))
    side_base = Vector((-math.sin(yaw), math.cos(yaw), 0.0))
    rows = []
    for i in range(segs + 1):
        t = i / segs
        # Arch upward near base, curve smoothly outward, and droop naturally at the outer tip!
        reach = length * (t ** 0.92)
        z_arc = rise_h * math.sin(t * math.pi * 0.72) - droop_h * (t ** 2.15)
        center = origin + fwd * reach + Vector((0.0, 0.0, z_arc))
        # Optional slight natural roll twist along the frond
        roll = twist * t
        side = (side_base * math.cos(roll) + Vector((0.0, 0.0, 1.0)) * math.sin(roll)).normalized()
        hw = max_width * 0.5
        fold_drop = v_fold * math.sin(min(1.0, t * 1.3) * math.pi)
        v_left = bm.verts.new(center - side * hw - Vector((0.0, 0.0, fold_drop)))
        v_mid = bm.verts.new(center + Vector((0.0, 0.0, fold_drop * 0.25)))
        v_right = bm.verts.new(center + side * hw - Vector((0.0, 0.0, fold_drop)))
        rows.append((v_left, v_mid, v_right, 1.0 - t))

    for i in range(segs):
        l0, m0, r0, uv_y0 = rows[i]
        l1, m1, r1, uv_y1 = rows[i + 1]
        for (a0, b0, b1, a1, u0, u1) in [
            (l0, m0, m1, l1, 0.02, 0.50),
            (m0, r0, r1, m1, 0.50, 0.98),
        ]:
            try:
                f = bm.faces.new((a0, b0, b1, a1))
                f.smooth = True
                for lp, uv in zip(f.loops, [(u0, uv_y0), (u1, uv_y0), (u1, uv_y1), (u0, uv_y1)]):
                    lp[uv_layer].uv = uv
            except ValueError:
                pass


# 1. CATHEDRAL BANYAN / STRANGLER-FIG EMERGENT TREE (`16m` tall, `15m`-wide multi-dome interlocking crown + aerial roots!)
def build_cathedral_banyan_tree() -> None:
    reset_scene()
    rng = random.Random(20261227)
    bark_mat = make_mat("MAT_BanyanBark", (0.23, 0.19, 0.14, 1.0), rough=0.90)
    leaf_mat = make_mat("MAT_BanyanLeaf", (0.14, 0.34, 0.11, 1.0), rough=0.56)

    bm_bark = bmesh.new()
    uv_b = bm_bark.loops.layers.uv.new("UVMap")

    # Fluted buttress trunk (-0.5m buried root skirt -> 11.2m crown fork)
    rings, rvs = [], []
    for ri in range(14):
        t = ri / 13.0
        z = -0.5 + t * 11.8
        cx = math.sin(t * 2.4) * 0.36
        cy = math.cos(t * 2.0) * 0.28
        base_r = 0.82 * (1.0 - 0.52 * (t ** 0.78))
        butt = max(0.0, 1.0 - max(0.0, z + 0.5) / 3.4) ** 2.1
        pts = []
        for s in range(12):
            a = (s / 12.0) * math.tau
            fin = max(0.0, math.cos(a * 5.0 + z * 0.32)) ** 2.5
            r = base_r + 1.35 * butt * fin
            pts.append(Vector((cx + math.cos(a) * r, cy + math.sin(a) * r, z)))
        rings.append(pts)
        rvs.append(z * 0.38)
    add_lofted_tube(bm_bark, uv_b, rings, rvs)

    # 6 sweeping horizontal/ascending Cathedral boughs + 6 hanging aerial strangler prop-roots!
    canopy_hubs = [Vector((0.0, 0.0, 14.2))]
    for bi in range(6):
        yaw = bi * (math.tau / 6.0) + 0.28
        start_z = 9.4 + (bi % 3) * 0.95
        reach = 5.4 + (bi % 2) * 1.35
        end_z = 12.8 + (bi % 3) * 1.15
        spine = []
        rads = []
        for k in range(6):
            kt = k / 5.0
            bx = math.cos(yaw + math.sin(kt * 2.2) * 0.18) * (0.4 + reach * kt)
            by = math.sin(yaw + math.sin(kt * 2.2) * 0.18) * (0.4 + reach * kt)
            bz = start_z + (end_z - start_z) * (kt ** 0.75) + math.sin(kt * math.pi) * 0.65
            spine.append(Vector((bx, by, bz)))
            rads.append(max(0.11, 0.42 * (1.0 - 0.72 * kt)))
        add_spine_tube(bm_bark, uv_b, spine, rads, n_sides=7)
        canopy_hubs.append(spine[-1])
        canopy_hubs.append(spine[3] + Vector((0.0, 0.0, 1.1)))

        # Aerial prop-root column dropping from mid-bough straight into the jungle floor!
        root_anchor = spine[2]
        r_spine = [
            root_anchor,
            Vector((root_anchor.x * 0.92, root_anchor.y * 0.92, root_anchor.z * 0.55)),
            Vector((root_anchor.x * 0.88 + math.cos(yaw + 0.5) * 0.35, root_anchor.y * 0.88 + math.sin(yaw + 0.5) * 0.35, -0.45)),
        ]
        add_spine_tube(bm_bark, uv_b, r_spine, [0.13, 0.10, 0.17], n_sides=6)

    bark_obj = finalize_bmesh_obj(bm_bark, "Banyan_Bark", bark_mat)

    # Wide 15m interlocking multi-dome umbrella foliage cards
    bm_leaf = bmesh.new()
    uv_l = bm_leaf.loops.layers.uv.new("UVMap")
    for h_idx, hub in enumerate(canopy_hubs):
        cards_here = 4 if h_idx == 0 else 3
        for ci in range(cards_here):
            cyaw = h_idx * 1.37 + ci * (math.tau / cards_here) + rng.uniform(-0.25, 0.25)
            clen = rng.uniform(3.4, 4.6)
            cwid = rng.uniform(3.0, 4.0)
            origin = hub + Vector((math.cos(cyaw) * -0.9, math.sin(cyaw) * -0.9, rng.uniform(-0.4, 0.7)))
            add_arched_frond_ribbon(bm_leaf, uv_l, origin, cyaw, clen, cwid, rise_h=0.85, droop_h=1.15, v_fold=0.22, segs=3)

    leaf_obj = finalize_bmesh_obj(bm_leaf, "Banyan_Leaf", leaf_mat)
    export_glb("cathedral_banyan_tree", [bark_obj, leaf_obj])


# 2. CURVED TROPICAL COCONUT PALM (`11.5m` S-curved ringed trunk, coconut cluster, 15 drooping pinnate fronds!)
def build_curved_coconut_palm() -> None:
    reset_scene()
    rng = random.Random(20261228)
    bark_mat = make_mat("MAT_PalmBark", (0.36, 0.31, 0.24, 1.0), rough=0.88)
    frond_mat = make_mat("MAT_PalmFrond", (0.20, 0.44, 0.12, 1.0), rough=0.44)

    bm_bark = bmesh.new()
    uv_b = bm_bark.loops.layers.uv.new("UVMap")
    rings, rvs = [], []
    crown_center = Vector((0, 0, 11.2))
    for ri in range(22):
        t = ri / 21.0
        z = -0.45 + t * 11.75
        # Classic Crysis coastal coconut-palm S-lean!
        lean_x = math.sin(t * 2.15) * 1.65 + (t ** 1.7) * 0.85
        lean_y = (1.0 - math.cos(t * 1.6)) * 0.55
        bulb = max(0.0, 1.0 - max(0.0, z + 0.45) / 1.35) ** 2.2
        ring_rib = 1.0 + 0.055 * math.sin(t * 58.0)
        rad = (0.31 * (1.0 - 0.52 * (t ** 0.82)) + 0.24 * bulb) * ring_rib
        c = Vector((lean_x, lean_y, z))
        if ri == 21:
            crown_center = c
        pts = [c + Vector((math.cos(s * math.tau / 10.0) * rad, math.sin(s * math.tau / 10.0) * rad, 0.0)) for s in range(10)]
        rings.append(pts)
        rvs.append(z * 0.55)
    add_lofted_tube(bm_bark, uv_b, rings, rvs, cap_tip=True)

    # Cluster of 5 low-poly coconuts tucked right beneath the crownshaft!
    for ci in range(5):
        ca = ci * (math.tau / 5.0) + 0.3
        c_pos = crown_center + Vector((math.cos(ca) * 0.24, math.sin(ca) * 0.24, -0.26 - (ci % 2) * 0.12))
        bmesh.ops.create_icosphere(bm_bark, subdivisions=1, radius=0.145)
        for v in bm_bark.verts[-12:]:
            v.co += c_pos

    bark_obj = finalize_bmesh_obj(bm_bark, "Palm_Bark", bark_mat)

    # 15 graceful arching pinnate coconut palm fronds in 3 crown tiers (upper ascending, mid spreading, lower drooping!)
    bm_frond = bmesh.new()
    uv_f = bm_frond.loops.layers.uv.new("UVMap")
    tiers = [
        (4, 3.3, 1.45, 1.65, 0.65, 0.15),   # Young upper fronds reaching skyward
        (6, 3.95, 1.62, 1.15, 1.55, 0.52),  # Prime wide-spreading sun fronds
        (5, 3.75, 1.55, 0.55, 2.35, 0.92),  # Mature lower wind-drooping fronds
    ]
    for count, flen, fwid, frise, fdroop, phase in tiers:
        for fi in range(count):
            fyaw = phase + fi * (math.tau / count) + rng.uniform(-0.18, 0.18)
            twist = rng.uniform(-0.28, 0.28)
            orig = crown_center + Vector((math.cos(fyaw) * 0.08, math.sin(fyaw) * 0.08, -0.08))
            add_arched_frond_ribbon(bm_frond, uv_f, orig, fyaw, flen, fwid, rise_h=frise, droop_h=fdroop, v_fold=0.18, segs=6, twist=twist)

    frond_obj = finalize_bmesh_obj(bm_frond, "Palm_Frond", frond_mat)
    export_glb("curved_coconut_palm", [bark_obj, frond_obj])


# 3. COASTAL PANDANUS / TIDAL MANGROVE STILT-ROOT TREE
def build_coastal_pandanus_mangrove() -> None:
    reset_scene()
    rng = random.Random(20261229)
    bark_mat = make_mat("MAT_MangroveBark", (0.25, 0.20, 0.15, 1.0), rough=0.90)
    frond_mat = make_mat("MAT_MangroveFrond", (0.18, 0.40, 0.13, 1.0), rough=0.50)

    bm_bark = bmesh.new()
    uv_b = bm_bark.loops.layers.uv.new("UVMap")

    hub = Vector((0.0, 0.0, 2.35))
    # 9 arched aerial stilt prop-roots plunging down to z = -0.65m (stays anchored in marsh/tidal mud!)
    for ri in range(9):
        ra = ri * (math.tau / 9.0) + rng.uniform(-0.15, 0.15)
        spread = rng.uniform(1.35, 2.15)
        z_top = rng.uniform(1.45, 2.35)
        rspine = [
            Vector((math.cos(ra) * 0.18, math.sin(ra) * 0.18, z_top)),
            Vector((math.cos(ra) * spread * 0.62, math.sin(ra) * spread * 0.62, z_top * 0.58)),
            Vector((math.cos(ra) * spread, math.sin(ra) * spread, -0.65)),
        ]
        add_spine_tube(bm_bark, uv_b, rspine, [0.11, 0.095, 0.085], n_sides=6)

    # Central trunk + 5 forked pandanus/mangrove branches
    add_spine_tube(bm_bark, uv_b, [Vector((0, 0, 1.1)), hub, Vector((0.15, -0.1, 4.4))], [0.24, 0.22, 0.14], n_sides=8)
    rosette_tips = [Vector((0.15, -0.1, 4.4))]
    for bi in range(5):
        ba = bi * (math.tau / 5.0) + 0.4
        b_start = Vector((0.0, 0.0, 2.4 + (bi % 2) * 0.65))
        b_mid = Vector((math.cos(ba) * 1.3, math.sin(ba) * 1.3, 3.6 + (bi % 3) * 0.45))
        b_tip = Vector((math.cos(ba) * 2.35, math.sin(ba) * 2.35, 4.5 + (bi % 3) * 0.55))
        add_spine_tube(bm_bark, uv_b, [b_start, b_mid, b_tip], [0.15, 0.12, 0.09], n_sides=6)
        rosette_tips.append(b_tip)

    bark_obj = finalize_bmesh_obj(bm_bark, "Mangrove_Bark", bark_mat)

    bm_frond = bmesh.new()
    uv_f = bm_frond.loops.layers.uv.new("UVMap")
    for tidx, tip in enumerate(rosette_tips):
        for fi in range(7):
            fyaw = tidx * 0.9 + fi * (math.tau / 7.0)
            add_arched_frond_ribbon(bm_frond, uv_f, tip, fyaw, 1.95, 0.85, rise_h=0.55, droop_h=1.05, v_fold=0.14, segs=4)

    frond_obj = finalize_bmesh_obj(bm_frond, "Mangrove_Frond", frond_mat)
    export_glb("coastal_pandanus_mangrove", [bark_obj, frond_obj])


# 4. BROADLEAF WILD BANANA / HELICONIA MID-STORY CLUMP (`3.5m-5.6m` pseudostems + 15 wide split paddle leaves!)
def build_broadleaf_banana_clump() -> None:
    reset_scene()
    rng = random.Random(20261230)
    stem_mat = make_mat("MAT_BananaStem", (0.28, 0.42, 0.16, 1.0), rough=0.62)
    leaf_mat = make_mat("MAT_BananaLeaf", (0.24, 0.52, 0.14, 1.0), rough=0.40)

    bm_stem = bmesh.new()
    uv_s = bm_stem.loops.layers.uv.new("UVMap")
    bm_leaf = bmesh.new()
    uv_l = bm_leaf.loops.layers.uv.new("UVMap")

    stems = [
        (Vector((0.0, 0.0, -0.25)), Vector((0.18, 0.10, 3.35)), 0.21, 6),
        (Vector((-0.55, 0.38, -0.25)), Vector((-0.82, 0.58, 2.55)), 0.17, 5),
        (Vector((0.48, -0.42, -0.25)), Vector((0.76, -0.64, 2.05)), 0.15, 4),
    ]
    for s_idx, (base_p, top_p, rad_b, n_leaves) in enumerate(stems):
        mid_p = (base_p + top_p) * 0.5 + Vector(((top_p.x - base_p.x) * 0.2, (top_p.y - base_p.y) * 0.2, 0.0))
        add_spine_tube(bm_stem, uv_s, [base_p, mid_p, top_p], [rad_b, rad_b * 0.85, rad_b * 0.65], n_sides=7)
        for li in range(n_leaves):
            lyaw = s_idx * 1.15 + li * (math.tau / n_leaves) + rng.uniform(-0.20, 0.20)
            is_upper = (li % 2 == 0)
            llen = rng.uniform(2.15, 2.85) * (1.0 if s_idx == 0 else 0.84)
            lwid = rng.uniform(0.92, 1.24)
            lrise = 1.25 if is_upper else 0.72
            ldroop = 0.85 if is_upper else 1.48
            orig = top_p - Vector((0.0, 0.0, 0.18 * (li % 2)))
            add_arched_frond_ribbon(bm_leaf, uv_l, orig, lyaw, llen, lwid, rise_h=lrise, droop_h=ldroop, v_fold=0.14, segs=5, twist=rng.uniform(-0.18, 0.18))

    stem_obj = finalize_bmesh_obj(bm_stem, "Banana_Stem", stem_mat)
    leaf_obj = finalize_bmesh_obj(bm_leaf, "Banana_Leaf", leaf_mat)
    export_glb("broadleaf_banana_clump", [stem_obj, leaf_obj])


# 5. GIANT TROPICAL TREE-FERN (`3.9m` fibrous trunk + 13 wide gracefully arching fern fronds!)
def build_giant_tree_fern() -> None:
    reset_scene()
    rng = random.Random(20261231)
    bark_mat = make_mat("MAT_TreeFernBark", (0.20, 0.15, 0.11, 1.0), rough=0.94)
    frond_mat = make_mat("MAT_TreeFernFrond", (0.18, 0.44, 0.13, 1.0), rough=0.52)

    bm_bark = bmesh.new()
    uv_b = bm_bark.loops.layers.uv.new("UVMap")
    spine = [
        Vector((0.0, 0.0, -0.30)),
        Vector((0.12, -0.06, 1.30)),
        Vector((0.30, 0.08, 2.70)),
        Vector((0.38, 0.14, 3.85)),
    ]
    add_spine_tube(bm_bark, uv_b, spine, [0.24, 0.17, 0.14, 0.16], n_sides=8)
    bark_obj = finalize_bmesh_obj(bm_bark, "TreeFern_Bark", bark_mat)

    bm_frond = bmesh.new()
    uv_f = bm_frond.loops.layers.uv.new("UVMap")
    crown = spine[-1]
    for tier_i, (cnt, flen, fwid, frise, fdroop, ph) in enumerate([
        (6, 2.35, 1.08, 0.92, 0.78, 0.0),
        (7, 2.55, 1.15, 0.48, 1.35, 0.45),
    ]):
        for fi in range(cnt):
            fyaw = ph + fi * (math.tau / cnt) + rng.uniform(-0.14, 0.14)
            add_arched_frond_ribbon(bm_frond, uv_f, crown - Vector((0, 0, tier_i * 0.10)), fyaw, flen, fwid, rise_h=frise, droop_h=fdroop, v_fold=0.12, segs=5)

    frond_obj = finalize_bmesh_obj(bm_frond, "TreeFern_Frond", frond_mat)
    export_glb("giant_tree_fern", [bark_obj, frond_obj])


# 6. FEATHERED GIANT BAMBOO CLUMP (6 arching nodal bamboo culms + 26 tiered feathery bamboo leaf sprays!)
def build_feathered_bamboo_clump() -> None:
    reset_scene()
    rng = random.Random(20270101)
    culm_mat = make_mat("MAT_BambooCulm", (0.31, 0.48, 0.17, 1.0), rough=0.42)
    leaf_mat = make_mat("MAT_BambooLeaf", (0.22, 0.48, 0.14, 1.0), rough=0.48)

    bm_culm = bmesh.new()
    uv_c = bm_culm.loops.layers.uv.new("UVMap")
    bm_leaf = bmesh.new()
    uv_l = bm_leaf.loops.layers.uv.new("UVMap")

    for ci in range(6):
        ca = ci * (math.tau / 6.0) + rng.uniform(-0.2, 0.2)
        base_r_off = rng.uniform(0.22, 0.58)
        bx0 = math.cos(ca) * base_r_off
        by0 = math.sin(ca) * base_r_off
        culm_h = rng.uniform(9.8, 13.4)
        arch_out = rng.uniform(1.45, 2.55)

        rings, rvs = [], []
        n_segs = 15
        for si in range(n_segs):
            t = si / (n_segs - 1)
            z = -0.30 + t * culm_h
            # Graceful outward bamboo arch near the top!
            reach = arch_out * (t ** 2.05)
            cx = bx0 + math.cos(ca) * reach
            cy = by0 + math.sin(ca) * reach
            # Swollen bamboo node ridge every 2 segments!
            is_node = (si % 2 == 1) and (0 < si < n_segs - 1)
            rad = (0.115 * (1.0 - 0.62 * t)) * (1.18 if is_node else 1.0)
            pts = [Vector((cx + math.cos(s * math.tau / 7.0) * rad, cy + math.sin(s * math.tau / 7.0) * rad, z)) for s in range(7)]
            rings.append(pts)
            rvs.append(t * 7.0)

            # Sprout feathery bamboo leaf sprays from upper-mid nodes (t >= 0.42)!
            if si >= 6 and (si % 2 == 0 or si == n_segs - 1):
                n_sprays = 2 if si < n_segs - 1 else 3
                for sp in range(n_sprays):
                    syaw = ca + (sp - 0.5) * 1.45 + si * 0.8 + rng.uniform(-0.25, 0.25)
                    slen = rng.uniform(1.65, 2.35)
                    swid = rng.uniform(1.25, 1.75)
                    add_arched_frond_ribbon(bm_leaf, uv_l, Vector((cx, cy, z)), syaw, slen, swid, rise_h=0.45, droop_h=0.95, v_fold=0.10, segs=3)

        add_lofted_tube(bm_culm, uv_c, rings, rvs, cap_tip=True)

    culm_obj = finalize_bmesh_obj(bm_culm, "Bamboo_Culm", culm_mat)
    leaf_obj = finalize_bmesh_obj(bm_leaf, "Bamboo_Leaf", leaf_mat)
    export_glb("feathered_bamboo_clump", [culm_obj, leaf_obj])


# 7. DISTANT FULL-ISLAND 3D CANOPY CLUSTER (`14m` cauliflower multi-dome crown for 220m-3400m F4 altitude views!)
def build_distant_canopy_cluster() -> None:
    reset_scene()
    can_mat = make_mat("MAT_DistantCanopy", (0.12, 0.28, 0.10, 1.0), rough=0.78)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")

    lobes = [
        (Vector((0.0, 0.0, 1.4)), Vector((4.8, 4.6, 3.2)), 0.0),
        (Vector((3.1, 1.6, 0.4)), Vector((3.8, 3.5, 2.6)), 1.3),
        (Vector((-2.9, 1.8, 0.3)), Vector((3.6, 3.4, 2.5)), 2.7),
        (Vector((0.3, -3.0, 0.5)), Vector((3.9, 3.4, 2.6)), 4.1),
    ]
    for center, radii, seed_off in lobes:
        ret = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
        for v in ret["verts"]:
            p = v.co.copy()
            # Organic cauliflower crown bumpiness + flattened underside
            bump = 1.0 + 0.20 * math.sin(p.x * 3.7 + seed_off) * math.cos(p.y * 3.3 - seed_off)
            pz = p.z * (1.0 if p.z >= 0.0 else 0.52)
            v.co = center + Vector((p.x * radii.x * bump, p.y * radii.y * bump, pz * radii.z * bump))

    for f in bm.faces:
        f.smooth = True
        for lp in f.loops:
            lp[uv].uv = (lp.vert.co.x * 0.1 + 0.5, lp.vert.co.y * 0.1 + 0.5)

    obj = finalize_bmesh_obj(bm, "DistantCanopy_Crown", can_mat)
    export_glb("distant_canopy_cluster", [obj])


def main() -> None:
    print("=== Generating CANOPY Pelagus 2.0 7-Species Tropical Rainforest Flora `.glb` Kit ===")
    build_cathedral_banyan_tree()
    build_curved_coconut_palm()
    build_coastal_pandanus_mangrove()
    build_broadleaf_banana_clump()
    build_giant_tree_fern()
    build_feathered_bamboo_clump()
    build_distant_canopy_cluster()
    print("=== All 7 Pelagus 2.0 Tropical Flora `.glb` Models Exported Cleanly! ===")


if __name__ == "__main__":
    main()
