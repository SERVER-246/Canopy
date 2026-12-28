#!/usr/bin/env python3
"""
CANOPY Pelagus 2.0 — Crisp 1024x1024 ALPHA_SCISSOR Tropical Botanical Cutout Baker.
Bakes lossless RGBA8 botanical albedo + tangent-space normal maps into `game/assets/textures/botanical/`:
  1. coconut_palm_frond_albedo.png & coconut_palm_frond_normal.png
  2. banana_broadleaf_albedo.png   & banana_broadleaf_normal.png
  3. bamboo_leaf_spray_albedo.png  & bamboo_leaf_spray_normal.png
"""

import math
import os
import struct
import zlib
import numpy as np

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT_DIR, "game", "assets", "textures", "botanical")


def write_rgba_png(filepath: str, rgba: np.ndarray) -> None:
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    h, w, c = rgba.shape
    assert c == 4 and rgba.dtype == np.uint8
    raw_rows = b"".join(b"\x00" + rgba[y].tobytes() for y in range(h))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack("!IIBBBBB", w, h, 8, 6, 0, 0, 0)
    idat = zlib.compress(raw_rows, level=6)
    with open(filepath, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b""))
    print(f"  [BOTANICAL-TEX] Wrote {os.path.basename(filepath)} ({w}x{h}, {os.path.getsize(filepath) // 1024} KB)")


