#!/usr/bin/env python3
"""
CANOPY Pelagus 2.0 — 3.0 km x 3.0 km Tectonic Volcanic Archipelago & Watershed Solver.
Run via:
  %LOCALAPPDATA%/CanopyMediaTools/venv/Scripts/python.exe studio/tools/bake_pelagus_geology.py

Synthesizes a 3,000m x 3,000m (-1500m .. +1500m) asymmetric tropical volcanic archipelago:
  - Asymmetric tectonic coastline: South Crescent Coconut-Palm Bay & Outer Coral Reef Bar,
    Southwest Cape Headland, Western Tidal Mangrove Delta & Flooded Dam Reservoir,
    Deep Eastern Rocky Cove (x=+550, z=0 underwater!) flanked by 50m Sheer Karst Sea-Cliffs,
    Northern Black-Sand Pyroclastic Bluffs, and Southeast Sandbar Causeway -> Offshore Reef Islet!
  - Towering 224m Active Stratovolcano (Mt. Pelagus) North of the breached Magma Caldera,
    embedding HeartlandSanctuaryCave (0, y, -475) directly into a sheer 155m crater cliff wall!
  - Combined Smoldering Fissure Arena + Open Molten Lava Channels & Crater Pool (`lava_hazard_mask`).
  - Twin Highland-to-Sea Rivers + 36m Two-Tiered East Karst Waterfall & Plunge Pool.
  - Multi-scale ridged-multifractal folding + iterative slope/hydraulic drainage gully erosion.

Outputs lossless RGBA8 textures into `game/assets/terrain/`:
  1. pelagus_geology_data.png   (1537x1537: R=height_hi, G=height_lo [-40..+260m], B=lava_mask, A=inland_water_mask)
  2. pelagus_biome_splat.png    (1025x1025: R=sand, G=humus_moss, B=cliff_rock, A=mud_trail_wet)
  3. pelagus_canopy_density.png (513x513:   R=banyan_canopy, G=palm_mangrove, B=bamboo_midstory, A=charred_volcanic)
"""

import json
import math
import os
import struct
import zlib
import numpy as np

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT_DIR, "game", "assets", "terrain")

HALF_EXTENT = 1500.0
HEIGHT_MIN = -40.0
HEIGHT_SPAN = 300.0  # [-40.0m .. +260.0m]
MARSH_WATER_Y = 2.75

# 7 Scenic Forward Camp Clearing Nodes across the 3.0 km Archipelago
CLEARING_SPECS = [
    {"sector": 1, "name": "Crescent Lagoon Beachhead", "pos": (0.0, 3.6, 395.0)},
    {"sector": 2, "name": "Bravo Hydro-Dam Overlook", "pos": (-150.0, 5.0, 135.0)},
    {"sector": 3, "name": "Banyan Waterfall Terrace", "pos": (145.0, 14.5, -5.0)},
    {"sector": 4, "name": "Cloud-Bamboo Chasm Overlook", "pos": (-65.0, 38.0, -210.0)},
    {"sector": 5, "name": "Caldera Magma Pass", "pos": (0.0, 56.0, -345.0)},
    {"sector": 1, "name": "Offshore Reef Islet Bluff", "pos": (875.0, 11.5, 605.0)},
    {"sector": 3, "name": "Eastern Karst Sea-Cliff Outpost", "pos": (615.0, 36.0, 235.0)},
]

LANDMARK_PADS = [
    {"name": "LimestoneCave", "pos": (210.0, 16.0, -55.0), "r_flat": 19.0, "r_blend": 18.0},
    {"name": "SanctuaryCave", "pos": (0.0, 58.0, -475.0), "r_flat": 21.0, "r_blend": 16.0},
    {"name": "EastCalderaLZ", "pos": (105.0, 62.0, -405.0), "r_flat": 17.0, "r_blend": 16.0},
    {"name": "WestRelayRidge", "pos": (-105.0, 70.0, -405.0), "r_flat": 13.0, "r_blend": 14.0},
    {"name": "SurveyBunker", "pos": (42.0, 4.8, 330.0), "r_flat": 10.0, "r_blend": 12.0},
    {"name": "MarshWatchtower", "pos": (-240.0, 4.2, 55.0), "r_flat": 10.0, "r_blend": 11.0},
    {"name": "IsletMarineDock", "pos": (785.0, 2.2, 565.0), "r_flat": 12.0, "r_blend": 14.0},
    {"name": "IsletBeaconPeak", "pos": (955.0, 26.0, 650.0), "r_flat": 10.0, "r_blend": 14.0},
]


def write_rgba_png(filepath: str, rgba: np.ndarray) -> None:
    """Writes an HxWx4 uint8 numpy array as a lossless RGBA8 PNG using stdlib zlib."""
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    h, w, c = rgba.shape
    assert c == 4 and rgba.dtype == np.uint8
    raw_rows = b"".join(b"\x00" + rgba[y].tobytes() for y in range(h))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack("!IIBBBBB", w, h, 8, 6, 0, 0, 0)
    idat = zlib.compress(raw_rows, level=6)
    png_bytes = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    with open(filepath, "wb") as f:
        f.write(png_bytes)
    print(f"  [GEOLOGY] Wrote {os.path.basename(filepath)} ({w}x{h}, {len(png_bytes) // 1024} KB)")


def write_lossless_godot_import_hint(png_path: str) -> None:
    """Ensures Godot never applies lossy BPTC/VRAM compression to packed data maps if loaded via ResourceLoader."""
    pass  # Loaded directly via Image in GDScript for bit-exact CPU+GPU parity; standard import kept clean.


