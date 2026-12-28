#!/usr/bin/env python3
"""
CANOPY — Pelagus 2.0 Dual-Mode Golden Render Analyzer & Fixed-Camera A/B Delta Reporter (`GFX-08`).

Usage:
  python studio/tools/analyze_golden_renders.py <capture_dir> [--save-baseline <out.json>] [--compare <baseline.json>]

Supports either:
  - <capture_dir>/fog_off/*.png + <capture_dir>/fog_on/*.png (+ optional capture_manifest.json)
  - flat <capture_dir>/*.png (legacy single-mode renders)
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Dict, List

import numpy as np
from PIL import Image


def compute_metrics(img_path: Path) -> Dict[str, float]:
    arr = np.asarray(Image.open(img_path).convert("RGB"), dtype=np.float32) / 255.0
    h, w, _ = arr.shape
    lum = 0.2126 * arr[..., 0] + 0.7152 * arr[..., 1] + 0.0722 * arr[..., 2]

    black_frac = float(np.mean(lum < 0.03))
    white_frac = float(np.mean(lum > 0.96))
    mean_lum = float(np.mean(lum))

    # Approximate canopy green fraction on lower half
    low = arr[h // 2 :, :, :]
    green_mask = (low[..., 1] > low[..., 0] * 1.12) & (low[..., 1] > low[..., 2] * 1.10) & (low[..., 1] > 0.08)
    green_frac = float(np.mean(green_mask))

    # Upper-quarter sky variance (catches flat empty cloudless skies!)
    sky_top = arr[: h // 4, :, :]
    sky_lum = lum[: h // 4, :]
    sky_var = float(np.std(sky_lum))
    blue_dom = float(np.mean((sky_top[..., 2] > sky_top[..., 0] * 1.05) & (sky_lum > 0.12)))

    # 32x32 uniform-block count (catches pale square patch / splat artefacts!)
    bh, bw = h // 32, w // 32
    blocks = lum[: bh * 32, : bw * 32].reshape(bh, 32, bw, 32)
    block_std = blocks.std(axis=(1, 3))
    block_mean = blocks.mean(axis=(1, 3))
    uniform_bright_blocks = int(np.sum((block_std < 0.012) & (block_mean > 0.35) & (block_mean < 0.85)))

    # Simple max vertical gradient jump (lagoon arc / horizon seam indicator)
    row_means = lum.mean(axis=1)
    max_row_step = float(np.max(np.abs(np.diff(row_means))))

    # Mean saturation
    cmax = arr.max(axis=2)
    cmin = arr.min(axis=2)
    denom = np.maximum(cmax, 1e-4)
    sat = np.where(cmax > 1e-4, (cmax - cmin) / denom, 0.0)
    mean_sat = float(np.mean(sat))

    return {
        "mean_lum": round(mean_lum, 4),
        "black_frac": round(black_frac, 4),
        "white_frac": round(white_frac, 4),
        "mean_sat": round(mean_sat, 4),
        "green_lower_frac": round(green_frac, 4),
        "sky_std": round(sky_var, 4),
        "sky_blue_frac": round(blue_dom, 4),
        "uniform_blocks": uniform_bright_blocks,
        "max_row_step": round(max_row_step, 4),
    }


def scan_dir(root: Path) -> Dict[str, Dict[str, float]]:
    out: Dict[str, Dict[str, float]] = {}
    for sub_name in ("fog_off", "fog_on"):
        sub = root / sub_name
        if sub.is_dir():
            for p in sorted(sub.glob("*.png")):
                out[f"{sub_name}/{p.name}"] = compute_metrics(p)
    if not out:
        for p in sorted(root.glob("*.png")):
            out[p.name] = compute_metrics(p)
    return out


def check_thresholds(metrics: Dict[str, Dict[str, float]]) -> List[str]:
    issues: List[str] = []
    for name, m in metrics.items():
        base = name.split("/")[-1]
        is_cave = "cave" in base or "sanctuary" in base
        black_lim = 0.28 if is_cave else 0.08
        if m["black_frac"] > black_lim:
            issues.append(f"{name}: black_frac={m['black_frac']:.3f} > {black_lim:.2f}")
        if m["white_frac"] > 0.03:
            issues.append(f"{name}: white_frac={m['white_frac']:.3f} > 0.030 (HDR blowout)")
        if base.startswith("02_") and m["green_lower_frac"] < 0.45:
            issues.append(f"{name}: green_lower_frac={m['green_lower_frac']:.3f} < 0.45")
    return issues


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("capture_dir", type=Path)
    ap.add_argument("--save-baseline", type=Path, default=None)
    ap.add_argument("--compare", type=Path, default=None)
    args = ap.parse_args()

    if not args.capture_dir.exists():
        print(f"ERROR: directory not found: {args.capture_dir}", file=sys.stderr)
        return 2

    metrics = scan_dir(args.capture_dir)
    manifest_path = args.capture_dir / "capture_manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.exists() else {}

    print(f"=== GOLDEN RENDER METRICS ({len(metrics)} images) ===")
    for k, m in metrics.items():
        print(
            f"  {k:<58} lum={m['mean_lum']:.3f} blk={m['black_frac']:.3f} "
            f"wht={m['white_frac']:.3f} sat={m['mean_sat']:.3f} "
            f"grn={m['green_lower_frac']:.3f} skyStd={m['sky_std']:.3f} blkU={m['uniform_blocks']}"
        )

    if manifest:
        print(f"  [PERF] build_ms={manifest.get('build_ms', '?')} avg_frame_ms={manifest.get('avg_frame_ms', '?')} instances={manifest.get('mm_instances', '?')}")

    if args.compare and args.compare.exists():
        base = json.loads(args.compare.read_text(encoding="utf-8"))
        b_metrics = base.get("metrics", {})
        print("\n=== A/B DELTA vs BASELINE ===")
        for k, m in metrics.items():
            if k in b_metrics:
                bm = b_metrics[k]
                print(
                    f"  {k:<58} dLum={m['mean_lum']-bm['mean_lum']:+.3f} "
                    f"dBlk={m['black_frac']-bm['black_frac']:+.3f} "
                    f"dWht={m['white_frac']-bm['white_frac']:+.3f} "
                    f"dSat={m['mean_sat']-bm['mean_sat']:+.3f} "
                    f"dSkyStd={m['sky_std']-bm['sky_std']:+.3f}"
                )

    if args.save_baseline:
        args.save_baseline.parent.mkdir(parents=True, exist_ok=True)
        args.save_baseline.write_text(json.dumps({"manifest": manifest, "metrics": metrics}, indent=2), encoding="utf-8")
        print(f"\nSaved baseline JSON -> {args.save_baseline}")

    issues = check_thresholds(metrics)
    if issues:
        print(f"\nTHRESHOLD WARNINGS ({len(issues)}):")
        for it in issues:
            print("  ! " + it)
    else:
        print("\nAll pixel threshold checks passed!")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
