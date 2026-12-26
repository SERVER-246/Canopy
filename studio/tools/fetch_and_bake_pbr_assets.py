#!/usr/bin/env python3
"""
CANOPY Studio Pipeline — Stage 1A-v2 Tactile Stylized-PBR Asset Builder.
1) Downloads 8 lightweight 1K CC0 scanned PBR material sets (Diffuse + NormalGL PNG + ARM)
   from Poly Haven (https://polyhaven.com/license — CC0 1.0 Public Domain).
2) Procedurally bakes 4 crisp 1024x1024 RGBA ALPHA_SCISSOR botanical leaf/frond/grass/vine
   cutout textures + tangent-space normal maps using NumPy (zero external image-lib dependency).
"""

import json
import os
import struct
import urllib.request
import zlib
import numpy as np

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PBR_DIR = os.path.join(ROOT_DIR, "game", "assets", "textures", "pbr")
BOT_DIR = os.path.join(ROOT_DIR, "game", "assets", "textures", "botanical")

POLYHAVEN_SETS = {
    "mud": "brown_mud_02",
    "litter": "forest_leaves_02",
    "bark": "bark_willow_02",
    "concrete": "chipped_concrete",
    "rust": "rusty_metal_02",
    "basalt": "rock_face_03",
    "canvas": "rough_linen",
    "gunmetal": "metal_plate_02",
}