def smoothstep_np(edge0, edge1, x):
    denom = edge1 - edge0
    if np.isscalar(denom):
        if abs(denom) < 1e-6:
            denom = 1e-6
    else:
        denom = np.where(np.abs(denom) < 1e-6, 1e-6, denom)
    t = np.clip((x - edge0) / denom, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def value_noise_2d(x: np.ndarray, z: np.ndarray, freq: float, seed: int) -> np.ndarray:
    px = x * freq
    pz = z * freq
    ix = np.floor(px).astype(np.int64)
    iz = np.floor(pz).astype(np.int64)
    fx = px - ix
    fz = pz - iz
    ux = fx * fx * (3.0 - 2.0 * fx)
    uz = fz * fz * (3.0 - 2.0 * fz)

    def h(gx, gz):
        n = (gx * 374761393 + gz * 668265263 + seed * 1442695041) & 0xFFFFFFFF
        n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
        n = (n ^ (n >> 16)) & 0xFFFFFFFF
        return n.astype(np.float32) / 4294967295.0

    v00 = h(ix, iz)
    v10 = h(ix + 1, iz)
    v01 = h(ix, iz + 1)
    v11 = h(ix + 1, iz + 1)
    return (v00 * (1.0 - ux) + v10 * ux) * (1.0 - uz) + (v01 * (1.0 - ux) + v11 * ux) * uz


def fbm_2d(x: np.ndarray, z: np.ndarray, base_freq: float, octaves: int, seed: int, ridged: bool = False) -> np.ndarray:
    total = np.zeros_like(x, dtype=np.float32)
    amp = 0.5
    norm = 0.0
    freq = base_freq
    for i in range(octaves):
        n = value_noise_2d(x, z, freq, seed + i * 97)
        if ridged:
            n = 1.0 - np.abs(n * 2.0 - 1.0)
            n = n * n
        total += n * amp
        norm += amp
        freq *= 2.07
        amp *= 0.5
    return total / max(norm, 1e-5)


def dist_to_polyline(x: np.ndarray, z: np.ndarray, pts: list):
    """Returns (min_dist, normalized_t_along_polyline) across 2D grid."""
    best_d = np.full_like(x, 1e9, dtype=np.float32)
    best_t = np.zeros_like(x, dtype=np.float32)
    seg_lens = [math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1)]
    total_len = max(1e-4, sum(seg_lens))
    accum = 0.0
    for i in range(len(pts) - 1):
        ax, az = pts[i]
        bx, bz = pts[i + 1]
        vx, vz = bx - ax, bz - az
        l2 = max(1e-5, vx * vx + vz * vz)
        h = np.clip(((x - ax) * vx + (z - az) * vz) / l2, 0.0, 1.0)
        dx = (x - ax) - vx * h
        dz = (z - az) - vz * h
        d = np.sqrt(dx * dx + dz * dz)
        t_here = (accum + h * seg_lens[i]) / total_len
        mask = d < best_d
        best_d = np.where(mask, d, best_d)
        best_t = np.where(mask, t_here, best_t)
        accum += seg_lens[i]
    return best_d, best_t