def height_to_normal_rgba(height_field: np.ndarray, strength: float = 3.5) -> np.ndarray:
    gy, gx = np.gradient(height_field.astype(np.float32))
    nx = -gx * strength
    ny = -gy * strength
    nz = np.ones_like(nx)
    inv_len = 1.0 / np.maximum(1e-5, np.sqrt(nx * nx + ny * ny + nz * nz))
    out = np.zeros((*height_field.shape, 4), dtype=np.uint8)
    out[:, :, 0] = np.clip((nx * inv_len * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 1] = np.clip((ny * inv_len * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 2] = np.clip((nz * inv_len * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 3] = 255
    return out


def smoothstep(e0, e1, x):
    d = e1 - e0
    d = np.where(np.abs(d) < 1e-6, 1e-6, d) if not np.isscalar(d) else (1e-6 if abs(d) < 1e-6 else d)
    t = np.clip((x - e0) / d, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def bake_coconut_palm_frond(sz: int = 1024) -> None:
    # UV layout: v=1.0 is petiole base (bottom of image), v=0.0 is frond tip (top of image)
    u = np.linspace(0.0, 1.0, sz, dtype=np.float32)
    v = np.linspace(0.0, 1.0, sz, dtype=np.float32)
    U, V = np.meshgrid(u, v)
    along = 1.0 - V  # 0 at base -> 1 at frond tip
    dx = U - 0.5
    adx = np.abs(dx)

    # Central woody golden-olive rachis spine tapering toward tip
    spine_w = 0.018 * (1.0 - 0.72 * along) + 0.003
    spine_mask = 1.0 - smoothstep(spine_w * 0.65, spine_w, adx)

    # Pinnate leaflets sweeping diagonally outward & toward the tip
    env_w = 0.46 * np.maximum(0.0, np.sin(np.clip((along - 0.04) / 0.96, 0.0, 1.0) * math.pi)) ** 0.68
    sweep = adx * (0.42 + 0.18 * along)
    s_coord = along - sweep  # origin along spine where leaflet attaches

    # 34 pairs of crisp pinnate leaflets with slight organic spacing jitter
    freq = 34.0
    phase = s_coord * freq + np.sin(s_coord * 19.0) * 0.14
    cell_f = phase - np.floor(phase)
    cell_id = np.floor(phase)
    jitter = (np.sin(cell_id * 127.1 + np.sign(dx) * 31.7) * 0.5 + 0.5)

    # Leaflet width tapers sharply at its outer tip & slightly at spine attachment
    t_leaf = np.clip(adx / np.maximum(0.02, env_w * (0.86 + 0.22 * jitter)), 0.0, 1.5)
    half_blade = 0.36 * (1.0 - t_leaf ** 1.65) * smoothstep(0.0, 0.08, t_leaf + 0.03)
    in_range = (s_coord > 0.05) & (s_coord < 0.985) & (t_leaf < 1.0)
    blade_dist = np.abs(cell_f - 0.5)
    leaflet_mask = np.where(in_range, 1.0 - smoothstep(np.maximum(0.0, half_blade - 0.04), half_blade + 0.02, blade_dist), 0.0)

    alpha = np.clip(np.maximum(spine_mask, leaflet_mask), 0.0, 1.0)
    # V-folded leaflet ridge relief for realistic waxy palm sun glints!
    ridge_h = np.where(leaflet_mask > 0.01, 1.0 - np.abs(cell_f - 0.5) / np.maximum(0.05, half_blade), 0.0)
    h_map = np.maximum(spine_mask * 1.4, ridge_h * 0.85)

    # Rich tropical coconut-palm green palette (sun-warmed olive-emerald + golden-green tips + woody rachis)
    r = 0.16 + 0.16 * t_leaf + 0.06 * jitter + 0.05 * ridge_h
    g = 0.34 + 0.20 * (1.0 - 0.4 * along) + 0.09 * t_leaf + 0.05 * ridge_h
    b = 0.09 + 0.06 * (1.0 - t_leaf) + 0.03 * ridge_h
    # Sun-dried warm tip accents on a few outer leaflets
    tip_bronze = smoothstep(0.82, 0.99, t_leaf) * smoothstep(0.65, 0.95, jitter)
    r = r * (1.0 - tip_bronze) + 0.46 * tip_bronze
    g = g * (1.0 - tip_bronze) + 0.38 * tip_bronze
    b = b * (1.0 - tip_bronze) + 0.14 * tip_bronze

    # Woody rachis color
    r = r * (1.0 - spine_mask) + 0.34 * spine_mask
    g = g * (1.0 - spine_mask) + 0.38 * spine_mask
    b = b * (1.0 - spine_mask) + 0.16 * spine_mask

    rgba = np.zeros((sz, sz, 4), dtype=np.uint8)
    rgba[:, :, 0] = np.clip(r * 255.0, 0, 255).astype(np.uint8)
    rgba[:, :, 1] = np.clip(g * 255.0, 0, 255).astype(np.uint8)
    rgba[:, :, 2] = np.clip(b * 255.0, 0, 255).astype(np.uint8)
    rgba[:, :, 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    write_rgba_png(os.path.join(OUT_DIR, "coconut_palm_frond_albedo.png"), rgba)
    write_rgba_png(os.path.join(OUT_DIR, "coconut_palm_frond_normal.png"), height_to_normal_rgba(h_map, 4.2))


def bake_banana_broadleaf(sz: int = 1024) -> None:
    u = np.linspace(0.0, 1.0, sz, dtype=np.float32)
    v = np.linspace(0.0, 1.0, sz, dtype=np.float32)
    U, V = np.meshgrid(u, v)
    along = 1.0 - V
    dx = U - 0.5
    adx = np.abs(dx)

    # Wide paddle-shaped wild banana leaf silhouette + short petiole stem at base
    petiole_w = 0.026 * (1.0 - 0.62 * along)
    petiole_mask = 1.0 - smoothstep(petiole_w * 0.7, petiole_w, adx)

    leaf_t = np.clip((along - 0.08) / 0.90, 0.0, 1.0)
    # Rounded oblong banana paddle profile
    paddle_w = 0.43 * (np.maximum(0.0, np.sin(leaf_t * math.pi)) ** 0.44) * (1.0 - 0.12 * leaf_t)
    paddle_w += np.sin(leaf_t * 23.0 + np.sign(dx) * 1.4) * 0.012
    in_paddle = (along > 0.08) & (along < 0.985)
    raw_blade = np.where(in_paddle, 1.0 - smoothstep(np.maximum(0.0, paddle_w - 0.015), paddle_w, adx), 0.0)

    # Natural wind-torn transverse ribbon splits along lateral veins (signature Crysis tropical banana leaf!)
    vein_coord = along - adx * 0.24
    cuts = [
        (0.28, 1.0, 0.016, 0.24),
        (0.46, -1.0, 0.020, 0.18),
        (0.61, 1.0, 0.018, 0.28),
        (0.74, -1.0, 0.022, 0.20),
        (0.85, 1.0, 0.015, 0.22),
    ]
    tear_cut = np.zeros_like(U)
    for vc, side_s, half_gap, start_x in cuts:
        same_side = (dx * side_s) > 0.0
        gap_w = half_gap * smoothstep(start_x * 0.5, 0.42, adx)
        cut_m = np.where(same_side & (adx > start_x * 0.5), 1.0 - smoothstep(gap_w * 0.5, gap_w, np.abs(vein_coord - vc)), 0.0)
        tear_cut = np.maximum(tear_cut, cut_m)

    blade_mask = np.clip(raw_blade * (1.0 - tear_cut), 0.0, 1.0)
    alpha = np.clip(np.maximum(petiole_mask * (1.0 - smoothstep(0.92, 0.97, along)), blade_mask), 0.0, 1.0)

    # Herringbone lateral banana leaf venation relief
    veins = 0.5 + 0.5 * np.cos(vein_coord * 145.0)
    fine_veins = 0.5 + 0.5 * np.cos(vein_coord * 420.0)
    h_map = petiole_mask * 1.5 + blade_mask * (0.35 + veins * 0.35 + fine_veins * 0.12 - adx * 0.4)

    # Vibrant translucent lime-emerald banana chlorophyll gradient (brighter backlit lamina, deeper green midrib/margins)
    edge_t = np.clip(adx / np.maximum(0.04, paddle_w), 0.0, 1.0)
    r = 0.18 + 0.14 * (1.0 - edge_t * 0.5) + veins * 0.03
    g = 0.42 + 0.20 * (1.0 - edge_t * 0.35) + veins * 0.04
    b = 0.10 + 0.05 * edge_t
    # Pale yellow-green thick central banana midrib
    r = r * (1.0 - petiole_mask) + 0.44 * petiole_mask
    g = g * (1.0 - petiole_mask) + 0.54 * petiole_mask
    b = b * (1.0 - petiole_mask) + 0.20 * petiole_mask

    rgba = np.zeros((sz, sz, 4), dtype=np.uint8)
    rgba[:, :, 0] = np.clip(r * 255.0, 0, 255).astype(np.uint8)
    rgba[:, :, 1] = np.clip(g * 255.0, 0, 255).astype(np.uint8)
    rgba[:, :, 2] = np.clip(b * 255.0, 0, 255).astype(np.uint8)
    rgba[:, :, 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    write_rgba_png(os.path.join(OUT_DIR, "banana_broadleaf_albedo.png"), rgba)
    write_rgba_png(os.path.join(OUT_DIR, "banana_broadleaf_normal.png"), height_to_normal_rgba(h_map, 3.6))


def bake_bamboo_leaf_spray(sz: int = 1024) -> None:
    u = np.linspace(0.0, 1.0, sz, dtype=np.float32)
    v = np.linspace(0.0, 1.0, sz, dtype=np.float32)
    U, V = np.meshgrid(u, v)
    P_X = U
    P_Y = 1.0 - V  # 0 bottom attachment -> 1 top tip

    alpha = np.zeros((sz, sz), dtype=np.float32)
    h_map = np.zeros((sz, sz), dtype=np.float32)
    r_ch = np.full((sz, sz), 0.18, dtype=np.float32)
    g_ch = np.full((sz, sz), 0.38, dtype=np.float32)
    b_ch = np.full((sz, sz), 0.12, dtype=np.float32)

    # Central slender bamboo branchlet + 3 side twigs
    twigs = [
        ((0.50, 0.02), (0.48, 0.90), 0.007),
        ((0.50, 0.18), (0.20, 0.62), 0.005),
        ((0.49, 0.30), (0.80, 0.70), 0.005),
        ((0.49, 0.52), (0.24, 0.88), 0.0045),
        ((0.48, 0.58), (0.76, 0.90), 0.0045),
    ]
    for (ax, ay), (bx, by), tw in twigs:
        vx, vy = bx - ax, by - ay
        l2 = vx * vx + vy * vy
        t = np.clip(((P_X - ax) * vx + (P_Y - ay) * vy) / l2, 0.0, 1.0)
        d = np.hypot((P_X - ax) - vx * t, (P_Y - ay) - vy * t)
        tm = 1.0 - smoothstep(tw * 0.5, tw, d)
        alpha = np.maximum(alpha, tm)
        h_map = np.maximum(h_map, tm * 0.9)
        r_ch = np.where(tm > 0.2, 0.30, r_ch)
        g_ch = np.where(tm > 0.2, 0.36, g_ch)
        b_ch = np.where(tm > 0.2, 0.15, b_ch)

    # 38 crisp lanceolate bamboo leaves fanning in feathery hand-clusters!
    rng = np.random.default_rng(20261227)
    anchors = [
        (0.50, 0.22), (0.35, 0.40), (0.22, 0.58), (0.65, 0.50), (0.78, 0.68),
        (0.49, 0.44), (0.36, 0.70), (0.25, 0.85), (0.62, 0.74), (0.74, 0.87),
        (0.48, 0.68), (0.48, 0.86),
    ]
    for ax, ay in anchors:
        n_leaves = 4
        base_ang = math.atan2(ay - 0.05, ax - 0.50)
        for li in range(n_leaves):
            ang = base_ang + (li - 1.5) * 0.44 + float(rng.uniform(-0.12, 0.12))
            elen = float(rng.uniform(0.18, 0.27))
            ewid = float(rng.uniform(0.022, 0.032))
            ca, sa = math.cos(ang), math.sin(ang)
            rx = P_X - ax
            ry = P_Y - ay
            along_l = rx * ca + ry * sa
            perp_l = -rx * sa + ry * ca
            tl = along_l / elen
            # Lanceolate bamboo leaf profile: swells quickly near base, tapers to a razor point at tl=1.0
            prof = np.where((tl > 0.0) & (tl < 1.0), np.sin(np.clip(tl, 0.0, 1.0) ** 0.72 * math.pi) * (1.0 - 0.35 * tl), 0.0)
            hw = ewid * prof
            lm = np.where((tl > 0.0) & (tl < 1.0), 1.0 - smoothstep(np.maximum(0.0, hw - 0.004), hw + 0.002, np.abs(perp_l)), 0.0)
            shade = float(rng.uniform(0.86, 1.18))
            ridge = np.where(lm > 0.01, 1.0 - np.abs(perp_l) / np.maximum(0.004, hw), 0.0)
            upd = lm > alpha
            r_ch = np.where(upd, (0.20 + 0.09 * tl) * shade, r_ch)
            g_ch = np.where(upd, (0.43 + 0.13 * tl) * shade, g_ch)
            b_ch = np.where(upd, (0.12 + 0.04 * (1.0 - tl)) * shade, b_ch)
            alpha = np.maximum(alpha, lm)
            h_map = np.where(upd, 0.3 + ridge * 0.7, h_map)

    rgba = np.zeros((sz, sz, 4), dtype=np.uint8)
    rgba[:, :, 0] = np.clip(r_ch * 255.0, 0, 255).astype(np.uint8)
    rgba[:, :, 1] = np.clip(g_ch * 255.0, 0, 255).astype(np.uint8)
    rgba[:, :, 2] = np.clip(b_ch * 255.0, 0, 255).astype(np.uint8)
    rgba[:, :, 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    write_rgba_png(os.path.join(OUT_DIR, "bamboo_leaf_spray_albedo.png"), rgba)
    write_rgba_png(os.path.join(OUT_DIR, "bamboo_leaf_spray_normal.png"), height_to_normal_rgba(h_map, 3.8))


if __name__ == "__main__":
    print("=== Baking Pelagus 2.0 1024x1024 ALPHA_SCISSOR Tropical Botanical Cutouts ===")
    bake_coconut_palm_frond()
    bake_banana_broadleaf()
    bake_bamboo_leaf_spray()
    print("=== All Tropical Botanical Cutouts Baked Cleanly! ===")