def write_png_rgba(path: str, rgba: np.ndarray) -> None:
    """Writes an (H, W, 4) or (H, W, 3) uint8 ndarray as a standard compressed PNG."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    h, w, c = rgba.shape
    color_type = 6 if c == 4 else 2
    raw_rows = b"".join(b"\x00" + rgba[y].tobytes() for y in range(h))
    compressed = zlib.compress(raw_rows, level=6)

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, color_type, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", compressed) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def fetch_polyhaven_sets() -> None:
    os.makedirs(PBR_DIR, exist_ok=True)
    headers = {"User-Agent": "CanopyStudio/1.0"}
    credits_lines = [
        "# CC0 Public Domain PBR Material Attribution\n",
        "All scanned PBR texture sets below originate from **Poly Haven** (`https://polyhaven.com/license`, **CC0 1.0 Universal Public Domain Dedication**):\n\n",
    ]
    for local_id, ph_id in POLYHAVEN_SETS.items():
        target_folder = os.path.join(PBR_DIR, local_id)
        os.makedirs(target_folder, exist_ok=True)
        api_url = f"https://api.polyhaven.com/files/{ph_id}"
        req = urllib.request.Request(api_url, headers=headers)
        data = json.loads(urllib.request.urlopen(req, timeout=20).read().decode())

        # Diffuse (1k jpg), Normal GL (1k png for crisp uncompressed normals, fallback jpg), ARM (1k jpg)
        downloads = [
            ("albedo", data["Diffuse"]["1k"].get("jpg") or data["Diffuse"]["1k"].get("png")),
            ("normal", data["nor_gl"]["1k"].get("png") or data["nor_gl"]["1k"].get("jpg")),
            ("orm", data["arm"]["1k"].get("jpg") or data["arm"]["1k"].get("png")),
        ]
        for slot_name, entry in downloads:
            url = entry["url"]
            ext = ".png" if url.endswith(".png") else ".jpg"
            out_file = os.path.join(target_folder, f"{slot_name}{ext}")
            if not os.path.exists(out_file) or os.path.getsize(out_file) < 1024:
                d_req = urllib.request.Request(url, headers=headers)
                blob = urllib.request.urlopen(d_req, timeout=30).read()
                with open(out_file, "wb") as f:
                    f.write(blob)
            print(f"  [PBR] {local_id}/{slot_name}{ext} ({os.path.getsize(out_file) // 1024} KB)")
        credits_lines.append(f"- **`{local_id}`** -> Poly Haven `{ph_id}` (`https://polyhaven.com/a/{ph_id}`)\n")

    with open(os.path.join(PBR_DIR, "CC0_ATTRIBUTION.md"), "w", encoding="utf-8") as f:
        f.writelines(credits_lines)


def height_to_normal(height_map: np.ndarray, strength: float = 3.2) -> np.ndarray:
    """Converts a [0..1] float heightmap into a tangent-space OpenGL normal map (RGB uint8)."""
    gy, gx = np.gradient(height_map.astype(np.float32))
    nx = -gx * strength
    ny = gy * strength  # OpenGL +Y up
    nz = np.ones_like(nx)
    inv_len = 1.0 / np.maximum(np.sqrt(nx * nx + ny * ny + nz * nz), 1e-5)
    rgb = np.empty((height_map.shape[0], height_map.shape[1], 3), dtype=np.uint8)
    rgb[..., 0] = np.clip((nx * inv_len * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    rgb[..., 1] = np.clip((ny * inv_len * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    rgb[..., 2] = np.clip((nz * inv_len * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    return rgb


def stamp_pointed_leaf(
    albedo: np.ndarray,
    alpha: np.ndarray,
    hmap: np.ndarray,
    cx: float,
    cy: float,
    angle_rad: float,
    length: float,
    width: float,
    base_rgb: tuple,
    tip_rgb: tuple,
    serration: float = 0.04,
) -> None:
    """Vectorized rasterizer for a realistic pointed, veined tropical leaf into an RGBA + height buffer."""
    H, W = alpha.shape
    pad = int(max(length, width) * 1.15) + 4
    x0, x1 = max(0, int(cx - pad)), min(W, int(cx + pad))
    y0, y1 = max(0, int(cy - pad)), min(H, int(cy + pad))
    if x1 <= x0 or y1 <= y0:
        return

    yy, xx = np.mgrid[y0:y1, x0:x1]
    dx = xx - cx
    dy = yy - cy
    ca, sa = np.cos(angle_rad), np.sin(angle_rad)
    # u along leaf spine [0..length] starting from petiole base (cx, cy)
    u = (dx * ca + dy * sa) / max(length, 1.0)
    v = (-dx * sa + dy * ca) / max(width * 0.5, 1.0)

    valid_u = (u >= -0.04) & (u <= 1.02)
    u_clamped = np.clip(u, 0.0, 1.0)
    # Tropical drip-tip leaf profile + subtle serrated margin
    profile = np.sin(np.power(u_clamped, 0.72) * np.pi) * (1.0 - 0.18 * u_clamped)
    if serration > 0.0:
        profile += np.sin(u_clamped * 46.0) * serration * profile
    inside = valid_u & (np.abs(v) <= np.maximum(profile, 0.0))
    if not np.any(inside):
        return

    norm_v = np.abs(v) / np.maximum(profile, 1e-4)
    # Central midrib + chevron lateral veins
    midrib = np.exp(-np.square(v * 7.5)) * (1.0 - u_clamped * 0.5)
    lat_veins = np.exp(-np.square(np.sin((u_clamped * 14.0 - norm_v * 3.2) * np.pi) * 3.4)) * (1.0 - norm_v * 0.65)
    leaf_h = 0.35 + (1.0 - norm_v) * 0.35 + midrib * 0.32 + lat_veins * 0.14

    # Color gradient from rich dark base -> sunlit tip + brighter vein tint
    t_u = u_clamped[..., None]
    b_col = np.array(base_rgb, dtype=np.float32)
    t_col = np.array(tip_rgb, dtype=np.float32)
    col = b_col * (1.0 - t_u) + t_col * t_u
    # Darken outer margin slightly, brighten midrib & veins
    col *= (0.86 + 0.20 * (1.0 - norm_v))[..., None]
    col += (midrib * 24.0 + lat_veins * 11.0)[..., None]

    sub_alb = albedo[y0:y1, x0:x1]
    sub_alp = alpha[y0:y1, x0:x1]
    sub_h = hmap[y0:y1, x0:x1]

    sub_alb[inside] = np.clip(col[inside], 0, 255).astype(np.uint8)
    sub_alp[inside] = 255
    sub_h[inside] = leaf_h[inside]


def draw_stem_segment(albedo: np.ndarray, alpha: np.ndarray, hmap: np.ndarray, p0: tuple, p1: tuple, r0: float, r1: float, rgb: tuple) -> None:
    H, W = alpha.shape
    x0 = max(0, int(min(p0[0], p1[0]) - max(r0, r1) - 3))
    x1 = min(W, int(max(p0[0], p1[0]) + max(r0, r1) + 4))
    y0 = max(0, int(min(p0[1], p1[1]) - max(r0, r1) - 3))
    y1 = min(H, int(max(p0[1], p1[1]) + max(r0, r1) + 4))
    if x1 <= x0 or y1 <= y0:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1]
    vx, vy = p1[0] - p0[0], p1[1] - p0[1]
    seg_l2 = max(vx * vx + vy * vy, 1e-4)
    t = np.clip(((xx - p0[0]) * vx + (yy - p0[1]) * vy) / seg_l2, 0.0, 1.0)
    px = p0[0] + t * vx
    py = p0[1] + t * vy
    dist = np.sqrt((xx - px) ** 2 + (yy - py) ** 2)
    rad = r0 * (1.0 - t) + r1 * t
    mask = dist <= rad
    if not np.any(mask):
        return
    cyl_h = np.sqrt(np.maximum(1.0 - np.square(dist / np.maximum(rad, 1e-3)), 0.0))
    sub_alb = albedo[y0:y1, x0:x1]
    sub_alp = alpha[y0:y1, x0:x1]
    sub_h = hmap[y0:y1, x0:x1]
    shade = (0.72 + 0.35 * cyl_h)[..., None]
    sub_alb[mask] = np.clip(np.array(rgb, dtype=np.float32) * shade[mask], 0, 255).astype(np.uint8)
    sub_alp[mask] = 255
    sub_h[mask] = 0.45 + 0.45 * cyl_h[mask]


def bleed_rgb_into_transparent(albedo: np.ndarray, alpha: np.ndarray, fallback_rgb: tuple) -> np.ndarray:
    """Prevents white/black mipmap fringes on ALPHA_SCISSOR cutouts by flooding nearby leaf color."""
    out = albedo.copy()
    empty = alpha == 0
    out[empty] = np.array(fallback_rgb, dtype=np.uint8)
    return out


def bake_canopy_branch_cluster() -> None:
    S = 1024
    albedo = np.zeros((S, S, 3), dtype=np.uint8)
    alpha = np.zeros((S, S), dtype=np.uint8)
    hmap = np.zeros((S, S), dtype=np.float32)
    rng = np.random.default_rng(20261226)

    # Central woody branch fork growing from bottom-center (512, 995) upward
    draw_stem_segment(albedo, alpha, hmap, (512, 1005), (504, 520), 15.0, 8.5, (64, 48, 34))
    sub_branches = [
        ((508, 840), (220, 620), 8.5, 3.0),
        ((506, 780), (805, 575), 8.5, 3.0),
        ((505, 650), (255, 355), 7.0, 2.5),
        ((504, 610), (775, 325), 7.0, 2.5),
        ((504, 520), (500, 145), 7.5, 2.2),
    ]
    for p0, p1, r0, r1 in sub_branches:
        draw_stem_segment(albedo, alpha, hmap, p0, p1, r0, r1, (72, 56, 38))
        bx, by = p1[0] - p0[0], p1[1] - p0[1]
        b_ang = np.arctan2(by, bx)
        for step_t in np.linspace(0.18, 0.98, 7):
            sx = p0[0] + bx * step_t
            sy = p0[1] + by * step_t
            for side in (-1.0, 1.0):
                lang = b_ang + side * rng.uniform(0.52, 0.98)
                llen = rng.uniform(135.0, 205.0) * (1.08 - 0.28 * step_t)
                lwid = llen * rng.uniform(0.36, 0.46)
                warm = rng.uniform(-10.0, 16.0)
                stamp_pointed_leaf(
                    albedo,
                    alpha,
                    hmap,
                    sx,
                    sy,
                    lang,
                    llen,
                    lwid,
                    (28 + warm * 0.4, 62 + warm * 0.6, 24),
                    (86 + warm, 142 + warm, 42),
                    serration=0.025,
                )
        # Terminal tip leaf
        stamp_pointed_leaf(albedo, alpha, hmap, p1[0], p1[1], b_ang, 155.0, 62.0, (34, 72, 26), (105, 158, 48), 0.02)

    albedo = bleed_rgb_into_transparent(albedo, alpha, (38, 74, 28))
    rgba = np.dstack([albedo, alpha])
    write_png_rgba(os.path.join(BOT_DIR, "canopy_branch_cluster_albedo.png"), rgba)
    write_png_rgba(os.path.join(BOT_DIR, "canopy_branch_cluster_normal.png"), height_to_normal(hmap, 4.0))
    print("  [BOTANICAL] canopy_branch_cluster baked")


def bake_tropical_fern_frond() -> None:
    S = 1024
    albedo = np.zeros((S, S, 3), dtype=np.uint8)
    alpha = np.zeros((S, S), dtype=np.uint8)
    hmap = np.zeros((S, S), dtype=np.float32)

    # Central fern rachis stem from bottom (512, 995) to top tip (512, 55)
    draw_stem_segment(albedo, alpha, hmap, (512, 1000), (512, 68), 9.5, 2.0, (54, 88, 34))
    for i, t in enumerate(np.linspace(0.08, 0.95, 24)):
        sy = 965.0 - t * 885.0
        envelope = np.sin(np.power(t, 0.68) * np.pi * 0.94)
        pinna_len = 34.0 + 345.0 * envelope
        pinna_wid = 16.0 + 44.0 * envelope
        droop = 0.16 * (1.0 - t) - 0.24 * t
        for side in (-1.0, 1.0):
            ang = (0.0 if side > 0 else np.pi) + side * droop
            stamp_pointed_leaf(
                albedo,
                alpha,
                hmap,
                512.0 + side * 4.0,
                sy,
                ang,
                pinna_len,
                pinna_wid,
                (30, 74, 26),
                (108, 166, 52),
                serration=0.075,
            )
    stamp_pointed_leaf(albedo, alpha, hmap, 512.0, 82.0, -np.pi * 0.5, 78.0, 26.0, (44, 94, 32), (122, 178, 58), 0.05)

    albedo = bleed_rgb_into_transparent(albedo, alpha, (42, 86, 30))
    write_png_rgba(os.path.join(BOT_DIR, "tropical_fern_frond_albedo.png"), np.dstack([albedo, alpha]))
    write_png_rgba(os.path.join(BOT_DIR, "tropical_fern_frond_normal.png"), height_to_normal(hmap, 3.8))
    print("  [BOTANICAL] tropical_fern_frond baked")


def bake_tall_grass_reed_tuft() -> None:
    S = 1024
    albedo = np.zeros((S, S, 3), dtype=np.uint8)
    alpha = np.zeros((S, S), dtype=np.uint8)
    hmap = np.zeros((S, S), dtype=np.float32)
    rng = np.random.default_rng(77123)

    # 13 overlapping sharp serrated sawgrass/reed blades fanning upward from bottom root crown
    yy, xx = np.mgrid[0:S, 0:S]
    for b in range(13):
        bx0 = 512.0 + (b - 6.0) * 44.0 + rng.uniform(-12.0, 12.0)
        lean = (b - 6.0) * 28.0 + rng.uniform(-34.0, 34.0)
        top_y = rng.uniform(35.0, 215.0)
        base_w = rng.uniform(22.0, 32.0)

        t = np.clip((1018.0 - yy) / max(1018.0 - top_y, 1.0), 0.0, 1.05)
        valid = (t >= 0.0) & (t <= 1.0)
        tc = np.clip(t, 0.0, 1.0)
        cx_curve = bx0 + lean * (tc ** 1.65)
        half_w = base_w * (1.0 - 0.92 * (tc ** 1.25)) * (1.0 + 0.04 * np.sin(tc * 64.0))
        dx = xx - cx_curve
        mask = valid & (np.abs(dx) <= np.maximum(half_w, 0.5))
        if not np.any(mask):
            continue
        nv = dx / np.maximum(half_w, 1e-3)
        # Fine parallel grass veins + central keel ridge
        keel = np.exp(-np.square(nv * 5.0))
        veins = 0.5 + 0.5 * np.cos(nv * 22.0)
        bh = 0.30 + (1.0 - np.abs(nv)) * 0.42 + keel * 0.25 + veins * 0.08

        hue_jit = rng.uniform(-14.0, 18.0)
        r = 18.0 + tc * (102.0 + hue_jit) + keel * 18.0
        g = 34.0 + tc * (142.0 + hue_jit * 0.8) + keel * 24.0
        bl = 18.0 + tc * 44.0 + veins * 6.0

        albedo[mask, 0] = np.clip(r[mask], 0, 255).astype(np.uint8)
        albedo[mask, 1] = np.clip(g[mask], 0, 255).astype(np.uint8)
        albedo[mask, 2] = np.clip(bl[mask], 0, 255).astype(np.uint8)
        alpha[mask] = 255
        hmap[mask] = bh[mask]

    albedo = bleed_rgb_into_transparent(albedo, alpha, (46, 88, 30))
    write_png_rgba(os.path.join(BOT_DIR, "tall_grass_reed_tuft_albedo.png"), np.dstack([albedo, alpha]))
    write_png_rgba(os.path.join(BOT_DIR, "tall_grass_reed_tuft_normal.png"), height_to_normal(hmap, 4.2))
    print("  [BOTANICAL] tall_grass_reed_tuft baked")


def bake_hanging_liana_vine() -> None:
    S = 1024
    albedo = np.zeros((S, S, 3), dtype=np.uint8)
    alpha = np.zeros((S, S), dtype=np.uint8)
    hmap = np.zeros((S, S), dtype=np.float32)
    rng = np.random.default_rng(99412)

    # Two intertwined hanging liana ropes with alternating dark epiphyte leaves from top (y=0) to bottom (y=1010)
    for strand, x_base in enumerate([390.0, 635.0]):
        pts = [(x_base + np.sin(k * 0.9 + strand * 2.0) * 38.0, k * 112.0) for k in range(10)]
        for k in range(len(pts) - 1):
            draw_stem_segment(albedo, alpha, hmap, pts[k], pts[k + 1], 7.0, 5.0, (52, 44, 30))
            mx = (pts[k][0] + pts[k + 1][0]) * 0.5
            my = (pts[k][1] + pts[k + 1][1]) * 0.5
            side = -1.0 if (k % 2 == 0) else 1.0
            ang = np.pi * 0.5 + side * rng.uniform(0.35, 0.72)
            stamp_pointed_leaf(albedo, alpha, hmap, mx, my, ang, rng.uniform(105.0, 150.0), rng.uniform(52.0, 74.0), (22, 52, 22), (68, 118, 36), 0.02)

    albedo = bleed_rgb_into_transparent(albedo, alpha, (32, 62, 26))
    write_png_rgba(os.path.join(BOT_DIR, "hanging_liana_vine_albedo.png"), np.dstack([albedo, alpha]))
    write_png_rgba(os.path.join(BOT_DIR, "hanging_liana_vine_normal.png"), height_to_normal(hmap, 3.6))
    print("  [BOTANICAL] hanging_liana_vine baked")


if __name__ == "__main__":
    print("=== Stage 1A-v2: Fetching 8 CC0 Poly Haven PBR Sets ===")
    fetch_polyhaven_sets()
    print("=== Stage 1A-v2: Baking 1024x1024 ALPHA_SCISSOR Botanical Cards ===")
    os.makedirs(BOT_DIR, exist_ok=True)
    bake_canopy_branch_cluster()
    bake_tropical_fern_frond()
    bake_tall_grass_reed_tuft()
    bake_hanging_liana_vine()
    print("=== ALL PBR & BOTANICAL TEXTURES READY ===")