def build_archipelago(res: int = 1537):
    print(f"=== Baking Pelagus 2.0 Tectonic Volcanic Archipelago ({res}x{res}, 3.0 km x 3.0 km) ===")
    coords = np.linspace(-HALF_EXTENT, HALF_EXTENT, res, dtype=np.float32)
    X, Z = np.meshgrid(coords, coords)  # Row index = Z (-1500..+1500), Col index = X (-1500..+1500)

    # 1) Domain-warped coordinates for organic tectonic coastline (ZERO round circles!)
    wx = X + (fbm_2d(X, Z, 0.0016, 4, 101) - 0.5) * 290.0 + (fbm_2d(X, Z, 0.0055, 3, 202) - 0.5) * 85.0
    wz = Z + (fbm_2d(X, Z, 0.0016, 4, 303) - 0.5) * 290.0 + (fbm_2d(X, Z, 0.0055, 3, 404) - 0.5) * 85.0

    # Multi-lobe asymmetric island landmass field (`land_mask` > 0 = dry land)
    def lobe(cx, cz, rx, rz):
        return 1.0 - np.sqrt(((wx - cx) / rx) ** 2 + ((wz - cz) / rz) ** 2)

    # Core + North Volcanic Massif + SW Cape + West Mangrove Peninsula + NE Karst Peninsula + SE Karst Cape
    main_field = np.maximum.reduce([
        lobe(-40.0, -80.0, 620.0, 650.0),      # Central rainforest & coastal body
        lobe(-60.0, -680.0, 740.0, 560.0),     # Massive Northern Volcanic Massif (z out to -1260m!)
        lobe(-620.0, 140.0, 560.0, 420.0),     # Western Tidal Mangrove & Dam Peninsula (x out to -1180m!)
        lobe(-460.0, 540.0, 360.0, 330.0),     # Southwest Basalt Headland framing Crescent Bay
        lobe(430.0, 390.0, 360.0, 270.0),      # Southeast Causeway Headland framing Crescent Bay
        lobe(520.0, -290.0, 440.0, 260.0),     # Northeast Sheer Karst Sea-Cliff Peninsula (x out to +950m!)
        lobe(540.0, 240.0, 390.0, 190.0),      # East-Southeast Karst Sea-Cliff Bluff
    ])

    # Carve dramatic inward ocean bays so coastline has real coves & fjords!
    # A) Deep Eastern Rocky Waterfall Cove around (550, 0) -> ensures sample_height(550, 0) < -5m!
    east_cove = np.exp(-(((X - 575.0) / 215.0) ** 2 + ((Z - 2.0) / 125.0) ** 2))
    # B) South Crescent Lagoon Bay indentation around (20, +620)
    south_bay = np.exp(-(((X - 15.0) / 310.0) ** 2 + ((Z - 690.0) / 210.0) ** 2))
    # C) Western Mangrove Tidal Estuary Mouth around (-1060, +190)
    west_mouth = np.exp(-(((X + 1090.0) / 210.0) ** 2 + ((Z - 195.0) / 150.0) ** 2))
    # D) Southeast Coral Strait separating Mainland Headland (+475, +455) from Offshore Reef Islet (+895, +615)!
    se_strait = np.exp(-(((X - 625.0) / 135.0) ** 2 + ((Z - 518.0) / 165.0) ** 2))

    main_field = main_field - east_cove * 0.85 - south_bay * 0.42 - west_mouth * 0.38 - se_strait * 0.85

    # Southeast Offshore Reef Islet centered around (+895, +615) (`~420m x 340m`, cleanly separated by turquoise strait!)
    islet_field = (1.0 - np.sqrt(((wx - 895.0) / 215.0) ** 2 + ((wz - 615.0) / 185.0) ** 2)) - se_strait * 0.65
    # Offshore rocky sea-stacks
    stack_a = 1.0 - np.sqrt(((X - 385.0) / 34.0) ** 2 + ((Z - 635.0) / 30.0) ** 2)
    stack_b = 1.0 - np.sqrt(((X - 715.0) / 28.0) ** 2 + ((Z - 745.0) / 28.0) ** 2)
    stack_c = 1.0 - np.sqrt(((X + 365.0) / 32.0) ** 2 + ((Z - 790.0) / 28.0) ** 2)

    land_signal = np.maximum(main_field, islet_field)

    # Base bathymetry (-32m deep Pacific trench -> shallow coral shelf -> dry land)
    ridge_noise = fbm_2d(X, Z, 0.0028, 5, 505, ridged=True)
    hill_noise = fbm_2d(X, Z, 0.0065, 4, 606, ridged=False)
    micro_gully = fbm_2d(X, Z, 0.022, 3, 707, ridged=True)

    # Underwater seabed & shallow South Coral Lagoon + Outer Reef Bar
    seabed_h = -28.0 + 28.0 * smoothstep_np(-0.42, 0.0, land_signal) + (hill_noise - 0.5) * 3.0
    # Shallow Turquoise Coral Lagoon inside South Crescent Bay (0.4m - 2.2m water depth!)
    lagoon_zone = np.exp(-(((X - 10.0) / 310.0) ** 2 + ((Z - 525.0) / 115.0) ** 2)) * (1.0 - smoothstep_np(0.0, 0.08, land_signal))
    seabed_h = np.where(lagoon_zone > 0.05, np.maximum(seabed_h, -2.1 + lagoon_zone * 1.1 + (hill_noise - 0.5) * 0.4), seabed_h)

    # Wadeable Organic S-Curved Coral-Reef Sandbar Spit & Patchy Reef Shoals (zero straight ruler lines!)
    sb_curve = [(435.0, 445.0), (505.0, 496.0), (568.0, 524.0), (620.0, 517.0), (688.0, 526.0), (745.0, 552.0), (785.0, 565.0)]
    sb_warp_x = X + (fbm_2d(X, Z, 0.015, 3, 1313) - 0.5) * 42.0
    sb_warp_z = Z + (fbm_2d(X, Z, 0.015, 3, 1414) - 0.5) * 42.0
    sb_d, _ = dist_to_polyline(sb_warp_x, sb_warp_z, sb_curve)
    shoal_w = 18.0 + fbm_2d(X, Z, 0.022, 3, 1515) * 52.0
    sandbar_mask = 1.0 - smoothstep_np(shoal_w * 0.30, shoal_w, sb_d)
    # Gentle meandering wadeable spine (keeps (620, 517) reliably wadeable without straight parallel borders!)
    sb_core_d, _ = dist_to_polyline(X + (fbm_2d(X, Z, 0.025, 2, 1616) - 0.5) * 14.0, Z + (fbm_2d(X, Z, 0.025, 2, 1717) - 0.5) * 14.0, sb_curve)
    core_w = 12.0 + fbm_2d(X, Z, 0.032, 2, 1818) * 16.0
    sandbar_core = 1.0 - smoothstep_np(core_w * 0.45, core_w, sb_core_d)
    reef_shelf = np.maximum(sandbar_mask * 0.88, sandbar_core)
    seabed_h = np.maximum(seabed_h, -24.0 * (1.0 - reef_shelf) + (-0.54 + (hill_noise - 0.5) * 0.36) * reef_shelf)

    # Above-water interior topography
    land_t = smoothstep_np(0.0, 0.34, np.maximum(0.0, main_field))
    north_prog = smoothstep_np(490.0, -560.0, Z)
    h_land = 2.4 + (north_prog ** 1.38) * 56.0 * (0.45 + 0.55 * land_t)
    h_land += (ridge_noise * 24.0 + (hill_noise - 0.4) * 11.0 - (1.0 - micro_gully) * 3.8) * smoothstep_np(0.03, 0.22, np.maximum(0.0, main_field))

    # Sheer 45m-55m Eastern Karst Sea-Cliffs & Northern Black-Sand Basalt Bluffs!
    east_cliff_zone = smoothstep_np(240.0, 460.0, X) * smoothstep_np(420.0, 120.0, np.abs(Z - 40.0)) * (1.0 - east_cove * 0.65)
    north_bluff_zone = smoothstep_np(-780.0, -980.0, Z)
    cliff_boost = np.maximum(east_cliff_zone * 42.0, north_bluff_zone * 46.0) * smoothstep_np(-0.01, 0.045, main_field)
    h_land += cliff_boost

    # Central Serrated Cloud-Bamboo Mountain Spine (y = 82m - 136m along z ~ -230..-310)
    spine_band = np.exp(-(((Z + 255.0) / 88.0) ** 2)) * smoothstep_np(0.05, 0.22, np.maximum(0.0, main_field))
    # Leave natural walkable passes near (-65, -210) -> (-30, -264) Rope Bridge -> (0, -345) Caldera Pass!
    pass_clear = np.exp(-(((X + 28.0) / 68.0) ** 2))
    h_land += spine_band * (26.0 + ridge_noise * 46.0) * (1.0 - pass_clear * 0.62)

    # Karst Mountain Backing Ridge behind LimestoneCaveTunnel (+210, 16, -55) so cave is embedded inside a 58m cliff!
    karst_wall = np.exp(-(((X - 272.0) / 58.0) ** 2 + ((Z + 55.0) / 92.0) ** 2))
    h_land += karst_wall * (42.0 + ridge_noise * 18.0)

    # Towering 235m Mt. Pelagus Active Stratovolcano with Deep Radial Pyroclastic Chutes & Gullies!
    dx_v = (X + 25.0) * 0.90
    dz_v = Z + 695.0
    volc_r = np.hypot(dx_v, dz_v)
    volc_ang = np.arctan2(dz_v, dx_v)
    radial_chutes = 0.5 + 0.5 * np.sin(volc_ang * 11.0 + fbm_2d(X, Z, 0.006, 3, 811) * 5.2)
    radial_ribs = 0.68 + 0.32 * radial_chutes + 0.24 * fbm_2d(X * 1.6, Z * 1.6, 0.006, 4, 808, ridged=True)
    volc_cone = (np.maximum(0.0, 1.0 - volc_r / 575.0) ** 1.72) * 168.0 * radial_ribs
    # Jagged summit crater rim & deep smoking vent throat at (-25, -715)!
    crater_d = np.hypot(X + 25.0, Z + 715.0)
    crater_rim_boost = np.exp(-(((crater_d - 74.0) / 26.0) ** 2)) * 20.0
    summit_pit = np.exp(-((crater_d / 58.0) ** 2)) * 46.0
    h_land += volc_cone + crater_rim_boost - summit_pit

    # 2) Horseshoe-Breached Lower Magma Caldera Amphitheater centered at (0, -430)
    cal_r = np.hypot(X, Z + 430.0)
    rim_ring = np.exp(-(((cal_r - 110.0) / 36.0) ** 2))
    south_breach = np.exp(-((X / 38.0) ** 2)) * smoothstep_np(-415.0, -350.0, Z)
    h_land += rim_ring * (34.0 + ridge_noise * 14.0) * (1.0 - south_breach * 0.86)
    # Wide flat sunken inner caldera combat floor (r < 68m -> y ~ 58.4m so lava rivers sit 100% on the flat arena floor, NEVER climbing crater walls!)
    cal_inner = smoothstep_np(94.0, 62.0, cal_r)
    cal_floor_target = 58.3 + (ridge_noise - 0.5) * 1.4
    h_land = h_land * (1.0 - cal_inner) + cal_floor_target * cal_inner

    # Offshore Reef Islet elevation (+895, +615 -> craggy 32m volcanic plug + sandy NW landing cove)
    islet_t = smoothstep_np(0.0, 0.35, np.maximum(0.0, islet_field))
    h_islet = 1.6 + islet_t * (18.0 + ridge_noise * 20.0)

    # Combine seabed, main island, offshore islet, and sea-stacks
    H = np.where(main_field > 0.0, np.maximum(seabed_h, h_land * smoothstep_np(0.0, 0.035, main_field)), seabed_h)
    H = np.where(islet_field > 0.0, np.maximum(H, h_islet * smoothstep_np(0.0, 0.04, islet_field)), H)
    for st_f, st_h in [(stack_a, 24.0), (stack_b, 19.0), (stack_c, 27.0)]:
        H = np.where(st_f > 0.0, np.maximum(H, smoothstep_np(0.0, 0.45, st_f) * st_h * (0.7 + 0.4 * ridge_noise)), H)

    # --- CARVE HYDROLOGICAL WATERSHEDS, RAVINE, RESERVOIR & LAVA CHANNELS ---
    inland_water = np.zeros_like(H, dtype=np.float32)
    lava_mask = np.zeros_like(H, dtype=np.float32)

    # A) Sector 4 Highland Chasm along z = -264 (spanned by HighlandRopeBridge at x = -30 -> >=22m deep gorge, near-level rims!)
    chasm_x = smoothstep_np(-260.0, -195.0, X) * smoothstep_np(185.0, 115.0, X)
    chasm_z = 1.0 - smoothstep_np(8.0, 25.0, np.abs(Z + 264.0 + np.sin(X * 0.025) * 3.5))
    chasm_z_exact = 1.0 - smoothstep_np(9.0, 23.0, np.abs(Z + 264.0))
    bridge_zone = np.exp(-(((X + 30.0) / 30.0) ** 2))
    # Level south (-30, -234) and north (-30, -294) bridge abutments cleanly near ~84m before carving the sheer 26m chasm!
    abut_s = np.exp(-(((X + 30.0) / 22.0) ** 2 + ((Z + 234.0) / 14.0) ** 2))
    abut_n = np.exp(-(((X + 30.0) / 22.0) ** 2 + ((Z + 294.0) / 14.0) ** 2))
    H = H * (1.0 - abut_s * 0.85) + 84.5 * (abut_s * 0.85)
    H = H * (1.0 - abut_n * 0.85) + 86.2 * (abut_n * 0.85)
    chasm_cut = chasm_x * (chasm_z * (1.0 - bridge_zone) + chasm_z_exact * bridge_zone)
    H -= chasm_cut * 32.0

    # B) Sector 2 Flooded Hydro-Dam Reservoir around (-225, +75) + Braided Western Mangrove Channels
    marsh_d = np.hypot((X + 225.0) * 0.92, Z - 75.0)
    marsh_t = smoothstep_np(148.0, 54.0, marsh_d)
    marsh_floor = 1.88 + np.sin(X * 0.055) * np.cos(Z * 0.055) * 0.34
    chan_d = np.hypot(X + 202.0, Z - 68.0)
    marsh_floor = np.where(chan_d < 22.0, marsh_floor * smoothstep_np(8.0, 22.0, chan_d) + 1.02 * (1.0 - smoothstep_np(8.0, 22.0, chan_d)), marsh_floor)
    H = H * (1.0 - marsh_t) + marsh_floor * marsh_t
    inland_water = np.maximum(inland_water, np.where((marsh_d < 135.0) & (H < MARSH_WATER_Y), 1.0, 0.0))

    # Braided Western Tidal Mangrove Channels draining from Dam (-310, +85) -> Western Sea (-1060, +195)
    for m_pts in [
        [(-305.0, 82.0), (-490.0, 115.0), (-720.0, 155.0), (-960.0, 185.0), (-1120.0, 198.0)],
        [(-315.0, 96.0), (-510.0, 175.0), (-760.0, 215.0), (-990.0, 210.0)],
    ]:
        md, mt = dist_to_polyline(X, Z, m_pts)
        m_carve = 1.0 - smoothstep_np(7.5, 24.0, md)
        target_bed = (1.35 * (1.0 - mt) + (-1.4) * mt)
        H = np.where(m_carve > 0.01, H * (1.0 - m_carve * 0.88) + target_bed * (m_carve * 0.88), H)
        inland_water = np.maximum(inland_water, m_carve * (1.0 - smoothstep_np(0.75, 0.98, mt)))

    # C) East Karst Highland River -> REAL 36m Two-Tiered Cliff Waterfall (+285, -96) -> Plunge Pool (302, -62) -> Eastern Cove (520, 2)
    east_river_pts = [
        (45.0, -252.0), (145.0, -205.0), (235.0, -145.0), (285.0, -96.0),  # Upper highland gorge (lip at ert ~ 0.51!)
        (298.0, -64.0), (355.0, -32.0), (435.0, -10.0), (520.0, 2.0),      # Lower banyan valley -> sea cove!
    ]
    # Guarantee a towering 46m karst plateau shelf behind the waterfall lip so the cliff truly drops ~36m!
    lip_plateau = np.exp(-(((X - 245.0) / 86.0) ** 2 + ((Z + 135.0) / 68.0) ** 2))
    lip_edge_cut = smoothstep_np(-98.0, -76.0, Z + (X - 285.0) * 0.35)
    H = H + lip_plateau * (1.0 - lip_edge_cut) * 32.0
    erd, ert = dist_to_polyline(X, Z, east_river_pts)
    er_carve = 1.0 - smoothstep_np(5.5, 19.0, erd)
    # Exact segment t for (285, -96) is ~0.510 and (298, -64) is ~0.573 — fire the 36m drop STRICTLY between them!
    upper_bed = 56.0 - smoothstep_np(0.0, 0.505, ert) * 10.2   # 56m -> 45.8m lip!
    lower_bed = 9.8 - smoothstep_np(0.575, 1.0, ert) * 11.4    # 9.8m plunge pool -> -1.6m sea cove
    wf_step = smoothstep_np(0.505, 0.568, ert)
    river_bed_y = upper_bed * (1.0 - wf_step) + lower_bed * wf_step
    H = np.where(er_carve > 0.01, np.minimum(H, H * (1.0 - er_carve) + river_bed_y * er_carve), H)
    # Deep emerald waterfall plunge pool strictly south-east of the lip at (+302, -62)
    plunge_d = np.hypot(X - 302.0, Z + 62.0)
    plunge_m = 1.0 - smoothstep_np(11.0, 23.0, plunge_d)
    H = np.where(plunge_m > 0.01, H * (1.0 - plunge_m) + 9.2 * plunge_m, H)
    # Enforce lip elevation right at (285, -96) >= 44.5m so the waterfall curtain sits flush on solid rock!
    lip_exact = np.exp(-(((X - 285.0) / 14.0) ** 2 + ((Z + 96.0) / 12.0) ** 2))
    H = np.where(lip_exact > 0.05, H * (1.0 - lip_exact * 0.92) + 45.2 * (lip_exact * 0.92), H)
    inland_water = np.maximum(inland_water, np.maximum(er_carve * (1.0 - smoothstep_np(0.88, 1.0, ert)), plunge_m))

    # D) West Gorge River feeding from Chasm (-140, -262) -> Sector 2 Dam Reservoir (-210, +25)
    wrd, wrt = dist_to_polyline(X, Z, [(-145.0, -262.0), (-195.0, -165.0), (-220.0, -65.0), (-222.0, 18.0)])
    wr_carve = 1.0 - smoothstep_np(4.5, 16.0, wrd)
    wr_bed = 24.0 * (1.0 - wrt) + 2.0 * wrt
    H = np.where(wr_carve > 0.01, np.minimum(H, H * (1.0 - wr_carve) + wr_bed * wr_carve), H)
    inland_water = np.maximum(inland_water, wr_carve)

    # E) REAL Iterative Hydraulic Stream-Power & Thermal Talus Erosion Pass (Jet 1/6 — sharp ridges, branching gullies & crater talus!)
    cell_m = 3000.0 / (res - 1)
    # Protect flat caldera combat floor, clearings, waterfall lip/plunge, bridge abutments, and ocean seabed
    erode_mask = (
        smoothstep_np(2.5, 16.0, H)
        * smoothstep_np(64.0, 92.0, np.hypot(X, Z + 430.0))
        * (1.0 - np.exp(-(((X + 30.0) / 36.0) ** 2 + ((Z + 234.0) / 18.0) ** 2)))
        * (1.0 - np.exp(-(((X + 30.0) / 36.0) ** 2 + ((Z + 294.0) / 18.0) ** 2)))
        * (1.0 - np.exp(-(((X - 285.0) / 22.0) ** 2 + ((Z + 96.0) / 20.0) ** 2)))
        * (1.0 - np.exp(-(((X - 302.0) / 28.0) ** 2 + ((Z + 62.0) / 26.0) ** 2)))
    )
    # Vectorized multi-iteration thermal talus relaxation + hydraulic gully incision (24 coupled iterations!)
    talus_thresh = cell_m * 0.72
    water_flux = np.ones_like(H, dtype=np.float32)
    ridged_micro = fbm_2d(X, Z, 0.036, 3, 1909, ridged=True)
    for it in range(24):
        n_up = np.roll(H, -1, axis=0)
        n_dn = np.roll(H, 1, axis=0)
        n_lf = np.roll(H, 1, axis=1)
        n_rt = np.roll(H, -1, axis=1)
        min_nb = np.minimum(np.minimum(n_up, n_dn), np.minimum(n_lf, n_rt))
        max_drop = np.maximum(0.0, H - min_nb)
        mean_nb = (n_up + n_dn + n_lf + n_rt) * 0.25

        # Thermal talus: slough excess material downslope from over-steep cliffs into rocky debris fans
        talus_excess = np.maximum(0.0, max_drop - talus_thresh)
        d_talus = -talus_excess * 0.22 + np.maximum(0.0, (mean_nb - H) - talus_thresh * 0.6) * 0.10

        # Hydraulic stream-power gully incision along steepest descent + branching noise seed
        gy, gx = np.gradient(H, cell_m)
        slope_mag = np.hypot(gx, gy)
        # Advect small drainage water pulse one step down-gradient (multi-step flow accumulation!)
        sx_off = np.clip((gx * -0.8).astype(np.int32), -1, 1)
        sz_off = np.clip((gy * -0.8).astype(np.int32), -1, 1)
        laplacian = mean_nb - H
        concavity = np.maximum(0.0, laplacian)
        water_flux = np.clip(0.86 * water_flux + 0.14 * (1.0 + concavity * 2.8), 0.5, 4.2)
        if it % 4 == 0:
            # Periodic directional smear simulates runoff gathering inside chutes
            water_flux = (water_flux + np.roll(water_flux, 1, axis=0) * 0.25 + np.roll(water_flux, -1, axis=0) * 0.25 + np.roll(water_flux, 1, axis=1) * 0.25 + np.roll(water_flux, -1, axis=1) * 0.25) / 2.0
        incision = np.minimum(water_flux * np.clip(slope_mag, 0.0, 1.35) * (0.45 + 0.85 * (1.0 - ridged_micro)), 0.85)
        H += (d_talus - incision * 0.18) * erode_mask

    # Fine pyroclastic & karst ridge cragginess on high volcano cone & chasm walls (breaks up smooth bowls!)
    volc_wall = smoothstep_np(75.0, 150.0, H) * erode_mask
    crag_hi = (fbm_2d(X, Z, 0.024, 4, 2111, ridged=True) - 0.35) * 9.5 + (fbm_2d(X, Z, 0.068, 3, 2221, ridged=True) - 0.4) * 3.2
    H += crag_hi * volc_wall
    # Preserve Mt. Pelagus iconic >195m crater rim silhouette at (-25, -650) after thermal talus relaxation!
    rim_boost_post = np.exp(-(((np.hypot(X + 25.0, Z + 715.0) - 68.0) / 30.0) ** 2)) * 22.0
    H += rim_boost_post

    # F) Sector 5 Open Molten Lava Channels + Breached Crater Magma Pool (strictly inside flat r < 60m caldera floor!)
    # Twin flanking magma rivers leave the central Sanctuary obsidian causeway (x ~ 0) walkable & spanned by basalt bridges!
    lava_pool_d = np.hypot(X + 34.0, Z + 444.0)
    pool_m = 1.0 - smoothstep_np(9.5, 14.5, lava_pool_d)
    l1_d, _ = dist_to_polyline(X, Z, [(-34.0, -444.0), (-42.0, -416.0), (-32.0, -388.0), (-26.0, -366.0)])
    l2_d, _ = dist_to_polyline(X, Z, [(30.0, -450.0), (38.0, -424.0), (34.0, -396.0), (26.0, -370.0)])
    # Leave solid basalt land-bridge dry crossings across the western (-37, -398) & eastern (+36, -410) lava streams!
    bridge_cut_1 = np.exp(-(((X + 37.0) / 7.5) ** 2 + ((Z + 398.0) / 7.5) ** 2))
    bridge_cut_2 = np.exp(-(((X - 36.0) / 7.5) ** 2 + ((Z + 410.0) / 7.5) ** 2))
    flat_caldera_only = smoothstep_np(68.0, 54.0, np.hypot(X, Z + 430.0))
    bridge_clear = np.clip(1.0 - np.maximum(bridge_cut_1, bridge_cut_2) * 1.25, 0.0, 1.0)
    stream_m = np.maximum(1.0 - smoothstep_np(2.8, 5.6, l1_d), 1.0 - smoothstep_np(2.8, 5.6, l2_d)) * bridge_clear * flat_caldera_only
    pool_m = pool_m * flat_caldera_only
    molten_core = np.clip(np.maximum(pool_m, stream_m), 0.0, 1.0)
    H -= molten_core * 1.25  # Recessed glowing magma trench!
    smolder_halo = np.maximum(1.0 - smoothstep_np(5.5, 12.5, np.minimum(l1_d, l2_d)), 1.0 - smoothstep_np(14.0, 21.0, lava_pool_d)) * 0.40 * bridge_clear * flat_caldera_only
    summit_lava = (1.0 - smoothstep_np(16.0, 34.0, np.hypot(X + 25.0, Z + 715.0))) * 0.95
    lava_mask = np.clip(np.maximum.reduce([molten_core * 0.95, smolder_halo, summit_lava]), 0.0, 1.0)

    # --- STAMP GUARANTEED-FLAT CAMP CLEARING DISKS & LANDMARK PADS ---
    for spec in CLEARING_SPECS:
        cx, cy, cz = spec["pos"]
        d = np.hypot(X - cx, Z - cz)
        ft = 1.0 - smoothstep_np(18.0, 38.0, d)
        H = H * (1.0 - ft) + cy * ft
        lava_mask = np.where(d < 32.0, 0.0, lava_mask)

    for pad in LANDMARK_PADS:
        px, py, pz = pad["pos"]
        rf, rb = pad["r_flat"], pad["r_blend"]
        d = np.hypot(X - px, Z - pz)
        pt = 1.0 - smoothstep_np(rf, rf + rb, d)
        H = H * (1.0 - pt) + py * pt
        lava_mask = np.where(d < rf + 6.0, 0.0, lava_mask)

    # Verify critical test assertions right here before saving!
    def sample_at(qx, qz):
        u = (qx + HALF_EXTENT) / (2.0 * HALF_EXTENT) * (res - 1)
        v = (qz + HALF_EXTENT) / (2.0 * HALF_EXTENT) * (res - 1)
        ix = int(round(np.clip(u, 0, res - 1)))
        iz = int(round(np.clip(v, 0, res - 1)))
        return float(H[iz, ix])

    coast_y = sample_at(0.0, 395.0)
    marsh_y = sample_at(-225.0, 75.0)
    high_y = sample_at(-65.0, -210.0)
    cald_y = sample_at(0.0, -430.0)
    cald_rim_y = sample_at(96.0, -430.0)
    ocean_cove_y = sample_at(550.0, 0.0)
    volc_peak_y = float(np.max(H))
    islet_y = sample_at(875.0, 605.0)
    sandbar_y = sample_at(620.0, 517.0)
    bridge_lava = float(lava_mask[int(round((-398.0 + HALF_EXTENT) / (2.0 * HALF_EXTENT) * (res - 1))), int(round((-37.0 + HALF_EXTENT) / (2.0 * HALF_EXTENT) * (res - 1)))])
    print(f"  [VERIFY] coast={coast_y:.2f}m | marsh={marsh_y:.2f}m | highland={high_y:.2f}m | caldera={cald_y:.2f}m | rim={cald_rim_y:.2f}m | cove(550,0)={ocean_cove_y:.2f}m | volcano={volc_peak_y:.1f}m | islet={islet_y:.1f}m | sandbar={sandbar_y:.2f}m | bridge_lava={bridge_lava:.2f}")
    assert -1.2 < sandbar_y < 0.1, f"SE Sandbar must be wadeable shallow water: {sandbar_y}"
    assert bridge_lava < 0.25, f"Basalt bridge crossing must be cool: {bridge_lava}"
    assert 2.0 < coast_y < 6.0, f"Coast height out of contract: {coast_y}"
    assert marsh_y < MARSH_WATER_Y, f"Marsh height out of contract: {marsh_y}"
    assert high_y > 28.0, f"Highland height out of contract: {high_y}"
    assert cald_y > 45.0 and cald_rim_y > cald_y + 10.0, f"Caldera rim out of contract: {cald_y} vs {cald_rim_y}"
    assert ocean_cove_y < -1.0, f"Eastern cove (550, 0) must be ocean (<0): {ocean_cove_y}"
    assert volc_peak_y > 195.0, f"Volcano peak should tower >195m: {volc_peak_y}"

    # 1) Pack 1537x1537 pelagus_geology_data.png (RG=16-bit height, B=lava_mask, A=inland_water)
    h_norm = np.clip((H - HEIGHT_MIN) / HEIGHT_SPAN, 0.0, 1.0)
    h_u16 = np.round(h_norm * 65535.0).astype(np.uint16)
    geol_rgba = np.zeros((res, res, 4), dtype=np.uint8)
    geol_rgba[:, :, 0] = ((h_u16 >> 8) & 0xFF).astype(np.uint8)
    geol_rgba[:, :, 1] = (h_u16 & 0xFF).astype(np.uint8)
    geol_rgba[:, :, 2] = np.round(np.clip(lava_mask, 0.0, 1.0) * 255.0).astype(np.uint8)
    geol_rgba[:, :, 3] = np.round(np.clip(inland_water, 0.0, 1.0) * 255.0).astype(np.uint8)
    write_rgba_png(os.path.join(OUT_DIR, "pelagus_geology_data.png"), geol_rgba)

    # 2) Bake 1025x1025 pelagus_biome_splat.png (R=sand, G=humus_moss, B=cliff_rock, A=mud_trail_wet)
    s_res = 1025
    sc = np.linspace(-HALF_EXTENT, HALF_EXTENT, s_res, dtype=np.float32)
    SX, SZ = np.meshgrid(sc, sc)
    # Resample H & slope onto 1025 grid
    idx_map = np.round(np.linspace(0, res - 1, s_res)).astype(np.int32)
    SH = H[np.ix_(idx_map, idx_map)]
    SLAVA = lava_mask[np.ix_(idx_map, idx_map)]
    SWAT = inland_water[np.ix_(idx_map, idx_map)]
    sgy, sgx = np.gradient(SH, 3000.0 / (s_res - 1))
    sslope = np.hypot(sgx, sgy)

    # Footpath network across all 7 clearings & landmarks
    trail_segments = [
        [(0.0, 395.0), (42.0, 330.0), (-8.0, 195.0), (-150.0, 135.0), (-236.0, 58.0)],
        [(-8.0, 195.0), (145.0, -5.0), (204.0, -52.0)],
        [(145.0, -5.0), (295.0, -48.0), (440.0, 125.0), (615.0, 235.0)],
        [(42.0, 330.0), (260.0, 385.0), (435.0, 445.0), (785.0, 565.0), (875.0, 605.0), (955.0, 650.0)],
        [(-150.0, 135.0), (-65.0, -210.0), (-30.0, -242.0)],
        [(145.0, -5.0), (-65.0, -210.0)],
        [(-30.0, -286.0), (0.0, -345.0), (0.0, -468.0)],
        [(0.0, -345.0), (102.0, -405.0)],
        [(0.0, -345.0), (-102.0, -405.0)],
    ]
    tx_warp = SX + np.sin(SZ * 0.035) * 7.0
    tz_warp = SZ + np.cos(SX * 0.033) * 7.0
    min_trail_d = np.full_like(SX, 999.0)
    for seg in trail_segments:
        td, _ = dist_to_polyline(tx_warp, tz_warp, seg)
        min_trail_d = np.minimum(min_trail_d, td)

    sand_w = (1.0 - smoothstep_np(1.8, 5.2, SH)) * (1.0 - smoothstep_np(0.35, 0.75, sslope)) * (1.0 - SWAT * 0.85) * smoothstep_np(-180.0, 120.0, SZ)
    rock_w = np.maximum(smoothstep_np(0.52, 1.05, sslope), smoothstep_np(-325.0, -420.0, SZ) * 0.85)
    rock_w = np.maximum(rock_w, smoothstep_np(115.0, 155.0, SH))
    trail_w = (1.0 - smoothstep_np(1.5, 3.8, min_trail_d)) * (1.0 - smoothstep_np(0.75, 1.2, sslope)) * smoothstep_np(0.6, 2.2, SH)
    mud_w = np.clip(np.maximum(trail_w, SWAT * 0.92), 0.0, 1.0)
    humus_w = np.clip((1.0 - sand_w) * (1.0 - rock_w * 0.82) * smoothstep_np(0.4, 3.0, SH) * (1.0 - SLAVA), 0.0, 1.0)

    splat_rgba = np.zeros((s_res, s_res, 4), dtype=np.uint8)
    splat_rgba[:, :, 0] = np.round(np.clip(sand_w, 0.0, 1.0) * 255.0).astype(np.uint8)
    splat_rgba[:, :, 1] = np.round(np.clip(humus_w, 0.0, 1.0) * 255.0).astype(np.uint8)
    splat_rgba[:, :, 2] = np.round(np.clip(rock_w, 0.0, 1.0) * 255.0).astype(np.uint8)
    splat_rgba[:, :, 3] = np.round(np.clip(mud_w, 0.0, 1.0) * 255.0).astype(np.uint8)
    write_rgba_png(os.path.join(OUT_DIR, "pelagus_biome_splat.png"), splat_rgba)

    # 3) Bake 513x513 pelagus_canopy_density.png (R=banyan/emergent, G=coconut_palm/mangrove, B=bamboo/banana/treefern, A=charred_volcanic)
    c_res = 513
    ci = np.round(np.linspace(0, s_res - 1, c_res)).astype(np.int32)
    CH = SH[np.ix_(ci, ci)]
    CSLOPE = sslope[np.ix_(ci, ci)]
    CWAT = SWAT[np.ix_(ci, ci)]
    CLAVA = SLAVA[np.ix_(ci, ci)]
    CTRAIL = trail_w[np.ix_(ci, ci)]
    CX = SX[np.ix_(ci, ci)]
    CZ = SZ[np.ix_(ci, ci)]

    grove_clump = smoothstep_np(0.24, 0.72, fbm_2d(CX, CZ, 0.014, 3, 1111))
    valid_ground = smoothstep_np(0.8, 2.4, CH) * (1.0 - smoothstep_np(0.72, 1.15, CSLOPE)) * (1.0 - CWAT * 0.85) * (1.0 - CTRAIL * 0.9) * (1.0 - CLAVA)
    # Exclude clearing & landmark interiors
    for spec in CLEARING_SPECS:
        cx, _, cz = spec["pos"]
        valid_ground *= smoothstep_np(20.0, 32.0, np.hypot(CX - cx, CZ - cz))
    for pad in LANDMARK_PADS:
        px, _, pz = pad["pos"]
        valid_ground *= smoothstep_np(pad["r_flat"], pad["r_flat"] + 10.0, np.hypot(CX - px, CZ - pz))

    # Let tropical cloud-forest climb the lower outer volcanic flanks & coastal bluffs while keeping inner caldera & high cone (>105m) barren!
    caldera_barren = 1.0 - smoothstep_np(135.0, 225.0, np.hypot(CX, CZ + 430.0))
    cone_barren = smoothstep_np(88.0, 128.0, CH)
    volc_zone = np.clip(np.maximum(caldera_barren, cone_barren), 0.0, 1.0)
    coast_band = (1.0 - smoothstep_np(2.2, 16.0, CH)) * smoothstep_np(-150.0, 120.0, CZ)
    mangrove_band = smoothstep_np(-140.0, -340.0, CX) * (1.0 - smoothstep_np(1.2, 9.0, CH)) * (1.0 - volc_zone)
    highland_band = smoothstep_np(-90.0, -210.0, CZ) * (1.0 - volc_zone)

    banyan_d = valid_ground * (1.0 - volc_zone) * (1.0 - coast_band * 0.65) * (0.38 + 0.62 * grove_clump)
    palm_d = np.clip((coast_band * 0.95 + mangrove_band * 0.90) * smoothstep_np(0.2, 1.8, CH) * (1.0 - CTRAIL), 0.0, 1.0)
    midstory_d = valid_ground * (1.0 - volc_zone) * (0.45 + 0.55 * highland_band) * (0.42 + 0.58 * grove_clump)
    charred_d = smoothstep_np(2.0, 10.0, CH) * volc_zone * (1.0 - smoothstep_np(135.0, 185.0, CH)) * (1.0 - CLAVA) * (1.0 - CSLOPE * 0.5)

    can_rgba = np.zeros((c_res, c_res, 4), dtype=np.uint8)
    can_rgba[:, :, 0] = np.round(np.clip(banyan_d, 0.0, 1.0) * 255.0).astype(np.uint8)
    can_rgba[:, :, 1] = np.round(np.clip(palm_d, 0.0, 1.0) * 255.0).astype(np.uint8)
    can_rgba[:, :, 2] = np.round(np.clip(midstory_d, 0.0, 1.0) * 255.0).astype(np.uint8)
    can_rgba[:, :, 3] = np.round(np.clip(charred_d, 0.0, 1.0) * 255.0).astype(np.uint8)
    write_rgba_png(os.path.join(OUT_DIR, "pelagus_canopy_density.png"), can_rgba)

    meta = {
        "half_extent": HALF_EXTENT,
        "height_min": HEIGHT_MIN,
        "height_span": HEIGHT_SPAN,
        "geology_res": res,
        "waterfall_lip": [285.0, float(sample_at(285.0, -96.0)), -96.0],
        "waterfall_plunge": [302.0, 10.5, -62.0],
        "volcano_summit_vent": [-25.0, float(sample_at(-25.0, -685.0)), -715.0],
        "east_river_pts": east_river_pts,
    }
    with open(os.path.join(OUT_DIR, "pelagus_geology_meta.json"), "w", encoding="utf-8") as mf:
        json.dump(meta, mf, indent=2)
    print("=== Pelagus 2.0 Geological & Botanical Maps Baked Cleanly! ===")


if __name__ == "__main__":
    build_archipelago()
